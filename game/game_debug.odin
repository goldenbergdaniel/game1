package game

import "core:time"
import "core:strings"
import "core:reflect"
import imgui "ext:dear_imgui"
import tt "transform_tree"
import "platform"

MAX_DEBUG_ENTITIES :: 1024

Debug_Entity :: struct
{
  ref:            Debug_Entity_Ref,
  gen:            u32,
  flags:          bit_field u8
  {
    update:      bool | 1,
    render:      bool | 1,
    interpolate: bool | 1,
    zone_op:     enum{Clear, Persist, Move} | 2,
  },
  props:          bit_set[Entity_Prop],
  #subtype xform: tt.Transform,
  color:          v4f32,
  tint:           v4f32,
  sprite:         Sprite_Name, 
}

Debug_Entity_Ref :: distinct Entity_Ref

debug_rect :: proc(
  pos:    v2f32,
  scale:  v2f32,
  color:  v4f32 = {0, 1, 0, 0.25},
) -> (
  ^Debug_Entity,
){
  result := push_debug_entity()
  tt.local(result).pos = pos
  tt.local(result).scale = scale
  result.color.rgb = color.rgb
  result.tint = {1, 1, 1, color.a}
  result.sprite = .UI_Rect

  return result
}

debug_circle :: proc(
  pos:    v2f32,
  radius: f32,
  color:  v4f32 = {0, 1, 0, 0.25},
) -> (
  ^Debug_Entity,
){
  result := push_debug_entity()
  tt.local(result).pos = pos
  tt.local(result).scl = {radius/8, radius/8}
  result.color.rgb = color.rgb
  result.tint = {1, 1, 1, color.a}
  result.sprite = .Circle

  return result
}

debug_entity_is_same :: #force_inline proc(den_a, ben_b: Debug_Entity) -> bool
{
  return den_a.ref.id == ben_b.ref.id && den_a.gen == ben_b.gen
}

push_debug_entity :: proc() -> ^Debug_Entity
{
  gm := get_active_game()

  result := &gm.debug_entities[gm.debug_entities_pos]
  result.flags.update = true
  result.flags.render = true
  result.props += {.Interpolate, .Marked_For_Death}

  tt.free_transform(&gm.transform_tree, result.xform)
  result.xform = tt.alloc_transform(&gm.transform_tree)

  gm.debug_entities_pos += 1
  if gm.debug_entities_pos == len(gm.debug_entities)
  {
    gm.debug_entities_pos = 0
  }

  return result
}

pop_debug_entity :: proc(den: ^Debug_Entity)
{
  gm := get_active_game()

  tt.free_transform(&gm.transform_tree, den.xform)
  den^ = {}
  gm.debug_entities_pos -= 1

  // NOTE(dg): This is not a good solution because it breaks interpolation.
  if gm.debug_entities_pos == -1
  {
    gm.debug_entities_pos = len(gm.debug_entities)-1
  }
}

update_debug_gui :: proc(gm: ^Game, dt: f32)
{
  set_active_game(gm)

  if true
  {
    imgui.Begin("General")

    cursor_pos := platform.get_cursor_position()
    player := gm.special_entities[.Player]
    player_pos := tt.global_pos(player)

    imgui.Text("Time elapsed: %.f s", gm.t)
    imgui.Text("Time delta: %.4f s", dt)

    imgui.PushID("Time multiplier")
    imgui.PushItemWidth(85)
    imgui.Text("Time multiplier:"); imgui.SameLine()
    imgui.InputFloat("", &gm.t_mult, 0.1, format="%.2f")
    gm.t_mult = clamp(gm.t_mult, 0, 3)
    imgui.PopItemWidth()
    imgui.PopID()

    imgui.Spacing()

    world_pos := screen_to_world(cursor_pos, gm.camera)
    imgui.Text("Cursor (Screen): (%.f, %.f)", cursor_pos.x, cursor_pos.y)
    imgui.Text("Cursor (World): (%.f, %.f)", world_pos.x, world_pos.y)
    imgui.Text("Zone: %s", res.zones[gm.active_zone].name)
    imgui.Text("Coordinates: (%.f, %.f)", player_pos.x, player_pos.y)

    imgui.Spacing()
    diff := time.tick_diff(update_start_tick, update_end_tick)
    update_durr_ms := time.duration_milliseconds(diff)
    imgui.Text("Update: %.3f ms", update_durr_ms)
    diff = time.tick_diff(render_start_tick, render_end_tick)
    render_durr_ms := time.duration_milliseconds(diff)
    imgui.Text("Render: %.3f ms", render_durr_ms)
    total_durr_ms := update_durr_ms + render_durr_ms
    imgui.Text(" Total: %.3f ms", total_durr_ms)
    imgui.Text("   FPS: %.f", 1.0/(total_durr_ms/1000))
    imgui.Spacing()

    imgui.PushID("Music volume")
    imgui.PushItemWidth(85)
    imgui.Text("Music volume:"); imgui.SameLine()
    imgui.InputFloat("", &global.audio.music_volume, 0.1, format="%.2f")
    global.audio.music_volume = clamp(global.audio.music_volume, 0, 10)
    imgui.PopItemWidth()
    imgui.PopID()

    imgui.Spacing()

    imgui.Checkbox("Show debug", &global.debug.enabled)
    imgui.Checkbox("Silence noise", &global.debug.silence_noise)
    if imgui.Button("Spawn deer")
    {
      if gm.entities_cnt < len(gm.entities)
      {
        spawn_creature(.Deer, tt.global_pos(player), deferred=true)
      }
    }

    imgui.End()
  }

  if true
  {
    imgui.Begin("Entity Inspector")

    en := entity_from_ref(global.debug.target_entity)

    imgui.Text("Ref:   [idx=%u, gen=%u]", en.ref.id, en.ref.gen)

    imgui.PushID("Pos")
    imgui.Text("Pos:  "); imgui.SameLine()
    imgui.InputFloat2("", &tt.local(en).pos)
    imgui.PopID()

    imgui.PushID("Rot")
    imgui.Text("Rot:  "); imgui.SameLine()
    imgui.InputFloat("", &tt.local(en).rot)
    imgui.PopID()

    imgui.PushID("Scale")
    imgui.Text("Scale:"); imgui.SameLine()
    imgui.InputFloat2("", &tt.local(en).scale)
    imgui.PopID()

    imgui.PushID("Vel")
    imgui.Text("Vel:  "); imgui.SameLine()
    imgui.InputFloat2("", &en.vel)
    imgui.PopID()

    imgui.PushID("Speed")
    imgui.Text("Speed:"); imgui.SameLine()
    imgui.InputFloat("", &en.movement_speed)
    imgui.PopID()

    imgui.PushID("State")
    imgui.Text("State: "); imgui.SameLine()
    text := strings.clone_to_cstring(reflect.enum_string(en.state))
    imgui.Text(text)
    delete(text)
    imgui.PopID()

    imgui.End()
  }

  set_active_game(nil)
}
