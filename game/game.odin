package game

import "core:math"
import "core:log"
import "core:os"
import "basic/mem"
import "basic/rand"
import "basic/vmath"
import "platform"
import "render"
import tt "transform_tree"
import "ui"


// Global //////////////////////////////////////////////////////////////////////////////////


SELECTION_DIST :: 300.0

global: struct
{
  frame_arena:     mem.Arena,
  gui_temp_arena:  mem.Arena,
  wui_temp_arena:  mem.Arena,
  world_heap:      mem.Heap,
  wui_tree:        ui.Tree,
  audio:           struct
  {
    music_volume:  f32,
  },
  debug:           struct
  {
    enabled:       bool,
    target_entity: Entity_Ref,
    silence_noise: bool,
  },
  temp:            struct
  {
    noise_sources: [dynamic]Noise_Source,
  },
}

init_global :: proc()
{
  // WARN(dg): What if multiple games running on same thread? This needs to change.
  _ = mem.arena_init_growing(&global.frame_arena)
  _ = mem.arena_init_growing(&global.gui_temp_arena)
  _ = mem.arena_init_growing(&global.wui_temp_arena)
  _ = mem.heap_init(&global.world_heap, mem.default_allocator(), mem.MIB * 16)

  ui.tree_init(&global.wui_tree, 1024, &user.perm_arena, &global.wui_temp_arena)

  global.temp.noise_sources.allocator = mem.allocator(&global.frame_arena)
  global.audio.music_volume = 1.0
}


// Game //////////////////////////////////////////////////////////////////////////////////


Game :: struct
{
  started:            bool,
  interpolate:        bool,
  t:                  f32,
  t_mult:             f32,
  prev_keys:          [platform.Key_Kind]bool,
  prev_mouse_btns:    [platform.Mouse_Btn_Kind]bool,
  camera:             Camera,
  transform_tree:     tt.Transform_Tree,
  entities:           [MAX_ENTITIES]Entity,
  entities_cnt:       int,
  debug_entities:     [MAX_DEBUG_ENTITIES]Debug_Entity,
  debug_entities_pos: int,
  particles:          [MAX_PARTICLES]Particle,
  particles_pos:      int,
  special_entities:   [enum{Player, Debug}]^Entity,
  tiles:              [MAX_ZONE_TILES]Tile,
  active_zone:        Zone_Name,
  weapon:             struct
  {
    kind:             Weapon_Name,
    spread:           f32,
    ammo:             u16,
    reloading:        bool,
    holstered:        bool,
  },
  player_inventory:   struct
  {
    items:            [Item_Name]int,
    blood:            int,
  },
  selected_entity:    Entity_Ref,
  holding_cross:      bool,
}

@(private="file")
_active_game: ^Game

get_active_game :: #force_inline proc() -> ^Game
{
  return _active_game
}

set_active_game :: #force_inline proc(gm: ^Game)
{
  _active_game = gm
  tt.global_tree = &gm.transform_tree
}

game_init :: proc(gm: ^Game)
{
  gm.transform_tree = tt.create_tree(MAX_ENTITIES-1, mem.allocator(&global.world_heap))
}

game_free :: proc(gm: ^Game)
{
  mem.arena_destroy(&global.frame_arena)
  mem.heap_destroy(&global.world_heap)
  tt.destroy_tree(&gm.transform_tree)
}

game_copy :: proc(dst, src: ^Game)
{
  dst_tree := dst.transform_tree
  dst^ = src^
  dst.transform_tree = dst_tree
  tt.copy_tree(&dst.transform_tree, &src.transform_tree)
}

game_save :: proc(gm: ^Game, path: string)
{
  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)
  context.allocator = mem.allocator(scratch)

  file, open_err := os.open(path, {.Write, .Create, .Trunc})
  if open_err != nil
  {
    log.errorf("[game]: Failed to open save file '%s' for writing. (%s)", path, open_err)
    return
  }

  log.warn("[game]: Saving and loading not implemented.\n")
}

game_load :: proc(gm: ^Game, path: string)
{
  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)
  context.allocator = mem.allocator(scratch)

  file, open_err := os.open(path, {.Read})
  if open_err != nil
  {
    log.warnf("[game]: Failed to open save file '%s' for reading. (%s)\n", path, open_err)
    return
  }

  log.warn("[game]: Saving and loading not implemented.\n")
}

game_start :: proc(gm: ^Game)
{
  set_active_game(gm)

  global.debug.silence_noise = false

  gm.t_mult = 1
  gm.camera.zoom = 1

  player := spawn_player()
  entity_equip_weapon(player, .Nil)

  set_active_zone(.Wilderness, true)

  spawn_creature(.Rabbit, {100, 50})
  spawn_creature(.Rabbit, {200, 250})
  spawn_creature(.Rabbit, {200, 200})
  spawn_creature(.Squirrel, {50, 50})
  spawn_creature(.Squirrel, {230, 190})
  spawn_creature(.Deer, {170, 180})
  spawn_creature(.Zombie, {100, 100})

  npc := spawn_npc(.NPC_Generic, {300, 100} * 0.5)
  npc.target = player.ref
  gm.special_entities[.Debug] = npc

  spawn_entity(.Stump, {400, 100})
  spawn_entity(.Stump, {100, 400})

  // play_sound(.Minecraft, volume=global.audio.music_volume)

  spawn_entity(.Tree_Orange, {60, 56})
  spawn_entity(.Tree_Green, {82, 63})

  spawn_entity(.Tree_Green, {82, 500})

  set_active_game(nil)
}

game_quit :: proc(gm: ^Game) {}

game_update :: proc(gm: ^Game, dt: f32)
{
  set_active_game(gm)

  gm.started = true

  player := gm.special_entities[.Player]
  cursor_pos := screen_to_world(platform.get_cursor_position(), gm.camera)

  gm.interpolate = true

  ui.begin_tree(&global.wui_tree, {
    background_color = 0,
    window_size = platform.window_get_size(&user.window),
    cursor_pos = platform.get_cursor_position(),
    mouse_btn_down = {
      .Left = platform.get_input_state().mouse_btns[.Left],
      .Right = platform.get_input_state().mouse_btns[.Right],
      .Middle = platform.get_input_state().mouse_btns[.Middle],
    },
  })

  set_music_volume(global.audio.music_volume)

  // - Resolve entity defers ---
  for &en in gm.entities do if entity_is_valid(en)
  {
    if .Marked_For_Death in en.props
    {
      free_entity(gm, &en)
      continue
    }

    if .Marked_For_Spawn in en.props
    {
      en.flags.render = true
      en.flags.update = true
      en.props -= {.Marked_For_Spawn}
    }

    if .Interpolate in en.props
    {
      en.flags.interpolate = true
    }
  }

  // - Kill debug entities ---
  for &den in gm.debug_entities
  {
    if .Marked_For_Death in den.props
    {
      pop_debug_entity(&den)
    }
  }

  // Test noise
  // printf("%.2f\n", noise_at__test(cursor_pos, 60, tt.global_pos(player)))

  // - Global keybinds ---
  {
    if key_down(.Left_Ctrl)
    {
      if key_just_down(.Backtick)
      {
        global.debug.enabled = !global.debug.enabled
      }
      else if key_just_down(.S_1)
      {
        gm.t_mult = 1
      }
      else if key_just_down(.S_2)
      {
        gm.t_mult = 0
      }
      else if key_just_down(.S_3)
      {
        gm.t_mult = 0.25
      }
      else if key_just_down(.S_4)
      {
        gm.t_mult = 0.5
      }
      else if key_just_down(.S_5)
      {
        gm.t_mult = 2
      }
      else if key_just_down(.S_6)
      {
        gm.t_mult = 3
      }
      else if key_just_down(.P)
      {
        set_active_zone(.Wilderness if gm.active_zone == .Shop else .Shop)
      }
      else if key_just_down(.K)
      {
        game_save(gm, "res/data/debug.dat")
      }
      else if key_just_down(.L)
      {
        game_load(gm, "res/data/debug.dat")
      }
    }
    else
    {
      if key_just_down(.S_1)
      {
        entity_equip_weapon(player, .Nil)
      }
      else if key_just_down(.S_2)
      {
        entity_equip_weapon(player, .Revolver)
      }
      else if key_just_down(.S_3)
      {
        entity_equip_weapon(player, .Rifle)
      }
      else if key_just_down(.S_4)
      {
        entity_equip_weapon(player, .Assault_Rifle)
      }

      if key_down(.Tab)
      {
        gm.camera.zoom = 6
      }
      else
      {
        gm.camera.zoom = 1
      }
    }
  }

  // - Select entity ---
  {
    closest_dist := max(f32)

    for &en in gm.entities do if .Selectable in en.props
    {
      en_pos := tt.global_pos(en)

      prev_selected_entity := gm.selected_entity

      dist := vmath.distance_2f32(tt.global_pos(player), en_pos)
      if dist < SELECTION_DIST && shape_overlap(cursor_pos, en.hit_collider)
      {
        if dist < closest_dist
        {
          gm.selected_entity = en.ref
          closest_dist = dist
        }
      }
      else
      {
        en.props -= {.Highlighted}
      }

      if prev_selected_entity.id != gm.selected_entity.id
      {
        en.props -= {.Highlighted}
      }

      if dist > closest_dist
      {
        en.props -= {.Highlighted}
      }
    }

    if closest_dist >= SELECTION_DIST
    {
      gm.selected_entity = {}
    }

    selected_en := entity_from_ref(gm.selected_entity)
    if entity_is_valid(selected_en)
    {
      selected_en.props += {.Highlighted}
      if .Collectable in selected_en.props
      {
        if mouse_btn_just_down(.Left)
        {
          platform.consume_mouse_btn(.Left)
          harvest_entity(selected_en)
        }
      }
      else if selected_en.name == .NPC_Generic
      {
        if mouse_btn_just_down(.Right)
        {
          platform.consume_mouse_btn(.Right)
        }
      }
    }
  }

  // - Player reload ---
  {
    weapon, _ := entity_child_at(player, 1)
    weapon_desc := &res.weapons[gm.weapon.kind]

    if key_just_down(.R) && gm.weapon.ammo < weapon_desc.capacity &&
       weapon_desc.reload_anim != .Nil && !gm.weapon.reloading && !gm.weapon.holstered
    {
      println("Started reloading.")
      gm.weapon.reloading = true
      entity_play_animation(weapon, .Reload, true)
    }
    else if gm.weapon.reloading && weapon.animation.state == .Reload &&
            weapon.animation.frame_idx == 0 && weapon.animation.duration <= dt
    {
      // The animator queues frame zero when it displays the last frame.
      // Count the round once that last frame's display time is up.
      gm.weapon.ammo += 1
      println("Reloading...", gm.weapon.ammo)
      if gm.weapon.ammo == weapon_desc.capacity
      {
        println("Finished reloading.")
        gm.weapon.reloading = false
        entity_play_animation(weapon, .Idle, true)
      }
    }
  }

  // - Player attack (:attack, :combat) ---
  {
    if gm.weapon.kind != .Nil
    {
      if input_just_down(res.actions[.Holster])
      {
        entity_holster_weapon(player, !gm.weapon.holstered)
      }
      else if input_just_down(res.actions[.Attack]) && gm.weapon.holstered
      {
        platform.consume_input(res.actions[.Attack])
        entity_holster_weapon(player, false)
      }
    }

    weapon, _ := entity_child_at(player, 1)
    weapon_desc := &res.weapons[gm.weapon.kind]

    AIM_LIMIT       :: 75 * math.PI/180
    SPREAD_RECOVERY :: 38 * math.PI/180

    // - Rotate equipped weapon ---
    if player.equipped.weapon_name != .Nil
    {
      if .Flip_To_Target in player.props && player.state != .Harvest
      {
        entity_flip_to_target(player, cursor_pos)
      }

      tt.local(weapon).pos = weapon_desc.hold_off * entity_flip_vec(player)
      pivot := tt.global_pos(weapon)

      weapon.flip_v = player.flip_h
      facing: f32 = -1 if player.flip_h else 1
      forward_angle: f32 = math.PI if player.flip_h else 0
      diff := cursor_pos - pivot
      aim_angle := clamp(math.atan2(diff.y, diff.x * facing), -AIM_LIMIT, AIM_LIMIT)
      tt.local(weapon).rot = forward_angle + facing * aim_angle
    }

    // - Shoot weapon (:shoot) ---
    if gm.weapon.kind != .Nil
    {
      muzzle_flash, ok := entity_child_at(weapon, 0)
      if !ok
      {
        log.fatal("[game]: Failed to get muzzle_flash entity.")
        os.exit(1)
      }

      // Apply the sprite's flip in weapon space before the transform rotates the offset.
      shot_offset := weapon_desc.shot_pos * entity_flip_vec(weapon)
      tt.local(weapon.shot_point).pos = shot_offset
      tt.local(muzzle_flash).pos = shot_offset
      
      eject_offset := shot_offset + (weapon_desc.eject_off * entity_flip_vec(weapon))
      tt.local(weapon.eject_point).pos = eject_offset

      if !player.attack_timer.ticking
      {
        timer_start(&player.attack_timer, weapon_desc.shot_time)
      }

      attack_held := platform.input_down(res.actions[.Attack])

      can_shoot := timer_timeout(player.attack_timer) && 
                   !gm.weapon.holstered && 
                   !gm.weapon.reloading &&
                   gm.weapon.ammo > 0
      
      if attack_held && can_shoot
      {
        player.attack_timer.ticking = false

        gm.weapon.ammo -= 1

        if weapon_desc.fire_anim != .Nil
        {
          weapon.animation.frame_idx = 0
          weapon.animation.duration = 0
          entity_play_animation(weapon, .Fire, false)
        }

        shot_point_pos := tt.global_pos(weapon.shot_point)
        shot_angle := tt.global_rot(weapon)
        if gm.weapon.spread > 0
        {
          shot_angle += rand.range_f32({-gm.weapon.spread, gm.weapon.spread})
        }

        proj := spawn_projectile(.Bullet, shot_point_pos)
        tt.local(proj).rot = shot_angle
        proj.vel.x = math.cos(shot_angle) * weapon_desc.speed
        proj.vel.y = math.sin(shot_angle) * weapon_desc.speed
        proj.damage = res.weapons[gm.weapon.kind].damage

        timer_start(&player.equipped.muzzle_timer, 0.05)
        muzzle_flash.flags.render = true

        entity_distort(weapon, .Width, tt.local(weapon).scl.x*weapon_desc.recoil_distortion, 5*dt)
        play_sound(.Gun_Shot, volume=0.3, pitch=weapon_desc.pitch)
        emit_noise(60, shot_point_pos)

        spawn_particles(.Gun_Smoke, shot_point_pos)
        if .Drop_Shell_Casing in weapon_desc.props
        {
          spawn_particles(.Shell_Casing, tt.global_pos(weapon.eject_point))
        }

        gm.weapon.spread = min(weapon_desc.max_spread, gm.weapon.spread + weapon_desc.spread_per_shot)
      }
      else if !attack_held && timer_timeout(player.attack_timer)
      {
        gm.weapon.spread = max(0, gm.weapon.spread - SPREAD_RECOVERY * dt)
      }

      if timer_timeout(player.equipped.muzzle_timer)
      {
        player.equipped.muzzle_timer.ticking = false
        muzzle_flash.flags.render = false
      }
    }
  }

  // - Player movement (:move, :movement) ---
  if player.state != .Harvest
  {
    EQUIPPED_MULT  :: 0.7
    BACKWARD_MULT  :: 1.0
    SNEAKING_MULT  :: 0.5
    WALKING_NOISE  :: 50
    SNEAKING_NOISE :: 40

    backward, sneaking: bool

    if input_down(res.actions[.Sneak])
    {
      player.props += {.Sneaking}
      sneaking = true
    }
    else
    {
      player.props -= {.Sneaking}
      sneaking = false
    }

    if input_down(res.actions[.Left]) && !input_down(res.actions[.Right])
    {
      backward = cursor_pos.x > tt.local(player).pos.x
      player.input_dir.x = -1
    }
    else if input_down(res.actions[.Right]) && !input_down(res.actions[.Left])
    {
      backward = cursor_pos.x < tt.local(player).pos.x
      player.input_dir.x = 1
    }
    else
    {
      player.vel.x = 0
      player.input_dir.x = 0
    }

    if input_down(res.actions[.Up]) && !input_down(res.actions[.Down])
    {
      player.input_dir.y = -1
    }
    else if input_down(res.actions[.Down]) && !input_down(res.actions[.Up])
    {
      player.input_dir.y = 1
    }
    else
    {
      player.vel.y = 0
      player.input_dir.y = 0
    }

    if player.input_dir.x != 0 || player.input_dir.y != 0
    {
      speed_mult: f32 = 1.0
      speed_mult *= backward ? BACKWARD_MULT : 1.0
      speed_mult *= sneaking ? SNEAKING_MULT : 1.0
      speed_mult *= !gm.weapon.holstered ? EQUIPPED_MULT : 1.0

      player.speed_mult = speed_mult * (backward ? -1 : 1)

      entity_set_state(player, .Walk)

      noise: f32 = sneaking ? SNEAKING_NOISE : WALKING_NOISE
      emit_noise(noise, tt.global_pos(player))

      player.movement_speed = res.creatures[.Player].speed * speed_mult
      if player.vel.x != 0 && player.vel.y != 0
      {
        player.vel = vmath.normalize(player.input_dir) * player.movement_speed
      }
      else
      {
        player.vel = player.input_dir * player.movement_speed
      }
    }
    else
    {
      player.speed_mult = 0
      entity_set_state(player, .Idle)
    }

    player.target = cursor_pos
    set_audio_listener_pos(tt.global_pos(player))
  }
  else
  {
    player.vel = {}
  }

  when false
  {
    x := int(tt.local(player).pos.x)
    y := int(tt.local(player).pos.y)

    color: v4f32
    color.r = cast(f32) res.map_image.data[(y * res.map_image.width + x) * 4 + 0]
    color.g = cast(f32) res.map_image.data[(y * res.map_image.width + x) * 4 + 1]
    color.b = cast(f32) res.map_image.data[(y * res.map_image.width + x) * 4 + 2]
    color.a = cast(f32) res.map_image.data[(y * res.map_image.width + x) * 4 + 3]

    // println(color)
  }

  // - Creature ---
  for &en in gm.entities do if en.flags.update
  {
    if .Flee_Noise in en.props
    {
      creature_desc := res.creatures[en.name]

      // NOTE(dg): This will not catch any noise emitted after this line.
      noise := noise_at(tt.global_pos(en))
      if noise > creature_desc.noise_threshold
      {
        if !en.flee_timer.ticking
        {
          timer_start(&en.flee_timer, creature_desc.reaction_time)
        }
      }

      if timer_timeout(en.flee_timer)
      {
        en.flee_timer.ticking = false
        entity_set_state(&en, .Flee)
      }
    }

    if .Hostile in en.props
    {
      // - Select target ---
      if .Hostile in en.props && en.state == .Wander
      {
        for &candidate in gm.entities do if candidate.flags.update
        {
          if candidate.name == .Player && en.state != .Flee
          {
            en.target = candidate.ref
          }
        }
      }

      if en.state != .Flee
      {
        target_pos: v2f32
        switch v in en.target
        {
        case v2f32:
          target_pos = v
        
        case Entity_Ref:
          target_en, ok := entity_from_ref(v)
          if ok
          {
            target_pos = tt.global_pos(target_en)
          }
        }

        if vmath.distance(tt.global_pos(en), target_pos) < res.creatures[en.name].view_dist
        {
          entity_set_state(&en, .Pursue)
        }
        else if en.state != .Flee
        {
          entity_set_state(&en, .Wander)
        }

        if en.health <= 3
        {
          en.state_ctx.flee_speed_mult = 5
          entity_set_state(&en, .Flee)
          return
        }
      }
    }
  }

  // - Update state and move ---
  for &en in gm.entities do if en.flags.update
  {
    en.state_ctx.dt = dt
    en->state_run(&en.state_ctx)

    if .Flip_To_Target in en.props
    {
      target_pos: v2f32

      switch v in en.target
      {
      case v2f32:
        target_pos = v
      
      case Entity_Ref:
        target_en, ok := entity_from_ref(v)
        if ok
        {
          target_pos = tt.global_pos(target_en)
        }
      }

      entity_flip_to_target(&en, target_pos)
    }

    // if .Flip_To_Movement in en.props && en.vel != {0, 0}
    // {
    //   en.flip_h = en.vel.x < 0
    // }

    tt.local(en).pos += en.vel * dt

    // - Flip child with parent ---
    if en.parent.id != 0 && .Flip_To_Parent in en.props
    {
      parent := entity_from_ref(en.parent)
      en.flip_h = parent.flip_h
      en.flip_v = parent.flip_v
    }
  }

  // - Camera follow player ---
  {
    bounds: [2]Range(f32)
    bounds.x.max = f32(res.zones[gm.active_zone].width)
    bounds.y.max = f32(res.zones[gm.active_zone].height)
    camera_lookat_point(&gm.camera, tt.global_pos(player), bounds)
  }

  // - Collision detection (:collision, :collide) ---
  {
    for &en in gm.entities do if en.flags.update && en.hit_collider != nil
    {
      entity_collider_update(&en, dt)
    }

    Collision :: struct{a, b: u32, stale: bool}

    @(static)
    collided_cache: [dynamic]Collision
    collided_cache.allocator = mem.allocator(&user.perm_arena)

    lookup_cache :: proc(a, b: Entity_Ref) -> (int, bool)
    {
      for col, i in collided_cache
      {
        if (col.a == a.id && col.b == b.id)
        {
          return i, true
        }
      }

      return -1, false
    }

    // - Set stale flag ---
    for &col, i in collided_cache
    {
      col.stale = true
    }

    for &en_a in gm.entities do if en_a.flags.update && en_a.hit_collider != nil
    {
      // - Entity collision ---
      for &en_b in gm.entities do if en_b.flags.update && en_b.hit_collider != nil
      {
        if entity_is_same(en_a, en_b) do continue

        if en_b.collision_layer in collision_matrix[en_a.collision_layer]
        {
          if shape_overlap(en_a.hit_collider, en_b.hit_collider)
          {
            col_idx, col_in_cache := lookup_cache(en_a.ref, en_b.ref)
            if !col_in_cache
            {
              append(&collided_cache, Collision{en_a.ref.id, en_b.ref.id, false})
              en_a->resolve_collision(&en_b, .Enter)
            }
            else
            {
              collided_cache[col_idx].stale = false
              en_a->resolve_collision(&en_b, .Stay)
            }
          }
          else
          {
            col_idx, col_in_cache := lookup_cache(en_a.ref, en_b.ref)
            if col_in_cache
            {
              unordered_remove(&collided_cache, col_idx)
              en_a->resolve_collision(&en_b, .Exit)
            }
          }
        }
      }

      // - Cursor collision ---
      if circle, ok := en_a.hit_collider.(Circle); ok
      {
        if point_circle_overlap(cursor_pos, circle)
        {
          if mouse_btn_just_down(.Right)
          {
            global.debug.target_entity = en_a.ref
          }
        }
      }
    }

    // - Evict stale cache ---
    for col, i in collided_cache
    {
      if col.stale
      {
        unordered_remove(&collided_cache, i)
      }
    }
  }

  // - Misc behavior ---
  for &en in gm.entities do if en.flags.update
  {
    if .Kill_After_Time in en.props
    {
      if !en.death_timer.ticking
      {
        timer_start(&en.death_timer, 2.0)
      }

      if timer_timeout(en.death_timer)
      {
        kill_entity(&en)
      }
    }
  }

  // - Position holstered weapon ---
  if gm.weapon.holstered
  {
    if weapon, ok := entity_child_at(player, 1); ok
    {
      weapon_desc := &res.weapons[gm.weapon.kind]
      holster_off := weapon_desc.holster_off * entity_flip_vec(player)
      holster_off.y += 1 if .Sneaking in player.props else 0

      tt.local(weapon).pos = holster_off
      tt.local(weapon).rot = weapon_desc.holster_rot
      weapon.flip_v = player.flip_h
    }
  }

  // - Animate entities (:animation, :animate) ---
  for &en in gm.entities do if en.flags.update
  {
    // - Update animation state ---
    {
      prev_state := en.animation.state
      en.animation.state = en.animation.next_state
      if prev_state != en.animation.next_state
      {
        en.animation.duration = 0
        en.animation.frame_idx = entity_animation_last_frame(&en) if en.animation.reverse else 0
      }
    }

    // - Distort ---
    {
      for i in 0..<len(en.distort)
      {
        distort_up: bool

        distort_up = en.distort[i].target > en.distort[i].saved
        switch en.distort[i].state
        {
        case .Hold:

        case .Distort:
          if distort_up
          {
            tt.local(en).scl[i] += en.distort[i].rate
            if tt.local(en).scl[i] >= en.distort[i].target
            {
              tt.local(en).scl[i] = en.distort[i].target
              en.distort[i].state = .Return
            }
          }
          else
          {
            tt.local(en).scl[i] -= en.distort[i].rate
            if tt.local(en).scl[i] <= en.distort[i].target
            {
              tt.local(en).scl[i] = en.distort[i].target
              en.distort[i].state = .Return
            }
          }

        case .Return:
          if distort_up
          {
            tt.local(en).scl[i] -= en.distort[i].rate
            if tt.local(en).scl[i] <= en.distort[i].saved
            {
              tt.local(en).scl[i] = en.distort[i].saved
              en.distort[i].state = .Hold
            }
          }
          else
          {
            tt.local(en).scl[i] += en.distort[i].rate
            if tt.local(en).scl[i] >= en.distort[i].saved
            {
              tt.local(en).scl[i] = en.distort[i].saved
              en.distort[i].state = .Hold
            }
          }
        }
      }
    }

    // - Fade ---
    {
      for i in 0..<2
      {
        prop: ^[4]f32 = (i == 0) ? &en.color : &en.tint

        switch en.fade[i].state
        {
        case .Hold:

        case .Fade:
          if en.fade[i].rate > 0
          {
            prop.r = vmath.lerp(prop.r, en.fade[i].target.r, en.fade[i].rate) if .R in en.fade[i].comps else prop.r
            prop.g = vmath.lerp(prop.g, en.fade[i].target.g, en.fade[i].rate) if .G in en.fade[i].comps else prop.g
            prop.b = vmath.lerp(prop.b, en.fade[i].target.b, en.fade[i].rate) if .B in en.fade[i].comps else prop.b
            prop.a = vmath.lerp(prop.a, en.fade[i].target.a, en.fade[i].rate) if .A in en.fade[i].comps else prop.a
          }
          else
          {
            prop.r = en.fade[i].target.r if .R in en.fade[i].comps else prop.r
            prop.g = en.fade[i].target.g if .G in en.fade[i].comps else prop.g
            prop.b = en.fade[i].target.b if .B in en.fade[i].comps else prop.b
            prop.a = en.fade[i].target.a if .A in en.fade[i].comps else prop.a
          }

          // if .R not_in en.fade[i].comps || prop.r == en.fade[i].target.r &&
          //    .G not_in en.fade[i].comps || prop.g == en.fade[i].target.g &&
          //    .B not_in en.fade[i].comps || prop.b == en.fade[i].target.b &&
          //    .A not_in en.fade[i].comps || prop.a == en.fade[i].target.a
          // {
          //   en.fade[i].state = .Return
          //   println("Returning!")
          // }

        case .Return:
          if en.fade[i].rate > 0
          {
            prop.r = vmath.lerp(prop.r, en.fade[i].saved.r, en.fade[i].rate) if .R in en.fade[i].comps else prop.r
            prop.g = vmath.lerp(prop.g, en.fade[i].saved.g, en.fade[i].rate) if .G in en.fade[i].comps else prop.g
            prop.b = vmath.lerp(prop.b, en.fade[i].saved.b, en.fade[i].rate) if .B in en.fade[i].comps else prop.b
            prop.a = vmath.lerp(prop.a, en.fade[i].saved.a, en.fade[i].rate) if .A in en.fade[i].comps else prop.a
          }
          else
          {
            prop.r = en.fade[i].saved.r if .R in en.fade[i].comps else prop.r
            prop.g = en.fade[i].saved.g if .G in en.fade[i].comps else prop.g
            prop.b = en.fade[i].saved.b if .B in en.fade[i].comps else prop.b
            prop.a = en.fade[i].saved.a if .A in en.fade[i].comps else prop.a
          }

          if .R not_in en.fade[i].comps || prop.r == en.fade[i].saved.r &&
             .G not_in en.fade[i].comps || prop.g == en.fade[i].saved.g &&
             .B not_in en.fade[i].comps || prop.b == en.fade[i].saved.b &&
             .A not_in en.fade[i].comps || prop.a == en.fade[i].saved.a
          {
            en.fade[i].state = .Hold
          }
        }
      }
    }

    // - Animate sprite ---
    switch v in en.animation.data[en.animation.state]
    {
    case Sprite_Name:
      en.sprite = v

    case Animation_Name:
      desc := &res.animations[v]

      if len(desc.frames) <= 0 do continue

      en.animation.duration -= dt
      if en.animation.duration <= 0
      {
        en.sprite = desc.frames[en.animation.frame_idx].sprite
        en.animation.duration = desc.frames[en.animation.frame_idx].duration * (1/en.animation.speed)

        if en.animation.reverse
        {
          if entity_animation_at_end(&en)
          {
            if en.animation.looping
            {
              en.animation.frame_idx = entity_animation_last_frame(&en)
            }
          }
          else
          {
            en.animation.frame_idx -= 1
          }
        }
        else
        {
          if entity_animation_at_end(&en)
          {
            if en.animation.looping
            {
              en.animation.frame_idx = 0
            }
            else if en.animation.state == .Fire
            {
              entity_play_animation(&en, .Idle, true)
            }
          }
          else
          {
            en.animation.frame_idx += 1
          }
        }
      }
    }

    if .Flash_Color in en.props
    {
      if timer_timeout(en.flash_color_timer)
      {
        en.color = {0, 0, 0, 0}
        en.props -= {.Flash_Color}
      }
      else
      {
        en.color = en.flash_color
      }
    }

    if .Rotate_Over_Time in en.props
    {
      tt.local(en).rot += 0.25 * math.PI * dt
    }

    if .Highlighted in en.props
    {
      en.tint.rgb = 1.3
    }
    else
    {
      en.tint.rgb = 1
    }
  }

  update_particles(dt)

  // if ui.P(ui.text("Kalt"))
  // {
  //   ui.layout_props({.Floating})
  //   ui.layout_offset(tt.global_pos(gm.special_entities[.Player]) - {2, 17})
  //   ui.layout_text_color({0.5, 0.5, 1.0})
  //   ui.layout_text_size(0.25)
  // }

  if ui.P(ui.text("Scientist"))
  {
    ui.layout_props({.Floating})
    ui.layout_offset(tt.global_pos(gm.special_entities[.Debug]) - {7, 16.5})
    ui.layout_text_color({0.5, 0.5, 0.5})
    ui.layout_text_size(0.25)
  }

  // if ui.P(ui.box("Banner"))
  // {
  //   ui.layout_props({.Floating})
  //   ui.layout_offset({50, 50})
  //   // ui.layout_width(ui.fit_children())
  //   ui.layout_width(ui.px(40))
  //   ui.layout_height(ui.px(8))
  //   ui.layout_color({0.4, 0.4, 0.4, 0.9})
  //   ui.layout_child_justify({nil, .Center})

  //   if ui.P(ui.text("Text"))
  //   {
  //     ui.layout_text_size(0.5)
  //   }
  // }

  ui.end_tree(dt)

  gm.prev_keys = platform.get_input_state().keys
  gm.prev_mouse_btns = platform.get_input_state().mouse_btns

  clear(&global.temp.noise_sources)
  free_finished_sounds()
  mem.arena_clear(&global.frame_arena)

  set_active_game(nil)
}

interpolate_games :: proc(curr_gm, prev_gm, res_gm: ^Game, alpha: f32)
{
  game_copy(res_gm, curr_gm)

  if !curr_gm.interpolate do return

  curr_tt := &curr_gm.transform_tree
  prev_tt := &prev_gm.transform_tree

  if prev_gm.started && prev_gm.active_zone == curr_gm.active_zone
  {
    res_gm.camera.pos = vmath.lerp(prev_gm.camera.pos, curr_gm.camera.pos, alpha)
  }

  // - Interpolate entities ---
  for i in 1..<len(res_gm.entities)
  {
    curr_en := &curr_gm.entities[i]
    prev_en := &prev_gm.entities[i]

    if curr_en.gen == prev_en.gen && curr_en.flags.interpolate
    {
      lerped_pos := vmath.lerp(tt.global_pos(prev_en, prev_tt), tt.global_pos(curr_en, curr_tt), alpha)
      tt.set_global_pos(res_gm.entities[i], lerped_pos, &res_gm.transform_tree)

      lerped_scl := vmath.lerp(tt.global_scl(prev_en, prev_tt), tt.global_scl(curr_en, curr_tt), alpha)
      tt.set_global_scl(res_gm.entities[i], lerped_scl, &res_gm.transform_tree)

      lerped_rot := vmath.lerp_angle(tt.global_rot(prev_en, prev_tt), tt.global_rot(curr_en, curr_tt), alpha)
      tt.set_global_rot(res_gm.entities[i], lerped_rot, &res_gm.transform_tree)
    }
  }

  // - Interpolate debug entities ---
  if global.debug.enabled
  {
    for i in 0..<len(res_gm.debug_entities)
    {
      curr_den := &curr_gm.debug_entities[i]
      prev_den := &prev_gm.debug_entities[i]

      if debug_entity_is_same(curr_den^, prev_den^) && curr_den.flags.interpolate
      {
        lerped_pos := vmath.lerp(tt.global_pos(prev_den, prev_tt), tt.global_pos(curr_den, curr_tt), alpha)
        tt.set_global_pos(res_gm.debug_entities[i], lerped_pos, &res_gm.transform_tree)

        lerped_scl := vmath.lerp(tt.global_scl(prev_den, prev_tt), tt.global_scl(curr_den, curr_tt), alpha)
        tt.set_global_scl(res_gm.debug_entities[i], lerped_scl, &res_gm.transform_tree)

        lerped_rot := vmath.lerp_angle(tt.global_rot(prev_den, prev_tt), tt.global_rot(curr_den, curr_tt), alpha)
        tt.set_global_rot(res_gm.debug_entities[i], lerped_rot, &res_gm.transform_tree)
      }
    }
  }

  // - Interpolate particles ---
  for i in 0..<len(res_gm.particles)
  {
    curr_par := &curr_gm.particles[i]
    prev_par := &prev_gm.particles[i]

    if curr_par.gen == prev_par.gen && curr_par.props >= {.Active, .Interpolate} && prev_par.props >= {.Active}
    {
      res_gm.particles[i].pos = vmath.lerp(prev_par.pos, curr_par.pos, alpha)
      res_gm.particles[i].scl = vmath.lerp(prev_par.scl, curr_par.scl, alpha)
      res_gm.particles[i].rot = vmath.lerp_angle(prev_par.rot, curr_par.rot, alpha)
    }
  }
}

Camera :: struct
{
  pos:  v2f32,
  zoom: f32,
}

CAMERA_DEFAULT :: Camera{{0, 0}, 1}

camera_lookat_point :: proc(camera: ^Camera, point: v2f32, bounds: [2]Range(f32))
{
  viewport_half := VIEWPORT_SIZE / 2
  world_half_extents := viewport_half * camera.zoom
  center := point

  for bound, axis in bounds
  {
    min_center := bound.min + world_half_extents[axis]
    max_center := bound.max - world_half_extents[axis]
    if max_center < min_center
    {
      center[axis] = (bound.min + bound.max) / 2
    }
    else
    {
      center[axis] = clamp(point[axis], min_center, max_center)
    }
  }

  camera.pos = center / camera.zoom - viewport_half
}

@(require_results)
screen_to_world :: proc(pos: v2f32, camera: Camera) -> v2f32
{
  viewport_pos := (pos - user.viewport.xy) * (VIEWPORT_SIZE / user.viewport.zw)
  return (viewport_pos + camera.pos) * camera.zoom
}

@(require_results)
world_to_screen :: proc(pos: v2f32, camera: Camera) -> v2f32
{
  viewport_pos := (pos / camera.zoom) - camera.pos
  return viewport_pos * (user.viewport.zw / VIEWPORT_SIZE) + user.viewport.xy
}

Noise_Source :: struct
{
  value: f32,
  pos:   v2f32,
}

emit_noise :: proc(value: f32, pos: v2f32)
{
  if !global.debug.silence_noise
  {
    append(&global.temp.noise_sources, Noise_Source{value, pos})
  }
}

noise_at :: proc(pos: v2f32) -> (value: f32)
{
  for source in global.temp.noise_sources
  {
    K :: 5.0
    dist := vmath.distance(pos, source.pos)
    value += max(source.value - dist/K, 0)
  }

  return
}

noise_at__test :: proc(pos: v2f32, val: f32, pos2: v2f32) -> (value: f32)
{
  K :: 5.0
  dist := vmath.distance(pos, pos2)
  value += max(val - dist/K, 0)
  return
}

// TODO(dg): Should be deferred until the start of the next frame.
set_active_zone :: proc(zone: Zone_Name, regen := false)
{
  gm := get_active_game()
  player := gm.special_entities[.Player]

  curr_zone := gm.active_zone
  gm.active_zone = zone

  clear_particles()

  if player != nil
  {
    tt.set_global_pos(player, {30, 30})
  }

  // TODO(dg): Only touch active entities?
  for &en in gm.entities do if entity_is_valid(en)
  {
    switch en.flags.zone_op
    {
    case .Clear:
      free_entity(gm, &en)

    case .Persist:
      panic("[game]: Zone change operation 'Persist' not yet implemented!")

    case .Move:
      continue
    }
  }

  // generate zone
  if curr_zone != zone || regen
  {
    switch zone
    {
    case .Wilderness:
      generate_wilderness()

    case .Shop:
      generate_shop()
    }

    log.infof("[game]: Set active zone to '%s'.\n", zone)
  }
}

harvest_entity :: proc(en: ^Entity)
{
  gm := get_active_game()
  // gm.player_inventory.items[.Flower] += 1
  item := roll_loot_table(en.loot_table)
  spawn_item(item, tt.global_pos(en))
  kill_entity(en)
}


// Entity ////////////////////////////////////////////////////////////////////////////////


MAX_ENTITIES  :: 10000

Entity :: struct
{
  ref:               Entity_Ref,
  gen:               u32,
  parent:            Entity_Ref,
  children:          [4]Entity_Ref,
  flags:             bit_field u8
  {
    update:      bool | 1,
    render:      bool | 1,
    interpolate: bool | 1,
    zone_op:     enum{Clear, Persist, Move} | 2,
  },
  props:             bit_set[Entity_Prop],
  name:              Entity_Name,
  name_str:          string,
  kind:              Entity_Kind,
  item_name:         Item_Name,
  #subtype xform:    tt.Transform,
  vel:               v2f32,
  input_dir:         v2f32,
  movement_speed:    f32,
  health:            i32,
  damage:            i32,
  speed_mult:        f32, // NOTE(dg): I need to figure out what the hell is going on
  flip_h:            bool,
  flip_v:            bool,
  tint:              v4f32,
  color:             v4f32,
  sprite:            Sprite_Name,
  hit_collider:      Shape,
  melee_collider:    Shape,
  collision_layer:   Collision_Layer,
  layer:             Entity_Layer,
  resolve_collision: proc(this, other: ^Entity, action: enum{Enter, Stay, Exit}),
  attack_timer:      Timer,
  death_timer:       Timer,
  hurt_grace_timer:  Timer,
  flee_timer:        Timer,
  flash_color_timer: Timer,
  flash_color:       v4f32,
  state:             Entity_State,
  state_data:        Entity_State_Data,
  state_ctx:         Entity_State_Context,
  state_run:         proc(this: ^Entity, ctx: ^Entity_State_Context),
  animation:         struct
  {
    data:       [Animation_State]Sprite_Or_Animation,
    state:      Animation_State,
    next_state: Animation_State,
    speed:      f32,
    duration:   f32,
    frame_idx:  u16,
    reverse:    bool,
    looping:    bool,
  },
  distort:           [2]struct
  {
    saved:  f32,
    target: f32,
    rate:   f32,
    state:  enum{Hold, Distort, Return},
  },
  fade:              [2]struct
  {
    saved:  v4f32,
    target: v4f32,
    rate:   f32,
    state:  enum{Hold, Fade, Return},
    comps:  bit_set[enum{R, G, B, A}],
  },
  equipped:          struct
  {
    weapon_name:  Weapon_Name,
    muzzle_timer: Timer,
  },
  shot_point:        tt.Transform,
  eject_point:       tt.Transform,
  loot_table:        Loot_Table_Name,
  target:            union{v2f32, Entity_Ref},
}

Entity_Ref :: struct
{
  id:  u32,
  gen: u32,
}

Entity_Prop :: enum
{
  Marked_For_Spawn,
  Marked_For_Death,
  Interpolate,
  Flip_To_Target,
  Flip_To_Movement,
  Flip_To_Parent,
  Kill_After_Time,
  Rotate_Over_Time,
  Flash_Color,
  Highlighted,
  Selectable,
  Collectable,
  Sneaking,
  Flee_Noise,
  Hostile,
}

Entity_State :: enum
{
  Idle,
  Walk,
  Harvest,
  Bob,
  Expand,
  Wander,
  Flee,
  Pursue,
}

Entity_State_Data :: struct #raw_union
{
  idle:           struct{},
  expand:         struct{},
  bob:            struct
  {
    state:        enum{Up, Down},
    displacement: f32,
  },
  wander:         struct
  {
    state:        enum{Choose, Move, Wait},
    point:        v2f32,
    wait_timer:   Timer,
  },
  flee:           struct
  {
    state:        enum{Choose, Move},
    point:        v2f32,
    count:        int,
  },
  pursue:         struct{},
}

Entity_State_Context :: struct
{
  dt:              f32,
  flee_speed_mult: Maybe(f32),
  flee_durr:       Maybe(f32),
}

Entity_Layer :: enum i16
{
  Blood_Pool = -3,
  Corpse,
  Weapon_Back,
  Base = 0,
  Item,
  Weapon_Front,
  Projectile,
}

Collision_Layer :: enum i16
{
  Nil,
  Player,
  Player_Projectile,
  Enemy,
  Item,
}

Entity_Kind :: enum
{
  Other,
  Creature,
  Projectile,
}

@(rodata)
NIL_ENTITY: Entity

@(rodata)
collision_matrix: [Collision_Layer]bit_set[Collision_Layer] = {
  .Nil               = {},
  .Player            = {.Item, .Enemy},
  .Player_Projectile = {.Enemy},
  .Enemy             = {.Player_Projectile, .Player},
  .Item              = {.Player},
}

entity_is_valid :: proc
{
  entity_valid_val,
  entity_valid_ptr,
}

entity_valid_val :: #force_inline proc(en: Entity) -> bool
{
  return en.ref.id != 0
}

entity_valid_ptr :: #force_inline proc(en: ^Entity) -> bool
{
  return en != nil && en.ref.id != 0
}

entity_is_same :: #force_inline proc(en_a, en_b: $E/Entity) -> bool
{
  return en_a.ref.id == en_b.ref.id && en_a.gen == en_b.gen
}

entity_from_ref :: proc(ref: Entity_Ref) -> (^Entity, bool) #optional_ok
{
  gm := get_active_game()
  en := &gm.entities[ref.id]

  if ref.id != 0 && ref.gen == en.gen
  {
    return en, true
  }
  else
  {
    return &NIL_ENTITY, false
  }
}

alloc_entity :: proc(gm: ^Game) -> ^Entity
{
  assert(gm.entities_cnt < len(gm.entities)-1)

  result := &NIL_ENTITY

  for &en, i in gm.entities[1:]
  {
    if en.ref.id == 0
    {
      en.ref.id = cast(u32) i + 1
      en.ref.gen = en.gen
      en.xform = tt.alloc_transform(&gm.transform_tree)
      en.resolve_collision = entity_resolve_collision_stub
      en.state_run = entity_state_idle

      result = &en

      gm.entities_cnt += 1
      break
    }
  }

  return result
}

free_entity :: proc(gm: ^Game, en: ^Entity)
{
  if !entity_is_valid(en) do return

  tt.free_transform(&gm.transform_tree, en.xform)
  gen := en.gen
  en^ = {}
  en.gen = gen + 1

  gm.entities_cnt -= 1
}

defer_entity_spawn :: proc(en: ^Entity)
{
  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)

  dfs_stack: [dynamic]Entity_Ref
  dfs_stack.allocator = mem.allocator(scratch)

  append(&dfs_stack, en.ref)

  for node in dfs_stack
  {
    node := entity_from_ref(node) or_continue
    node.flags.update = false
    node.flags.render = false
    node.props += {.Marked_For_Spawn}

    for child in node.children
    {
      if entity_is_valid(entity_from_ref(child))
      {
        append(&dfs_stack, child)
      }
    }
  }
}

kill_entity :: proc(en: ^Entity, kill_children := true)
{
  en.props += {.Marked_For_Death}

  if kill_children
  {
    for child_ref in en.children
    {
      child := entity_from_ref(child_ref) or_continue
      child.props += {.Marked_For_Death}
    }
  }
}

setup_entity :: proc(en: ^Entity, deferred: bool)
{
  en.tint = {1, 1, 1, 1}
  en.layer = .Base

  if deferred
  {
    defer_entity_spawn(en)
  }
  else
  {
    en.flags.update = true
    en.flags.render = true
  }
}

spawn_player :: proc() -> ^Entity
{
  gm := get_active_game()

  player := alloc_entity(gm)
  setup_entity(player, true)

  desc := &res.entities[.Player]

  player.name = .Player
  player.props += desc.props + {.Interpolate}
  player.movement_speed = res.creatures[.Player].speed
  player.animation.data = desc.animations
  player.collision_layer = .Player
  player.hit_collider = desc.hit_collider
  player.resolve_collision = entity_resolve_collision_player

  entity_play_animation(player, .Idle_Unarmed, looping=true)

  spawn_shadow(player, .Shadow_1, {0, -0.5})

  // - Weapon ---
  {
    weapon := alloc_entity(gm)
    setup_entity(weapon, false)

    weapon.props += {.Interpolate}
    weapon.shot_point = tt.alloc_transform(&gm.transform_tree, weapon)
    weapon.eject_point = tt.alloc_transform(&gm.transform_tree, weapon)

    tt.set_parent(weapon, player)

    // - Muzzle flash ---
    {
      muzzle_flash := alloc_entity(gm)
      setup_entity(muzzle_flash, false)

      muzzle_flash.props += {.Interpolate}
      muzzle_flash.flags.render = false
      muzzle_flash.animation.data[.Idle] = .Muzzle_Flash

      tt.set_parent(muzzle_flash, weapon)
      entity_attach_child(weapon, muzzle_flash)
    }

    entity_attach_child(player, weapon)
  }

  entity_set_zone_op(player, .Move)

  gm.special_entities[.Player] = player

  return player
}

spawn_entity :: proc(
  name: Entity_Name,
  pos: v2f32,
  sprite := Sprite_Name.Nil,
  deferred := false,
) -> (
  ^Entity,
){
  gm := get_active_game()

  en := alloc_entity(gm)
  setup_entity(en, deferred)

  en.name = name
  en.props = res.entities[name].props
  en.animation.data = res.entities[name].animations
  en.hit_collider = res.entities[name].hit_collider
  en.loot_table = res.entities[name].loot_table

  if sprite != .Nil
  {
    en.sprite = sprite
  }

  tt.local(en).scl = {1, 1}
  tt.local(en).pos = pos

  return en
}

spawn_npc :: proc(name: Entity_Name, pos: v2f32, deferred := false) -> ^Entity
{
  gm := get_active_game()

  npc := alloc_entity(gm)
  setup_entity(npc, deferred)

  desc := &res.entities[name]

  npc.name = name
  npc.name_str = "Scientist"
  npc.kind = desc.kind
  npc.props += {.Interpolate} + desc.props
  npc.layer = .Base
  npc.collision_layer = .Enemy
  npc.health = res.creatures[name].health
  npc.animation.data = desc.animations
  npc.hit_collider = desc.hit_collider

  tt.local(npc).pos = pos

  spawn_shadow(npc, .Shadow_1, {0, -0.5})

  return npc
}

spawn_creature :: proc(name: Entity_Name, pos: v2f32, deferred := false) -> ^Entity
{
  gm := get_active_game()

  creature := alloc_entity(gm)
  setup_entity(creature, deferred)

  desc := &res.entities[name]

  creature.name = name
  creature.kind = desc.kind
  creature.props += {.Interpolate} + desc.props
  creature.layer = .Base
  creature.collision_layer = .Enemy
  creature.resolve_collision = entity_resolve_collision_creature
  creature.health = res.creatures[name].health
  creature.animation.data = desc.animations
  creature.hit_collider = desc.hit_collider

  tt.local(creature).pos = pos

  #partial switch name
  {
  case .Nil:

  case .Zombie:
    entity_set_state(creature, .Wander)
    spawn_shadow(creature, .Shadow_1, {0, -0.5})

  case .Deer:
    entity_set_state(creature, .Wander)
    spawn_shadow(creature, .Shadow_3, {0, -1.5})

  case .Rabbit:
    entity_set_state(creature, .Idle)
    spawn_shadow(creature, res.creatures[name].shadow, {0, -1.5})

  case .Squirrel:
    entity_set_state(creature, .Idle)
    spawn_shadow(creature, .Shadow_1, {0.0, -1.5})
  }

  return creature
}

spawn_projectile :: proc(name: Entity_Name, pos: v2f32, deferred := false) -> ^Entity
{
  gm := get_active_game()

  projectile := alloc_entity(gm)
  setup_entity(projectile, deferred)

  projectile.name = name
  projectile.kind = res.entities[name].kind
  projectile.props += {.Interpolate, .Kill_After_Time}
  projectile.layer = .Projectile
  projectile.animation.data[.Idle] = .Bullet
  projectile.collision_layer = .Player_Projectile
  projectile.resolve_collision = entity_resolve_collision_projectile
  projectile.hit_collider = res.entities[name].hit_collider

  tt.local(projectile).pos = pos

  return projectile
}

spawn_item :: proc(name: Item_Name, pos: v2f32, deferred := false) -> ^Entity
{
  gm := get_active_game()

  item := alloc_entity(gm)
  setup_entity(item, deferred)

  desc := &res.items[name]

  item.name = .Item
  item.item_name = name
  item.props += {.Interpolate}
  item.layer = .Item
  item.collision_layer = .Item
  item.animation.data = desc.animations
  item.resolve_collision = entity_resolve_collision_item
  item.hit_collider = res.entities[.Item].hit_collider

  tt.local(item).pos = pos

  entity_set_state(item, .Bob)

  return item
}

spawn_corpse :: proc(owner: ^Entity, deferred := false) -> ^Entity
{
  gm := get_active_game()
  corpse := alloc_entity(gm)
  setup_entity(corpse, deferred)

  corpse.props += {.Interpolate}
  corpse.flip_h = owner.flip_h
  corpse.animation.data[.Idle] = res.creatures[owner.name].corpse
  corpse.layer = .Corpse

  tt.local(corpse).pos = tt.global_pos(owner)

  // - Blood pool ---
  {
    blood_pool := spawn_entity(res.creatures[owner.name].blood_pool, {0, 0}, deferred=deferred)
    blood_pool.props += {.Interpolate}
    blood_pool.layer = .Blood_Pool
    blood_pool.collision_layer = .Item

    entity_play_animation(blood_pool, .Expand, looping=false)

    entity_attach_child(corpse, blood_pool)
    tt.attach_child(corpse, blood_pool)
  }

  return corpse
}

spawn_shadow :: proc(owner: ^Entity, sprite: Sprite_Name, offet: v2f32, deferred := false) -> ^Entity
{
  gm := get_active_game()

  shadow := alloc_entity(gm)
  setup_entity(shadow, deferred)

  shadow.props += {.Interpolate, .Flip_To_Parent}
  shadow.color.rgb = 0.01
  shadow.tint.a = 0.5
  shadow.animation.data[.Idle] = sprite

  tt.local(shadow).pos = offet

  tt.set_parent(shadow, owner)
  entity_attach_child(owner, shadow)

  return shadow
}

entity_attach_child :: proc(parent, child: ^Entity) -> (ok: bool)
{
  for &slot in parent.children
  {
    if slot.id == 0
    {
      slot = child.ref
      child.parent = parent.ref
      return true
    }
  }

  return false
}

entity_child_at :: proc(en: ^Entity, idx: int) -> (res: ^Entity, ok: bool)
{
  return entity_from_ref(en.children[idx])
}

entity_play_animation :: proc(
  en: ^Entity,
  anim: Animation_State,
  looping: bool,
  reverse: bool = false,
  speed: f32 = 1.0,
){
  en.animation.next_state = anim
  en.animation.looping = looping
  en.animation.reverse = reverse
  en.animation.speed = speed
}

entity_animation_last_frame :: proc(en: ^Entity) -> u16
{
  anim, ok := en.animation.data[en.animation.state].(Animation_Name)
  if ok
  {
    return cast(u16) len(res.animations[anim].frames) - 1
  }
  else
  {
    return 0
  }
}

entity_animation_at_end :: proc(en: ^Entity) -> bool
{
  return (!en.animation.reverse && en.animation.frame_idx == entity_animation_last_frame(en)) ||
         ( en.animation.reverse && en.animation.frame_idx == 0)
}

entity_resolve_collision_stub :: proc(_, _: ^Entity, _: enum{Enter, Stay, Exit}) {}

entity_resolve_collision_player :: proc(this, other: ^Entity, action: enum{Enter, Stay, Exit})
{
  gm := get_active_game()

  if other.name == .Blood_Pool_M || other.name == .Blood_Pool_L
  {
    switch action
    {
    case .Enter:

    case .Stay:
      if key_down(.Space)
      {
        entity_harvest_blood(this, other)
      }
      else if key_just_up(.Space)
      {
        entity_set_state(this, .Idle)
      }

    case .Exit:
    }
  }
}

entity_resolve_collision_creature :: proc(this, other: ^Entity, action: enum{Enter, Stay, Exit})
{
  assert(this.kind == .Creature)

  if other.kind == .Projectile
  {
    if action == .Enter
    {
      this.health -= other.damage
      if this.health <= 0
      {
        kill_entity(this)

        item_kind := roll_loot_table(res.creatures[this.name].loot_table)
        if item_kind != .Nil
        {
          spawn_item(item_kind, tt.global_pos(this))
        }

        corpse := spawn_corpse(this)
        corpse.props += {.Flash_Color}
        corpse.flash_color = {1, 1, 1, 0}
        timer_start(&corpse.flash_color_timer, 0.05)
      }

      spawn_particles(.Hurt_Blood, tt.global_pos(this))

      this.props += {.Flash_Color}
      this.flash_color = {1, 1, 1, 0}
      timer_start(&this.flash_color_timer, 0.05)

      if .Flee_Noise in this.props
      {
        entity_set_state(this, .Flee)
      }
    }
  }
}

entity_resolve_collision_projectile :: proc(this, other: ^Entity, action: enum{Enter, Stay, Exit})
{
  kill_entity(this)
}

entity_resolve_collision_item :: proc(this, other: ^Entity, action: enum{Enter, Stay, Exit})
{
  gm := get_active_game()
  gm.player_inventory.items[this.item_name] += 1
  kill_entity(this)
}

entity_flip_vec :: proc(en: ^Entity) -> v2f32
{
  return {
    en.flip_h ? -1 : 1,
    en.flip_v ? -1 : 1,
  }
}

entity_flip_to_target :: proc(en: ^Entity, target: v2f32)
{
  weapon, has_weapon := entity_child_at(en, 1)

  en_pos := tt.global_pos(en)
  if en_pos.x > target.x
  {
    if has_weapon && !en.flip_h
    {
      weapon.flags.interpolate = false
    }

    en.flip_h = true
  }
  else
  {
    if has_weapon && en.flip_h
    {
      weapon.flags.interpolate = false
    }

    en.flip_h = false
  }

  if en.name == .Zombie do println(en.flip_h)
}

entity_xform :: proc(en: ^Entity) -> m3x3f32
{
  top_left :: proc(en: ^Entity) -> v2f32
  {
    pivot := res.sprites[en.sprite].pivot
    dim := tt.local(en).scl * {16, 16}
    local_pos := vmath.rotation_2x2f(tt.local(en).rot) * (-dim * pivot.xy)
    return local_pos + tt.local(en).pos
  }

  result := vmath.scale_3x3f(tt.local(en).scl)
  result = vmath.rotation_3x3f(tt.local(en).rot) * result
  result = vmath.translation_3x3f(top_left(en)) * result
  return result
}

entity_collider_update :: proc(en: ^Entity, dt: f32)
{
  switch &collider in en.hit_collider
  {
  case v2f32:
    collider = tt.global_pos(en) + res.entities[en.name].hit_collider.(v2f32)
    debug_circle(collider, 1)

  case Circle:
    collider.origin = tt.global_pos(en) + res.entities[en.name].hit_collider.(Circle).origin
    debug_circle(collider.origin, collider.radius)

  case Polygon:
    for i in 0..<len(collider.vertices)
    {
      col_desc := res.entities[en.name].hit_collider.(Polygon)
      v := entity_xform(en) * vmath.concat(col_desc.vertices[i], 1)
      collider.vertices[i] = v.xy
    }

    if polygon_is_rectangular(collider)
    {
      va, vc := collider.vertices[0], collider.vertices[2]
      debug_rect(va, v2f32{abs(va.x - vc.x), abs(va.y - vc.y)} / 16)
    }
    else
    {
      for vert in collider.vertices[:]
      {
        debug_circle(vert, 1)
      }
    }
  }
}

entity_move_to_point :: proc(en: ^Entity, p: v2f32, speed: f32) -> bool
{
  pos := tt.global_pos(en)
  new_pos := move_to_point(pos, p, speed)
  tt.set_global_pos(en, new_pos)

  if .Flip_To_Movement in en.props
  {
    en.flip_h = pos.x > p.x
  }

  return new_pos == p
}

entity_distort :: proc(en: ^Entity, axis: enum{Width, Height}, target, rate: f32)
{
  en.distort[axis].saved = tt.local(en).scl.x
  en.distort[axis].target = target
  en.distort[axis].rate = rate
  en.distort[axis].state = .Distort
}

entity_start_fade :: proc(en: ^Entity, prop: enum{Color, Tint}, comps: bit_set[enum{R, G, B, A}], target: v4f32, rate: f32)
{
  en.fade[prop].saved = (prop == .Color) ? en.color : en.tint
  en.fade[prop].target = target
  en.fade[prop].rate = rate
  en.fade[prop].state = .Fade
  en.fade[prop].comps = comps
}

entity_stop_fade :: proc(en: ^Entity, prop: enum{Color, Tint})
{
  en.fade[prop].state = .Return
}

entity_equip_weapon :: proc(en: ^Entity, kind: Weapon_Name)
{
  if !entity_is_valid(en) do return

  weapon, ok := entity_child_at(en, 1)
  if !ok do return

  weapon.flags.render = kind != .Nil
  weapon.animation.data[.Idle] = res.weapons[kind].sprite
  weapon.animation.data[.Fire] = res.weapons[kind].fire_anim
  weapon.animation.data[.Reload] = res.weapons[kind].reload_anim
  entity_play_animation(weapon, .Idle, true)

  gm := get_active_game()
  gm.weapon.kind = kind
  gm.weapon.spread = 0
  gm.weapon.ammo = res.weapons[kind].capacity
  gm.weapon.reloading = false

  if kind != .Nil
  {
    entity_holster_weapon(en, true)
  }
  else
  {
    gm.weapon.holstered = true
    en.equipped.weapon_name = kind
  }
}

entity_holster_weapon :: proc(en: ^Entity, holster: bool)
{
  if !entity_is_valid(en) do return

  gm := get_active_game()
  gm.weapon.holstered = holster

  weapon, ok := entity_child_at(en, 1)
  if !ok do return

  if gm.weapon.kind != .Nil
  {
    if holster
    {
      gm.weapon.spread = 0
      gm.weapon.reloading = false
      en.equipped.weapon_name = .Nil
      weapon.layer = .Weapon_Back
      weapon.flags.interpolate = false
      entity_play_animation(weapon, .Idle, true)
    }
    else
    {
      en.equipped.weapon_name = gm.weapon.kind
      weapon.layer = res.weapons[gm.weapon.kind].z_layer
      weapon.flags.interpolate = false
    }
  }
}

entity_harvest_blood :: proc(en, blood_pool: ^Entity)
{
  gm := get_active_game()

  entity_holster_weapon(en, true)
  entity_play_animation(en, .Harvest_Blood, false)
  entity_set_state(en, .Harvest)

  if entity_animation_at_end(en) && en.animation.state == en.animation.next_state
  {
    gm.player_inventory.blood += 5
    kill_entity(blood_pool)
    entity_set_state(en, .Idle)
  }
}

entity_set_zone_op :: proc(en: ^Entity, op: type_of(Entity{}.flags.zone_op))
{
  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)

  dfs_stack: [dynamic]Entity_Ref
  dfs_stack.allocator = mem.allocator(scratch)

  append(&dfs_stack, en.ref)

  for node in dfs_stack
  {
    node := entity_from_ref(node) or_continue
    node.flags.zone_op = op

    for child in node.children
    {
      if entity_is_valid(entity_from_ref(child))
      {
        append(&dfs_stack, child)
      }
    }
  }
}

entity_set_state :: proc(en: ^Entity, st: Entity_State, reset := false)
{
  if en.state != st || reset
  {
    en.state_data = {}
  }

  en.state = st

  switch en.state
  {
  case .Idle:   en.state_run = entity_state_idle
  case .Walk:   en.state_run = entity_state_walk
  case .Harvest:
  case .Bob:    en.state_run = entity_state_bob
  case .Expand:
  case .Wander: en.state_run = entity_state_wander
  case .Flee:   en.state_run = entity_state_flee
  case .Pursue: en.state_run = entity_state_pursue
  }
}

entity_state_idle :: proc(this: ^Entity, ctx: ^Entity_State_Context)
{
  gm := get_active_game()

  if this.name == .Player
  {
    anim: Animation_State
    handedness := res.weapons[gm.weapon.kind].handedness

    if key_down(.Space)
    {
      gm.holding_cross = true
      entity_play_animation(this, .Hold_Cross, true)
      entity_holster_weapon(this, true)
    }
    else
    {
      gm.holding_cross = false
    }

    if .Sneaking in this.props
    {
      if !gm.weapon.holstered
      {
        anim = (handedness == .One_Handed) ? .Sneak_Idle_One_Handed : .Sneak_Idle_Two_Handed
      }
      else
      {
        anim = .Sneak_Idle_Unarmed
      }
    }
    else
    {
      if !gm.weapon.holstered
      {
        anim = (handedness == .One_Handed) ? .Idle_One_Handed : .Idle_Two_Handed
      }
      else
      {
        anim = .Idle_Unarmed
      }
    }

    if gm.holding_cross
    {
      anim = .Hold_Cross
    }

    entity_play_animation(this, anim, looping=true)
  }
  else if this.kind == .Creature
  {
    entity_play_animation(this, .Idle, looping=true)
  }
}

entity_state_walk :: proc(this: ^Entity, ctx: ^Entity_State_Context)
{
  gm := get_active_game()

  anim: Animation_State
  if this.name == .Player
  {
    handedness := res.weapons[gm.weapon.kind].handedness
    if .Sneaking in this.props
    {
      if !gm.weapon.holstered
      {
        anim = (handedness == .One_Handed) ? .Sneak_Walk_One_Handed : .Sneak_Walk_Two_Handed
      }
      else
      {
        anim = .Sneak_Walk_Unarmed
      }
    }
    else
    {
      if !gm.weapon.holstered
      {
        anim = (handedness == .One_Handed) ? .Walk_One_Handed : .Walk_Two_Handed
      }
      else
      {
        anim = .Walk_Unarmed
      }
    }
  }

  entity_play_animation(this, anim, looping=true, reverse=(this.speed_mult < 0), speed=abs(this.speed_mult))
}

entity_state_wander :: proc(en: ^Entity, ctx: ^Entity_State_Context)
{
  gm := get_active_game()
  creature_desc := &res.creatures[en.name]
  wander := &en.state_data.wander
  en_pos := tt.global_pos(en)

  switch wander.state
  {
  case .Choose:
    point: [2]f32
    for attempts := 1; attempts <= 100; attempts += 1
    {
      point = cast(v2f32) rand.range_2i32(creature_desc.wander_range)
      point.x *= -1 if rand.boolean() else 1
      point.y *= -1 if rand.boolean() else 1
      point += en_pos

      if point_in_zone_bounds(point, gm.active_zone) do break

      if attempts == 100
      {
        log.warn("[game]: Maximum attempts reached at selecting creature wander point!\n")
        point = wander.point
        break
      }
    }

    wander.point = point
    wander.state = .Move

  case .Move:
    entity_play_animation(en, .Walk, looping=true)
    debug_circle(wander.point, 1, color={0, 0, 1, 0})

    arrived := entity_move_to_point(en, wander.point, creature_desc.speed*ctx.dt)
    if arrived
    {
      wander.state = .Wait
    }

  case .Wait:
    entity_play_animation(en, .Idle, looping=true)

    if !wander.wait_timer.ticking
    {
      duration := rand.range_f32({0.5, 5})
      timer_start(&wander.wait_timer, duration)
    }

    if timer_timeout(wander.wait_timer)
    {
      wander.wait_timer.ticking = false
      wander.state = .Choose
    }
  }
}

entity_state_flee :: proc(en: ^Entity, ctx: ^Entity_State_Context)
{
  assert(ctx != nil)

  gm := get_active_game()
  creature_desc := &res.creatures[en.name]
  flee := &en.state_data.flee
  en_pos := tt.global_pos(en)

  flee_speed_mult := ctx.flee_speed_mult.? or_else 2.5

  switch flee.state
  {
  case .Choose:
    point: [2]f32
    for
    {
      point = cast(v2f32) rand.range_2i32(creature_desc.flee_range)
      point.x *= -1 if rand.boolean() else 1
      point.y *= -1 if rand.boolean() else 1
      point += en_pos

      en.target = point

      if point_in_zone_bounds(point, gm.active_zone) do break
    }

    flee.point = point
    flee.state = .Move

  case .Move:
    speed := creature_desc.speed * flee_speed_mult * ctx.dt
    arrived := entity_move_to_point(en, flee.point, speed)
    if arrived
    {
      flee.count += 1
      if flee.count == creature_desc.flee_points
      {
        if .Hostile in en.props
        {
          en.health += 3
        }
        
        entity_set_state(en, .Wander)

        break
      }
      else
      {
        flee.state = .Choose
      }
    }

    entity_play_animation(en, .Walk, looping=true, speed=speed)
  }
}

entity_state_pursue :: proc(en: ^Entity, ctx: ^Entity_State_Context)
{
  assert(ctx != nil)

  gm := get_active_game()
  creature_desc := &res.creatures[en.name]

  target_pos: v2f32
  switch v in en.target
  {
  case v2f32:
    target_pos = v
  
  case Entity_Ref:
    target_en, ok := entity_from_ref(v)
    if ok
    {
      target_pos = tt.global_pos(target_en)
    }
  }

  if vmath.distance(tt.global_pos(en), target_pos) > 5
  {
    // en.vel = creature_desc.speed * vmath.normalize(target_pos - tt.global_pos(en))
    entity_move_to_point(en, target_pos, creature_desc.speed * ctx.dt)
    entity_play_animation(en, .Walk, true)
  }
  else
  {
    en.vel = {0, 0}
    entity_play_animation(en, .Idle, true)
  }
}

entity_state_bob :: proc(this: ^Entity, ctx: ^Entity_State_Context)
{
  SPEED :: 4.0
  DISPLACEMENT :: 1.0

  bob := &this.state_data.bob
  dy := SPEED * ctx.dt

  switch bob.state
  {
  case .Up:
    tt.local(this).pos.y -= dy
    bob.displacement += dy
    if bob.displacement >= DISPLACEMENT
    {
      bob.state = .Down
    }

  case .Down:
    tt.local(this).pos.y += dy
    bob.displacement -= dy
    if bob.displacement <= -DISPLACEMENT
    {
      bob.state = .Up
    }
  }
}

roll_loot_table :: proc(loot_table: Loot_Table_Name) -> Item_Name
{
  result: Item_Name

  for entry in res.loot_tables[loot_table]
  {
    if entry.rate != 0.0
    {
      result = entry.item
      break
    }
  }

  return result
}

day_light_color :: proc(t: f32) -> v4f32
{
  DAY_LENGTH :: 1.0 * 60.0
  NIGHT :: v4f32{0.09, 0.12, 0.21, 1.0}
  DAY   :: v4f32{1.00, 1.00, 1.00, 1.0}

  @(static)
  keys := [?]struct{hour: f32, color: v4f32}{
    { 0.0, NIGHT},
    { 5.0, NIGHT},
    { 6.5, {0.85, 0.65, 0.55, 1.0}},
    { 8.0, DAY},
    {17.0, DAY},
    {18.5, {0.90, 0.52, 0.38, 1.0}},
    {20.0, NIGHT},
    {24.0, NIGHT},
  }

  hour := math.mod(8.0 + 24.0 * t / DAY_LENGTH, 24.0)

  for i in 1..<len(keys)
  {
    if hour <= keys[i].hour
    {
      a, b := keys[i - 1], keys[i]
      t := (hour - a.hour) / (b.hour - a.hour)
      t = t * t * (3.0 - 2.0 * t)
      return a.color + (b.color - a.color) * t
    }
  }

  return NIGHT
}
