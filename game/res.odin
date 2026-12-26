#+feature dynamic-literals
package game

import "base:runtime"
import "core:image"
import "core:image/tga"
import "core:log"
import "core:os"
import "core:strings"
import "core:reflect"
import "basic/mem"
import "platform"
import "render"
import "ui"

Resources :: struct
{
  actions:     [Action_Name]platform.Input_Source,
  textures:    [Texture_Name]render.Image,
  sprites:     [Sprite_Name]Sprite,
  sounds:      [Sound_Name]Sound,
  animations:  [Animation_Name]Animation_Desc,
  entities:    [Entity_Name]Entity_Desc,
  zones:       [Zone_Name]Zone_Desc,
  particles:   [Particle_Name]Particle_Desc,
  creatures:   [Entity_Name]Creature_Desc,
  weapons:     [Weapon_Name]Weapon_Desc,
  items:       [Item_Name]Item_Desc,
  loot_tables: [Loot_Table_Name][dynamic]Loot_Table_Entry,
  map_image:   Image, 
}

Action_Name :: enum
{
  Nil,
  Up,
  Down,
  Right,
  Left,
  Sneak,
  Attack,
  Holster,
}

Texture_Name :: enum
{
  Ground,
  Sprite_Atlas,
  Glyph_Atlas,
}

Sprite_Name :: enum int
{
  Nil,

  Rect,
  UI_Rect,
  Circle,

  Shadow_1,
  Shadow_2,
  Shadow_3,

  Hunter_Idle_Unarmed_1,
  Hunter_Idle_Unarmed_2,
  Hunter_Idle_One_Handed_1,
  Hunter_Idle_One_Handed_2,
  Hunter_Idle_Two_Handed_1,
  Hunter_Idle_Two_Handed_2,
  Hunter_Walk_Unarmed_1,
  Hunter_Walk_Unarmed_2,
  Hunter_Walk_Unarmed_3,
  Hunter_Walk_Unarmed_4,
  Hunter_Walk_Unarmed_5,
  Hunter_Walk_One_Handed_1,
  Hunter_Walk_One_Handed_2,
  Hunter_Walk_One_Handed_3,
  Hunter_Walk_One_Handed_4,
  Hunter_Walk_One_Handed_5,
  Hunter_Walk_Two_Handed_1,
  Hunter_Walk_Two_Handed_2,
  Hunter_Walk_Two_Handed_3,
  Hunter_Walk_Two_Handed_4,
  Hunter_Walk_Two_Handed_5,
  Hunter_Sneak_Unarmed_1,
  Hunter_Sneak_Unarmed_2,
  Hunter_Sneak_Unarmed_3,
  Hunter_Sneak_Unarmed_4,
  Hunter_Sneak_Unarmed_5,
  Hunter_Sneak_One_Handed_1,
  Hunter_Sneak_One_Handed_2,
  Hunter_Sneak_One_Handed_3,
  Hunter_Sneak_One_Handed_4,
  Hunter_Sneak_One_Handed_5,
  Hunter_Sneak_Two_Handed_1,
  Hunter_Sneak_Two_Handed_2,
  Hunter_Sneak_Two_Handed_3,
  Hunter_Sneak_Two_Handed_4,
  Hunter_Sneak_Two_Handed_5,
  Hunter_Harvest_Blood_1,
  Hunter_Harvest_Blood_2,
  Hunter_Harvest_Blood_3,
  Hunter_Harvest_Blood_4,
  Hunter_Harvest_Blood_5,
  Hunter_Harvest_Blood_6,
  Hunter_Harvest_Blood_7,
  Hunter_Harvest_Blood_8,

  Pastor_Idle_Unarmed_1,
  Pastor_Idle_Unarmed_2,
  Pastor_Idle_One_Handed_1,
  Pastor_Idle_One_Handed_2,
  Pastor_Idle_Two_Handed_1,
  Pastor_Idle_Two_Handed_2,
  Pastor_Walk_Unarmed_1,
  Pastor_Walk_Unarmed_2,
  Pastor_Walk_Unarmed_3,
  Pastor_Walk_Unarmed_4,
  Pastor_Walk_Unarmed_5,
  Pastor_Walk_One_Handed_1,
  Pastor_Walk_One_Handed_2,
  Pastor_Walk_One_Handed_3,
  Pastor_Walk_One_Handed_4,
  Pastor_Walk_One_Handed_5,
  Pastor_Walk_Two_Handed_1,
  Pastor_Walk_Two_Handed_2,
  Pastor_Walk_Two_Handed_3,
  Pastor_Walk_Two_Handed_4,
  Pastor_Walk_Two_Handed_5,
  Pastor_Sneak_Unarmed_1,
  Pastor_Sneak_Unarmed_2,
  Pastor_Sneak_Unarmed_3,
  Pastor_Sneak_Unarmed_4,
  Pastor_Sneak_Unarmed_5,
  Pastor_Hold_Cross,

  NPC_Generic_Idle_1,
  NPC_Generic_Idle_2,

  Zombie_Idle_1,
  Zombie_Idle_2,
  Zombie_Walk_1,
  Zombie_Walk_2,
  Zombie_Walk_3,
  Zombie_Walk_4,
  Zombie_Walk_5,
  Zombie_Melee_1,
  Zombie_Melee_2,
  Zombie_Corpse,

  Revolver_1,
  Revolver_2,
  Revolver_3,
  Revolver_4,
  Revolver_5,
  Revolver_6,
  Rifle,
  Assault_Rifle_1,
  Assault_Rifle_2,
  Shotgun,
  Muzzle_Flash,
  Bullet,
  Smoke_Particle,
  Blood_Particle,
  Shell_Casing,

  Item_Venison,
  Item_Rabbit_Foot,
  Item_Squirrel_Tail,

  Deer_Idle_1,
  Deer_Idle_2,
  Deer_Idle_3,
  Deer_Idle_4,
  Deer_Walk_1,
  Deer_Walk_2,
  Deer_Walk_3,
  Deer_Walk_4,
  Deer_Corpse,

  Rabbit_Brown_Idle_1,
  Rabbit_Brown_Idle_2,
  Rabbit_Brown_Idle_3,
  Rabbit_Brown_Walk_1,
  Rabbit_Brown_Walk_2,
  Rabbit_Brown_Walk_3,
  Rabbit_Brown_Walk_4,
  Rabbit_Corpse,

  Squirrel_Idle_1,
  Squirrel_Idle_2,
  Squirrel_Idle_3,
  Squirrel_Idle_4,
  Squirrel_Walk_1,
  Squirrel_Walk_2,
  Squirrel_Walk_3,
  Squirrel_Walk_4,
  Squirrel_Corpse,

  Duck_Male_Idle_1,
  Duck_Male_Idle_2,
  Duck_Male_Idle_3,
  Duck_Male_Idle_4,
  // Duck_Male_Walk_1,
  // Duck_Male_Walk_2,
  // Duck_Male_Walk_3,
  // Duck_Male_Walk_4,
  Duck_Male_Corpse,

  Shadow_Rabbit_Idle,

  Blood_Pool_1,
  Blood_Pool_2,
  Blood_Pool_3,
  Blood_Pool_4,
  Blood_Pool_5,
  Blood_Pool_6,

  Grass_1,
  Grass_2,
  Grass_3,
  Chamomile,
  Sunflower,
  Tulip,
  Lavender,
  Brown_Mushroom,
  Red_Mushroom,
  Stump,
  Tree_Red,
  Tree_Orange,
  Tree_Yellow,
  Tree_Green,

  Heart_Healthy_1,
  Heart_Healthy_2,
  Heart_Healthy_3,
  Heart_Healthy_4,
  Heart_Healthy_5,
  Heart_Healthy_6,
  Heart_Bruised_1,
  Heart_Bruised_2,
  Heart_Bruised_3,
  Heart_Bruised_4,
  Heart_Bruised_5,
  Heart_Bruised_6,
  Heart_Damaged_1,
  Heart_Damaged_2,
  Heart_Damaged_3,
  Heart_Damaged_4,
  Heart_Damaged_5,
  Heart_Damaged_6,
  Heart_Critical_1,
  Heart_Critical_2,
  Heart_Critical_3,
  Heart_Critical_4,
  Heart_Critical_5,
  Heart_Critical_6,
  Heart_Dead,

  Tile_Wall,
  Tile_Plank_1,
  Tile_Plank_2,
  Tile_Floor_1,
  Tile_Floor_2,
  Tile_Floor_3,
}

Animation_Name :: enum
{
  Nil,

  Hunter_Idle_Unarmed,
  Hunter_Idle_One_Handed,
  Hunter_Idle_Two_Handed,
  Hunter_Walk_Unarmed,
  Hunter_Walk_One_Handed,
  Hunter_Walk_Two_Handed,
  Hunter_Sneak_Walk_Unarmed,
  Hunter_Sneak_Walk_One_Handed,
  Hunter_Sneak_Walk_Two_Handed,
  Hunter_Harvest_Blood,

  Pastor_Idle_Unarmed,
  Pastor_Idle_One_Handed,
  Pastor_Idle_Two_Handed,
  Pastor_Walk_Unarmed,
  Pastor_Walk_One_Handed,
  Pastor_Walk_Two_Handed,
  Pastor_Sneak_Walk_Unarmed,
  // Pastor_Sneak_Walk_One_Handed,
  // Pastor_Sneak_Walk_Two_Handed,
  // Pastor_Harvest_Blood,

  NPC_Generic_Idle,

  Zombie_Idle,
  Zombie_Walk,
  Zombie_Melee,

  Deer_Idle,
  Deer_Walk,

  Rabbit_Idle,
  Rabbit_Walk,

  Squirrel_Idle,
  Squirrel_Walk,

  Duck_Male_Idle,

  Blood_Pool_Expand_M,
  Blood_Pool_Expand_L,

  Revolver_Fire,
  Revolver_Reload,
  Assault_Rifle_Fire,

  Heart_Healthy,
  Heart_Bruised,
  Heart_Damaged,
  Heart_Critical,
}

Animation_State :: enum
{
  Idle,
  Idle_Unarmed,
  Idle_One_Handed,
  Idle_Two_Handed,
  Walk,
  Walk_Unarmed,
  Walk_One_Handed,
  Walk_Two_Handed,
  Sneak_Idle_Unarmed,
  Sneak_Idle_One_Handed,
  Sneak_Idle_Two_Handed,
  Sneak_Walk_Unarmed,
  Sneak_Walk_One_Handed,
  Sneak_Walk_Two_Handed,
  Harvest_Blood,
  Hold_Cross,
  Expand,
  Fire,
  Reload,
}

Sprite_Or_Animation :: union #shared_nil
{
  Sprite_Name,
  Animation_Name,
}

Sound_Name :: enum
{
  Nil,
  Thunk,
  Gun_Shot,
  Minecraft,
  Forest_Ambience,
}

Sound_Group :: enum
{
  Nil,
  Ambience,
  Music,
  Effect,
}

Entity_Name :: enum
{
  Nil,

  Player,
  Item,
  Bullet,

  Blood_Pool_M,
  Blood_Pool_L,

  NPC_Generic,

  Zombie,
  Deer,
  Rabbit,
  Squirrel,
  Duck,

  Grass_1,
  Grass_2,
  Grass_3,
  Chamomile,
  Sunflower,
  Tulip,
  Lavender,
  Brown_Mushroom,
  Red_Mushroom,
  Stump,
  Tree_Red,
  Tree_Orange,
  Tree_Yellow,
  Tree_Green,
}

Item_Name :: enum
{
  Nil,
  Venison,
  Rabbit_Foot,
  Squirrel_Tail,
  Chamomile,
  Sunflower,
  Tulip,
  Lavender,
  Brown_Mushroom,
  Red_Mushroom,
}

Weapon_Name :: enum
{
  Nil,
  Revolver,
  Rifle,
  Assault_Rifle,
}

Loot_Table_Name :: enum
{
  Nil,
  Deer,
  Rabbit,
  Squirrel,
  Chamomile,
  Sunflower,
  Tulip,
  Lavender,
  Brown_Mushroom,
  Red_Mushroom,
}

Particle_Name :: enum
{
  Nil,
  Gun_Smoke,
  Hurt_Blood,
  Shell_Casing,
}

Animation_Desc :: struct
{
  frames:     [dynamic]struct
  {
    sprite:   Sprite_Name,
    duration: f32,
  },
}

Particle_Desc :: struct
{
  sprite:        Sprite_Name,
  emmision_kind: Particle_Emmision_Kind,
  props:         bit_set[Particle_Prop],
  count:         Range(i32),
  kill_time:     Range(f32),
  drop_time:     Range(f32),
  spread:        f32,
  colors:        [dynamic; 8]v4f32,
  scl:           v2f32,
  scl_dt:        v2f32,
  scl_var:       f32,
  vel:           v2f32,
  vel_dt:        v2f32,
  dir:           f32,
  dir_dt:        f32,
  rot:           f32,
  rot_dt:        f32,
}

Entity_Desc :: struct
{
  animations:     [Animation_State]Sprite_Or_Animation,
  props:          bit_set[Entity_Prop],
  kind:           Entity_Kind,
  color:          v4f32,
  tint:           v4f32,
  hit_collider:   Shape,
  melee_collider: Shape,
  loot_table:     Loot_Table_Name,
}

Creature_Desc :: struct
{
  corpse:          Sprite_Name,
  blood_pool:      Entity_Name,
  shadow:          Sprite_Name,
  shadow_offset:   v2f32,
  wander_range:    Range(i32),
  flee_range:      Range(i32),
  flee_points:     int,
  noise_threshold: f32,
  reaction_time:   f32,
  health:          i32,
  speed:           f32,
  view_dist:       f32,
  loot_table:      Loot_Table_Name,
}

Weapon_Desc :: struct #all_or_none
{
  sprite:            Sprite_Name,
  fire_anim:         Animation_Name,
  reload_anim:       Animation_Name,
  props:             bit_set[enum{Drop_Shell_Casing}],
  hold_off:          v2f32,
  holster_off:       v2f32,
  holster_rot:       f32,
  eject_off:         v2f32,
  shot_pos:          v2f32,
  shot_time:         f32,
  recoil_distortion: f32,
  spread_per_shot:   f32, // Spread added after each shot, in radians.
  max_spread:        f32, // Maximum deviation to either side of aim, in radians.
  reload_time:       f32,
  damage:            i32,
  speed:             f32,
  capacity:          u16,
  pitch:             f32,
  handedness:        enum{One_Handed, Two_Handed},
  z_layer:           Entity_Layer,
}

Item_Desc :: struct #all_or_none
{
  name:       string,
  animations: [Animation_State]Sprite_Or_Animation,
  value:      int,
}

Loot_Table_Entry :: struct #all_or_none
{
  item: Item_Name,
  rate: f32,
}

Image :: struct
{
  data:   []byte,
  width:  int,
  height: int,
}

res: Resources

init_resources :: proc(arena: ^mem.Arena)
{
  context.allocator = mem.allocator(arena)
  
  // - Actions ---
  {
    res.actions = [Action_Name]platform.Input_Source{
      .Nil = platform.Key_Kind.Nil,
      .Up = platform.Key_Kind.W,
      .Down = platform.Key_Kind.S,
      .Right = platform.Key_Kind.D,
      .Left = platform.Key_Kind.A,
      .Sneak = platform.Key_Kind.Left_Shift,
      .Attack = platform.Mouse_Btn_Kind.Left,
      .Holster = platform.Key_Kind.Q,
    }
  }

  // - Ground ---
  {
    img, err := tga.load("res/textures/ground.tga")
    if err != nil
    {
      panicf("Failed to open texture file!", err)
    }

    res.textures[.Ground] = render.create_texture(img.pixels[:], img.width, img.height, .R8G8B8A8_SRGB)

    res.map_image.data = img.pixels[:]
    res.map_image.width = img.width
    res.map_image.height = img.height
  }

  // - Sprites ---
  {
    sprite_atlas_path := "res/gen/sprite_atlas.tga"
    build_sprite_atlas("res/textures/", sprite_atlas_path)

    img, err := tga.load(sprite_atlas_path)
    if err != nil
    {
      panicf("Failed to open texture file!", err)
    }

    res.textures[.Sprite_Atlas] = render.create_texture(img.pixels[:], img.width, img.height, .R8G8B8A8_SRGB)

    for &sprite in res.sprites
    {
      sprite.pivot.xy = sprite.size * 0.5
    }

    res.sprites[.UI_Rect] = res.sprites[.Rect]
    res.sprites[.UI_Rect].pivot = {0.0, 0.0, 1}

    res.sprites[.Shadow_1].pivot = {3.5, 0.5, 0}
    res.sprites[.Shadow_2].pivot = {5.5, 0.5, 0}
    res.sprites[.Shadow_3].pivot = {7.5, 0.5, 0}

    res.sprites[.Tree_Red].pivot = {9.5, 39.0, 0}
    res.sprites[.Tree_Orange].pivot = {9.5, 39.0, 0}
    res.sprites[.Tree_Yellow].pivot = {9.5, 39.0, 0}
    res.sprites[.Tree_Green].pivot = {9.5, 39.0, 0}

    res.sprites[.Blood_Pool_1].pivot = {3.5, 1.0, 0}
    res.sprites[.Blood_Pool_2].pivot = {3.5, 2.0, 0}
    res.sprites[.Blood_Pool_3].pivot = {5.0, 3.0, 0}
    res.sprites[.Blood_Pool_4].pivot = {6.0, 4.0, 0}
    res.sprites[.Blood_Pool_5].pivot = {7.0, 5.0, 0}
    res.sprites[.Blood_Pool_6].pivot = {8.0, 6.0, 0}

    res.sprites[.Hunter_Idle_Unarmed_1    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Idle_Unarmed_2    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Idle_One_Handed_1 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Idle_One_Handed_2 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Idle_Two_Handed_1 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Idle_Two_Handed_2 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Unarmed_1    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Unarmed_2    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Walk_Unarmed_3    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Unarmed_4    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Unarmed_5    ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_One_Handed_1 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_One_Handed_2 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Walk_One_Handed_3 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_One_Handed_4 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_One_Handed_5 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Two_Handed_1 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Two_Handed_2 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Walk_Two_Handed_3 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Two_Handed_4 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Walk_Two_Handed_5 ].pivot = {2.5, 14.0, 0}
    res.sprites[.Hunter_Sneak_Unarmed_1   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Sneak_Unarmed_2   ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Unarmed_3   ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Unarmed_4   ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Unarmed_5   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Sneak_One_Handed_1].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Sneak_One_Handed_2].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_One_Handed_3].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_One_Handed_4].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_One_Handed_5].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Sneak_Two_Handed_1].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Sneak_Two_Handed_2].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Two_Handed_3].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Two_Handed_4].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Sneak_Two_Handed_5].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_1   ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Harvest_Blood_2   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_3   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_4   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_5   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_6   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Hunter_Harvest_Blood_7   ].pivot = {2.5, 13.0, 0}
    res.sprites[.Hunter_Harvest_Blood_8   ].pivot = {2.5, 13.0, 0}

    res.sprites[.Pastor_Idle_Unarmed_1    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Idle_Unarmed_2    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Idle_One_Handed_1 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Idle_One_Handed_2 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Idle_Two_Handed_1 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Idle_Two_Handed_2 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Unarmed_1    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Unarmed_2    ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Walk_Unarmed_3    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Unarmed_4    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Unarmed_5    ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_One_Handed_1 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_One_Handed_2 ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Walk_One_Handed_3 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_One_Handed_4 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_One_Handed_5 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Two_Handed_1 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Two_Handed_2 ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Walk_Two_Handed_3 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Two_Handed_4 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Walk_Two_Handed_5 ].pivot = {2.5, 13.0, 0}
    res.sprites[.Pastor_Sneak_Unarmed_1   ].pivot = {2.5, 11.0, 0}
    res.sprites[.Pastor_Sneak_Unarmed_2   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Sneak_Unarmed_3   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Sneak_Unarmed_4   ].pivot = {2.5, 12.0, 0}
    res.sprites[.Pastor_Sneak_Unarmed_5   ].pivot = {2.5, 11.0, 0}
    res.sprites[.Pastor_Hold_Cross        ].pivot = {2.5, 13.0, 0}

    res.sprites[.NPC_Generic_Idle_1].pivot = {2.5, 13.0, 0}
    res.sprites[.NPC_Generic_Idle_2].pivot = {2.5, 13.0, 0}

    res.sprites[.Zombie_Idle_1].pivot = {2.5, 13.0, 0}
    res.sprites[.Zombie_Idle_2].pivot = {2.5, 12.0, 0}
    res.sprites[.Zombie_Walk_1].pivot = {2.5, 13.0, 0}
    res.sprites[.Zombie_Walk_2].pivot = {2.5, 12.0, 0}
    res.sprites[.Zombie_Walk_3].pivot = {2.5, 13.0, 0}
    res.sprites[.Zombie_Walk_4].pivot = {2.5, 13.0, 0}
    res.sprites[.Zombie_Walk_5].pivot = {2.5, 13.0, 0}

    res.sprites[.Revolver_1     ].pivot = {0.0, 3.0, 0}
    res.sprites[.Revolver_2     ].pivot = {0.0, 2.0, 0}
    res.sprites[.Revolver_3     ].pivot = {0.0, 3.0, 0}
    res.sprites[.Revolver_4     ].pivot = {0.0, 3.0, 0}
    res.sprites[.Revolver_5     ].pivot = {1.0, 3.0, 0}
    res.sprites[.Revolver_6     ].pivot = {0.0, 3.0, 0}
    res.sprites[.Rifle          ].pivot = {4.0, 3.0, 0}
    res.sprites[.Assault_Rifle_1].pivot = {4.0, 3.0, 0}
    res.sprites[.Assault_Rifle_2].pivot = {4.0, 3.0, 0}
    res.sprites[.Muzzle_Flash   ].pivot = {0.0, 1.5, 0}
    res.sprites[.Bullet         ].pivot = {2.0, 0.5, 0}

    res.sprites[.Deer_Idle_1].pivot = {5.5, 13.0, 0}
    res.sprites[.Deer_Idle_2].pivot = {6.5, 13.0, 0}
    res.sprites[.Deer_Idle_3].pivot = {5.5, 12.0, 0}
    res.sprites[.Deer_Idle_4].pivot = {5.5, 12.0, 0}
    res.sprites[.Deer_Walk_1].pivot = {5.0, 13.0, 0}
    res.sprites[.Deer_Walk_2].pivot = {5.0, 14.0, 0}
    res.sprites[.Deer_Walk_3].pivot = {5.0, 14.0, 0}
    res.sprites[.Deer_Walk_4].pivot = {5.0, 13.0, 0}
    res.sprites[.Deer_Corpse].pivot = {0.5, 1.0, 1}

    res.sprites[.Rabbit_Brown_Idle_1].pivot = {4.0, 8.0, 0}
    res.sprites[.Rabbit_Brown_Idle_2].pivot = {4.0, 7.0, 0}
    res.sprites[.Rabbit_Brown_Idle_3].pivot = {4.0, 7.0, 0}
    res.sprites[.Rabbit_Brown_Walk_1].pivot = {4.0, 9.0, 0}
    res.sprites[.Rabbit_Brown_Walk_2].pivot = {4.0, 9.0, 0}
    res.sprites[.Rabbit_Brown_Walk_3].pivot = {4.0, 10.0, 0}
    res.sprites[.Rabbit_Brown_Walk_4].pivot = {4.0, 10.0, 0}
    res.sprites[.Rabbit_Corpse].pivot = {5.5, 4.0, 0}

    res.sprites[.Squirrel_Idle_1].pivot = {5.5, 7.0, 0}
    res.sprites[.Squirrel_Idle_2].pivot = {5.5, 7.0, 0}
    res.sprites[.Squirrel_Idle_3].pivot = {5.5, 6.0, 0}
    res.sprites[.Squirrel_Idle_4].pivot = {5.5, 7.0, 0}
    res.sprites[.Squirrel_Walk_1].pivot = {3.5, 8.0, 0}
    res.sprites[.Squirrel_Walk_2].pivot = {3.5, 8.0, 0}
    res.sprites[.Squirrel_Walk_3].pivot = {3.5, 7.0, 0}
    res.sprites[.Squirrel_Walk_4].pivot = {3.5, 8.0, 0}
    res.sprites[.Squirrel_Corpse].pivot = {6.5, 4.0, 0}

    res.sprites[.Shadow_Rabbit_Idle].pivot = {5.0, 0.5, 0}
    
    for &sprite in res.sprites
    {
      sprite.pivot.xy /= sprite.size if sprite.pivot.z == 0 else 1
    }
  }

  // - Sounds ---
  {
    res.sounds = {
      .Nil             = {},
      .Thunk           = {path="res/sounds/thunk.wav",           group=.Effect},
      .Gun_Shot        = {path="res/sounds/gun_shot.wav",        group=.Effect},
      .Minecraft       = {path="res/sounds/minecraft.wav",       group=.Music},
      .Forest_Ambience = {path="res/sounds/forest_ambient.flac", group=.Ambience},
    }
  }

  // - Fonts ---
  {
    ui.set_dpi(uint(platform.get_display_dpi(&user.window)))

    // NOTE(dg): Size for Jersey10 must be [14, 28, 42, 56, 70, 84, 98]
    font, err := ui.load_font("res/fonts/Jersey10.ttf", 14, {}, arena)
    if err == nil
    {
      res.textures[.Glyph_Atlas] = render.create_texture(font.pixels, font.width, font.height, format=.A8_UNORM)
    }
    else
    {
      log.errorf("[ui]: Failed to read font (%v)\n", err)
    }
  }

  // - Zones ---
  {
    res.zones = {
      .Wilderness = {
        name = "The Wilderness",
        width = MAP_SIZE,
        height = MAP_SIZE,
      },
      .Shop = {
        name = "The Shop",
        width = 24 * TILE_SIZE,
        height = 12 * TILE_SIZE,
      },
    }

    for zone in res.zones
    {
      assert(zone.width * zone.height <= MAX_ZONE_TILES * TILE_SIZE * TILE_SIZE)
    }
  }

  // - Animations ---
  {
    res.animations = {
      .Nil = {},

      .Revolver_Fire = {
        frames = {
          {sprite=.Revolver_2, duration=0.08},
          {sprite=.Revolver_3, duration=0.10},
          {sprite=.Revolver_1, duration=0.02},
        },
      },
      .Revolver_Reload = {
        frames = {
          {sprite=.Revolver_4, duration=0.25},
          {sprite=.Revolver_5, duration=0.10},
          {sprite=.Revolver_6, duration=0.10},
          {sprite=.Revolver_4, duration=0.10},
        },
      },

      .Assault_Rifle_Fire = {
        frames = {
          {sprite=.Assault_Rifle_2, duration=0.08},
          {sprite=.Assault_Rifle_1, duration=0.10},
        },
      },

      .Hunter_Idle_Unarmed = {
        frames = {
          {sprite=.Hunter_Idle_Unarmed_1, duration=4.0},
          {sprite=.Hunter_Idle_Unarmed_2, duration=0.1},
        },
      },
      .Hunter_Idle_One_Handed = {
        frames = {
          {sprite=.Hunter_Idle_One_Handed_1, duration=4.0},
          {sprite=.Hunter_Idle_One_Handed_2, duration=0.1},
        },
      },
      .Hunter_Idle_Two_Handed = {
        frames = {
          {sprite=.Hunter_Idle_Two_Handed_1, duration=4.0},
          {sprite=.Hunter_Idle_Two_Handed_2, duration=0.1},
        },
      },
      .Hunter_Walk_Unarmed = {
        frames = {
          {sprite=.Hunter_Walk_Unarmed_1, duration=0.08},
          {sprite=.Hunter_Walk_Unarmed_2, duration=0.08},
          {sprite=.Hunter_Walk_Unarmed_3, duration=0.08},
          {sprite=.Hunter_Walk_Unarmed_4, duration=0.08},
          {sprite=.Hunter_Walk_Unarmed_5, duration=0.08},
        },
      },
      .Hunter_Walk_One_Handed = {
        frames = {
          {sprite=.Hunter_Walk_One_Handed_1, duration=0.08},
          {sprite=.Hunter_Walk_One_Handed_2, duration=0.08},
          {sprite=.Hunter_Walk_One_Handed_3, duration=0.08},
          {sprite=.Hunter_Walk_One_Handed_4, duration=0.08},
          {sprite=.Hunter_Walk_One_Handed_5, duration=0.08},
        },
      },
      .Hunter_Walk_Two_Handed = {
        frames = {
          {sprite=.Hunter_Walk_Two_Handed_1, duration=0.08},
          {sprite=.Hunter_Walk_Two_Handed_2, duration=0.08},
          {sprite=.Hunter_Walk_Two_Handed_3, duration=0.08},
          {sprite=.Hunter_Walk_Two_Handed_4, duration=0.08},
          {sprite=.Hunter_Walk_Two_Handed_5, duration=0.08},
        },
      },
      .Hunter_Sneak_Walk_Unarmed = {
        frames = {
          {sprite=.Hunter_Sneak_Unarmed_2, duration=0.08},
          {sprite=.Hunter_Sneak_Unarmed_3, duration=0.08},
          {sprite=.Hunter_Sneak_Unarmed_4, duration=0.08},
          {sprite=.Hunter_Sneak_Unarmed_5, duration=0.08},
          {sprite=.Hunter_Sneak_Unarmed_1, duration=0.08},
        },
      },
      .Hunter_Sneak_Walk_One_Handed = {
        frames = {
          {sprite=.Hunter_Sneak_One_Handed_2, duration=0.08},
          {sprite=.Hunter_Sneak_One_Handed_3, duration=0.08},
          {sprite=.Hunter_Sneak_One_Handed_4, duration=0.08},
          {sprite=.Hunter_Sneak_One_Handed_5, duration=0.08},
          {sprite=.Hunter_Sneak_One_Handed_1, duration=0.08},
        },
      },
      .Hunter_Sneak_Walk_Two_Handed = {
        frames = {
          {sprite=.Hunter_Sneak_Two_Handed_2, duration=0.08},
          {sprite=.Hunter_Sneak_Two_Handed_3, duration=0.08},
          {sprite=.Hunter_Sneak_Two_Handed_4, duration=0.08},
          {sprite=.Hunter_Sneak_Two_Handed_5, duration=0.08},
          {sprite=.Hunter_Sneak_Two_Handed_1, duration=0.08},
        },
      },
      .Hunter_Harvest_Blood = {
        frames = {
          {sprite=.Hunter_Harvest_Blood_1, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_2, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_3, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_4, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_5, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_6, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_7, duration=0.3},
          {sprite=.Hunter_Harvest_Blood_8, duration=0.3},
        },
      },

      .Pastor_Idle_Unarmed = {
        frames = {
          {sprite=.Pastor_Idle_Unarmed_1, duration=4.0},
          {sprite=.Pastor_Idle_Unarmed_2, duration=0.1},
        },
      },
      .Pastor_Idle_One_Handed = {
        frames = {
          {sprite=.Pastor_Idle_One_Handed_1, duration=4.0},
          {sprite=.Pastor_Idle_One_Handed_2, duration=0.1},
        },
      },
      .Pastor_Idle_Two_Handed = {
        frames = {
          {sprite=.Pastor_Idle_Two_Handed_1, duration=4.0},
          {sprite=.Pastor_Idle_Two_Handed_2, duration=0.1},
        },
      },
      .Pastor_Walk_Unarmed = {
        frames = {
          {sprite=.Pastor_Walk_Unarmed_1, duration=0.08},
          {sprite=.Pastor_Walk_Unarmed_2, duration=0.08},
          {sprite=.Pastor_Walk_Unarmed_3, duration=0.08},
          {sprite=.Pastor_Walk_Unarmed_4, duration=0.08},
          {sprite=.Pastor_Walk_Unarmed_5, duration=0.08},
        },
      },
      .Pastor_Walk_One_Handed = {
        frames = {
          {sprite=.Pastor_Walk_One_Handed_1, duration=0.08},
          {sprite=.Pastor_Walk_One_Handed_2, duration=0.08},
          {sprite=.Pastor_Walk_One_Handed_3, duration=0.08},
          {sprite=.Pastor_Walk_One_Handed_4, duration=0.08},
          {sprite=.Pastor_Walk_One_Handed_5, duration=0.08},
        },
      },
      .Pastor_Walk_Two_Handed = {
        frames = {
          {sprite=.Pastor_Walk_Two_Handed_1, duration=0.08},
          {sprite=.Pastor_Walk_Two_Handed_2, duration=0.08},
          {sprite=.Pastor_Walk_Two_Handed_3, duration=0.08},
          {sprite=.Pastor_Walk_Two_Handed_4, duration=0.08},
          {sprite=.Pastor_Walk_Two_Handed_5, duration=0.08},
        },
      },
      .Pastor_Sneak_Walk_Unarmed = {
        frames = {
          {sprite=.Pastor_Sneak_Unarmed_2, duration=0.08},
          {sprite=.Pastor_Sneak_Unarmed_3, duration=0.08},
          {sprite=.Pastor_Sneak_Unarmed_4, duration=0.08},
          {sprite=.Pastor_Sneak_Unarmed_5, duration=0.08},
          {sprite=.Pastor_Sneak_Unarmed_1, duration=0.08},
        },
      },
      // .Pastor_Sneak_Walk_One_Handed = {
      //   frames = {
      //     {sprite=.Pastor_Sneak_One_Handed_2, duration=0.08},
      //     {sprite=.Pastor_Sneak_One_Handed_3, duration=0.08},
      //     {sprite=.Pastor_Sneak_One_Handed_4, duration=0.08},
      //     {sprite=.Pastor_Sneak_One_Handed_5, duration=0.08},
      //     {sprite=.Pastor_Sneak_One_Handed_1, duration=0.08},
      //   },
      // },
      // .Pastor_Sneak_Walk_Two_Handed = {
      //   frames = {
      //     {sprite=.Pastor_Sneak_Two_Handed_2, duration=0.08},
      //     {sprite=.Pastor_Sneak_Two_Handed_3, duration=0.08},
      //     {sprite=.Pastor_Sneak_Two_Handed_4, duration=0.08},
      //     {sprite=.Pastor_Sneak_Two_Handed_5, duration=0.08},
      //     {sprite=.Pastor_Sneak_Two_Handed_1, duration=0.08},
      //   },
      // },
      // .Pastor_Harvest_Blood = {
      //   frames = {
      //     {sprite=.Pastor_Harvest_Blood_1, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_2, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_3, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_4, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_5, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_6, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_7, duration=0.3},
      //     {sprite=.Pastor_Harvest_Blood_8, duration=0.3},
      //   },
      // },

      .NPC_Generic_Idle = {
        frames = {
          {sprite=.NPC_Generic_Idle_1, duration=4.0},
          {sprite=.NPC_Generic_Idle_2, duration=0.1},
        },
      },

      .Blood_Pool_Expand_M = {
        frames = {
          {sprite=.Blood_Pool_1, duration=0.25},
          {sprite=.Blood_Pool_2, duration=0.25},
          {sprite=.Blood_Pool_3, duration=0.25},
        },
      },
      .Blood_Pool_Expand_L = {
        frames = {
          {sprite=.Blood_Pool_1, duration=0.15},
          {sprite=.Blood_Pool_2, duration=0.15},
          {sprite=.Blood_Pool_3, duration=0.15},
          {sprite=.Blood_Pool_4, duration=0.15},
          {sprite=.Blood_Pool_5, duration=0.15},
          {sprite=.Blood_Pool_6, duration=0.15},
        },
      },

      .Deer_Idle = {
        frames = {
          {sprite=.Deer_Idle_1, duration=0.3},
          {sprite=.Deer_Idle_2, duration=0.3},
          {sprite=.Deer_Idle_3, duration=0.3},
          {sprite=.Deer_Idle_4, duration=0.3},
        },
      },
      .Deer_Walk = {
        frames = {
          {sprite=.Deer_Walk_1, duration=0.2},
          {sprite=.Deer_Walk_2, duration=0.2},
          {sprite=.Deer_Walk_3, duration=0.2},
          {sprite=.Deer_Walk_4, duration=0.2},
        },
      },

      .Rabbit_Idle = {
        frames = {
          {sprite=.Rabbit_Brown_Idle_1, duration=0.4},
          {sprite=.Rabbit_Brown_Idle_2, duration=0.2},
          {sprite=.Rabbit_Brown_Idle_3, duration=0.2},
        },
      },
      .Rabbit_Walk = {
        frames = {
          {sprite=.Rabbit_Brown_Walk_1, duration=0.2},
          {sprite=.Rabbit_Brown_Walk_2, duration=0.2},
          {sprite=.Rabbit_Brown_Walk_3, duration=0.2},
          {sprite=.Rabbit_Brown_Walk_4, duration=0.2},
        },
      },

      .Squirrel_Idle = {
        frames = {
          {sprite=.Squirrel_Idle_1, duration=0.3},
          {sprite=.Squirrel_Idle_2, duration=0.3},
          {sprite=.Squirrel_Idle_3, duration=0.3},
          {sprite=.Squirrel_Idle_4, duration=0.3},
        },
      },
      .Squirrel_Walk = {
        frames = {
          {sprite=.Squirrel_Walk_1, duration=0.2},
          {sprite=.Squirrel_Walk_2, duration=0.2},
          {sprite=.Squirrel_Walk_3, duration=0.2},
          {sprite=.Squirrel_Walk_4, duration=0.2},
        },
      },
      
      .Duck_Male_Idle = {
        frames = {
          {sprite=.Duck_Male_Idle_1, duration=0.3},
          {sprite=.Duck_Male_Idle_2, duration=0.3},
          {sprite=.Duck_Male_Idle_3, duration=0.3},
          {sprite=.Duck_Male_Idle_4, duration=0.3},
        },
      },

      .Zombie_Idle = {
        frames = {
          {sprite=.Zombie_Idle_1, duration=0.5},
          {sprite=.Zombie_Idle_2, duration=0.5},
        },
      },
      .Zombie_Walk = {
        frames = {
          {sprite=.Zombie_Walk_1, duration=0.2},
          {sprite=.Zombie_Walk_2, duration=0.2},
          {sprite=.Zombie_Walk_3, duration=0.2},
          {sprite=.Zombie_Walk_4, duration=0.2},
          {sprite=.Zombie_Walk_5, duration=0.2},
        },
      },
      .Zombie_Melee = {
        frames = {
          {sprite=.Zombie_Melee_1, duration=0.5},
          {sprite=.Zombie_Melee_2, duration=0.5},
        },
      },
  
      .Heart_Healthy = {
        frames = {
          {sprite=.Heart_Healthy_1, duration=0.14},
          {sprite=.Heart_Healthy_2, duration=0.14},
          {sprite=.Heart_Healthy_3, duration=0.14},
          {sprite=.Heart_Healthy_4, duration=0.14},
          {sprite=.Heart_Healthy_5, duration=0.14},
          {sprite=.Heart_Healthy_6, duration=0.14},
          {sprite=.Heart_Healthy_5, duration=0.14},
          {sprite=.Heart_Healthy_4, duration=0.14},
          {sprite=.Heart_Healthy_3, duration=0.14},
          {sprite=.Heart_Healthy_2, duration=0.14},
        },
      },
      .Heart_Bruised = {
        frames = {
          {sprite=.Heart_Bruised_1, duration=0.11},
          {sprite=.Heart_Bruised_2, duration=0.11},
          {sprite=.Heart_Bruised_3, duration=0.11},
          {sprite=.Heart_Bruised_4, duration=0.11},
          {sprite=.Heart_Bruised_5, duration=0.11},
          {sprite=.Heart_Bruised_6, duration=0.11},
          {sprite=.Heart_Bruised_5, duration=0.11},
          {sprite=.Heart_Bruised_4, duration=0.11},
          {sprite=.Heart_Bruised_3, duration=0.11},
          {sprite=.Heart_Bruised_2, duration=0.11},
        },
      },
      .Heart_Damaged = {
        frames = {
          {sprite=.Heart_Damaged_1, duration=0.08},
          {sprite=.Heart_Damaged_2, duration=0.08},
          {sprite=.Heart_Damaged_3, duration=0.08},
          {sprite=.Heart_Damaged_4, duration=0.08},
          {sprite=.Heart_Damaged_5, duration=0.08},
          {sprite=.Heart_Damaged_6, duration=0.08},
          {sprite=.Heart_Damaged_5, duration=0.08},
          {sprite=.Heart_Damaged_4, duration=0.08},
          {sprite=.Heart_Damaged_3, duration=0.08},
          {sprite=.Heart_Damaged_2, duration=0.08},
        },
      },
      .Heart_Critical = {
        frames = {
          {sprite=.Heart_Critical_1, duration=0.05},
          {sprite=.Heart_Critical_2, duration=0.05},
          {sprite=.Heart_Critical_3, duration=0.05},
          {sprite=.Heart_Critical_4, duration=0.05},
          {sprite=.Heart_Critical_5, duration=0.05},
          {sprite=.Heart_Critical_6, duration=0.05},
          {sprite=.Heart_Critical_5, duration=0.05},
          {sprite=.Heart_Critical_4, duration=0.05},
          {sprite=.Heart_Critical_3, duration=0.05},
          {sprite=.Heart_Critical_2, duration=0.05},
        },
      },
    }
  }

  // - Entities ---
  {
    for &en in res.entities
    {
      en.tint = {1, 1, 1, 1}
    }

    res.entities = {
      .Nil = {},

      .Player = {
        props = {.Flip_To_Target},
        animations = #partial {
          .Idle_Unarmed = .Hunter_Idle_Unarmed,
          .Idle_One_Handed = .Hunter_Idle_One_Handed,
          .Idle_Two_Handed = .Hunter_Idle_Two_Handed,
          .Walk_Unarmed = .Hunter_Walk_Unarmed, 
          .Walk_One_Handed = .Hunter_Walk_One_Handed,
          .Walk_Two_Handed = .Hunter_Walk_Two_Handed,
          .Sneak_Idle_Unarmed = .Hunter_Sneak_Unarmed_1,
          .Sneak_Idle_One_Handed = .Hunter_Sneak_One_Handed_1,
          .Sneak_Idle_Two_Handed = .Hunter_Sneak_Two_Handed_1,
          .Sneak_Walk_Unarmed = .Hunter_Sneak_Walk_Unarmed,
          .Sneak_Walk_One_Handed = .Hunter_Sneak_Walk_One_Handed,
          .Sneak_Walk_Two_Handed = .Hunter_Sneak_Walk_Two_Handed,
          .Harvest_Blood = .Hunter_Harvest_Blood,

          // .Idle_Unarmed = .Pastor_Idle_Unarmed,
          // .Idle_One_Handed = .Pastor_Idle_One_Handed,
          // .Idle_Two_Handed = .Pastor_Idle_Two_Handed,
          // .Walk_Unarmed = .Pastor_Walk_Unarmed, 
          // .Walk_One_Handed = .Pastor_Walk_One_Handed,
          // .Walk_Two_Handed = .Pastor_Walk_Two_Handed,
          // .Sneak_Idle_Unarmed = .Pastor_Sneak_Unarmed_1,
          // .Sneak_Walk_Unarmed = .Pastor_Sneak_Walk_Unarmed,
          // .Hold_Cross = .Pastor_Hold_Cross,
        },
        hit_collider = Circle{
          radius = 4,
        },
      },

      .Item = {
        hit_collider = Circle{
          radius = 3,
        },
      },

      .Bullet = {
        kind = .Projectile, 
        hit_collider = Circle{
          radius = 2,
        },
      },

      .Blood_Pool_M = {
        animations = #partial {
          .Idle = .Blood_Pool_1,
          .Expand = .Blood_Pool_Expand_M,
        },
        hit_collider = Circle{
          radius = 5,
        },
      },

      .Blood_Pool_L = {
        animations = #partial {
          .Idle = .Blood_Pool_1,
          .Expand = .Blood_Pool_Expand_L,
        },
        hit_collider = Circle{
          radius = 7,
        },
      },

      .NPC_Generic = {
        props = {.Flip_To_Target, .Selectable},
        animations = #partial {
          .Idle = .NPC_Generic_Idle,
        },
        hit_collider = Polygon{
          vertices = {{5, 2}, {11, 2}, {11, 16}, {5, 16}}, 
        },
      },

      .Deer = {
        kind = .Creature,
        props = {.Flee_Noise, .Flip_To_Movement},
        animations = #partial {
          .Idle = .Deer_Idle,
          .Walk = .Deer_Walk,
        },
        hit_collider = Circle{
          origin = {0, -5},
          radius = 6,
        },
      },
      .Rabbit = {
        kind = .Creature,
        props = {.Flee_Noise, .Flip_To_Movement},
        animations = #partial {
          .Idle = .Rabbit_Idle,
          .Walk = .Rabbit_Walk,
        },
        hit_collider = Circle{
          origin = {0, -2},
          radius = 4,
        },
      },
      .Squirrel = {
        kind = .Creature,
        props = {.Flee_Noise, .Flip_To_Movement},
        animations = #partial {
          .Idle = .Squirrel_Idle,
          .Walk = .Squirrel_Walk,
        },
        hit_collider = Circle{
          origin = {0, -2},
          radius = 4,
        },
      },
      .Duck = {
        kind = .Creature,
        props = {.Flee_Noise, .Flip_To_Movement},
        animations = #partial {
          .Idle = .Duck_Male_Idle,
        },
        hit_collider = Circle{
          origin = {0, -2},
          radius = 4,
        },
      },
      .Zombie = {
        kind = .Creature,
        props = {.Hostile, .Flip_To_Movement},
        animations = #partial {
          .Idle = .Zombie_Idle,
          .Walk = .Zombie_Walk,
        },
        hit_collider = Polygon{
          vertices = {{1, 2}, {9, 2}, {9, 16}, {1, 16}}, 
        },
        melee_collider = Circle{
          
        },
      },

      .Grass_1 = {
        animations = #partial {.Idle = .Grass_1},
      },
      .Grass_2 = {
        animations = #partial {.Idle = .Grass_2},
      },
      .Grass_3 = {
        animations = #partial {.Idle = .Grass_3},
      },
      .Lavender = {
        props = {.Selectable, .Collectable},
        animations = #partial {.Idle = .Lavender},
        hit_collider = Circle{
          radius = 4,
        },
        loot_table = .Lavender,
      },
      .Chamomile = {
        animations = #partial {.Idle = .Chamomile},
        props = {.Selectable, .Collectable},
        hit_collider = Circle{
          radius = 3,
        },
        loot_table = .Chamomile,
      },
      .Sunflower = {
        animations = #partial {.Idle = .Sunflower},
        props = {.Selectable, .Collectable},
        hit_collider = Circle{
          radius = 3,
        },
        loot_table = .Sunflower,
      },
      .Tulip = {
        animations = #partial {.Idle = .Tulip},
        props = {.Selectable, .Collectable},
        hit_collider = Circle{
          radius = 3,
        },
        loot_table = .Tulip,
      },
      .Brown_Mushroom = {
        animations = #partial {.Idle = .Brown_Mushroom},
        props = {.Selectable, .Collectable},
        hit_collider = Circle{
          radius = 3,
        },
        loot_table = .Brown_Mushroom,
      },
      .Red_Mushroom = {
        animations = #partial {.Idle = .Red_Mushroom},
        props = {.Selectable, .Collectable},
        hit_collider = Circle{
          radius = 3,
        },
        loot_table = .Red_Mushroom,
      },
      .Stump = {
        animations = #partial {.Idle = .Stump},
        hit_collider = Circle{
          radius = 4,
        },
      },
      .Tree_Red = {
        animations = #partial {.Idle = .Tree_Red},
      },
      .Tree_Orange = {
        animations = #partial {.Idle = .Tree_Orange},
      },
      .Tree_Yellow = {
        animations = #partial {.Idle = .Tree_Yellow},
      },
      .Tree_Green = {
        animations = #partial {.Idle = .Tree_Green},
      },
    }
  }

  // - Creatures ---
  {
    res.creatures = #partial {
      .Nil = {},
      .Player = {
        speed = 40,
      },
      .Zombie = {
        corpse = .Zombie_Corpse,
        blood_pool = .Blood_Pool_L,
        wander_range = {50, 100},
        flee_range = {100, 200},
        flee_points = 1,
        health = 50,
        speed = 15,
        view_dist = 100,
        loot_table = .Nil,
      },
      .Deer = {
        corpse = .Deer_Corpse,
        blood_pool = .Blood_Pool_L,
        wander_range = {10, 50},
        flee_range = {50, 100},
        flee_points = 3,
        noise_threshold = 30,
        reaction_time = 0.2,
        health = 3,
        speed = 35,
        loot_table = .Deer,
      },
      .Rabbit = {
        corpse = .Rabbit_Corpse,
        blood_pool = .Blood_Pool_M,
        shadow = .Shadow_Rabbit_Idle,
        wander_range = {10, 50},
        flee_range = {50, 100},
        flee_points = 3,
        noise_threshold = 35,
        reaction_time = 0.1,
        health = 1,
        speed = 25,
        loot_table = .Rabbit,
      },
      .Squirrel = {
        corpse = .Squirrel_Corpse,
        blood_pool = .Blood_Pool_M,
        shadow = .Shadow_1,
        wander_range = {10, 50},
        flee_range = {50, 100},
        flee_points = 3,
        noise_threshold = 35,
        reaction_time = 0.1,
        health = 1,
        speed = 20,
        loot_table = .Squirrel,
      },
    }
  }

  // - Weapons ---
  {
    res.weapons = {
      .Nil = {},
      .Revolver = {
        sprite = .Revolver_1,
        fire_anim = .Revolver_Fire,
        reload_anim = .Revolver_Reload,
        props = {},
        hold_off = {3.5, -6},
        holster_off = {-2.5, -6},
        holster_rot = rad_from_deg(90.0),
        eject_off = 0,
        shot_pos = {6.0, -1.5},
        shot_time = 0.35,
        recoil_distortion = 0.75,
        spread_per_shot = rad_from_deg(2.0),
        max_spread = rad_from_deg(8.0),
        reload_time = 3.0,
        damage = 1,
        speed = 512.0,
        capacity = 6,
        pitch = 0.7,
        handedness = .One_Handed,
        z_layer = .Weapon_Front,
      },
      .Rifle = {
        sprite = .Rifle,
        fire_anim = .Nil,
        reload_anim = .Nil,
        props = {.Drop_Shell_Casing},
        hold_off = {0.5, -6},
        holster_off = {-2.5, -12},
        holster_rot = rad_from_deg(90.0),
        eject_off = 0,
        shot_pos = {12.0, -1.5},
        shot_time = 1.0,
        recoil_distortion = 0.8,
        spread_per_shot = rad_from_deg(1.5),
        max_spread = rad_from_deg(6.0),
        reload_time = 5.0,
        damage = 2,
        speed = 512.0,
        capacity = 5,
        pitch = 0.8,
        handedness = .Two_Handed,
        z_layer = .Weapon_Front,
      },
      .Assault_Rifle = {
        sprite = .Assault_Rifle_1,
        fire_anim = .Assault_Rifle_Fire,
        reload_anim = .Nil,
        props = {.Drop_Shell_Casing},
        hold_off = {-1.5, -6},
        holster_off = {-2.5, -12},
        holster_rot = rad_from_deg(90.0),
        eject_off = {-10, 0},
        shot_pos = {12.0, -0.5},
        shot_time = 0.10,
        recoil_distortion = 0.9,
        spread_per_shot = rad_from_deg(1.0),
        max_spread = rad_from_deg(10.0),
        reload_time = 5.0,
        damage = 1,
        speed = 512.0,
        capacity = 30,
        pitch = 1.0,
        handedness = .Two_Handed,
        z_layer = .Weapon_Front,
      },
    }
  }

  // - Items ---
  {
    res.items = {
      .Nil = {},
      .Venison = {
        name = "Venison",
        animations = #partial {
          .Idle = .Item_Venison,
        },
        value = 3,
      },
      .Rabbit_Foot = {
        name = "Rabbit's Foot",
        animations = #partial {
          .Idle = .Item_Rabbit_Foot,
        },
        value = 5,
      },
      .Squirrel_Tail = {
        name = "Squirrel Tail",
        animations = #partial {
          .Idle = .Item_Squirrel_Tail,
        },
        value = 1,
      },
      .Chamomile = {
        name = "Chamomile",
        animations = #partial {
          .Idle = .Chamomile, 
        },
        value = 1,
      },
      .Sunflower = {
        name = "Sunflower",
        animations = #partial {
          .Idle = .Sunflower, 
        },
        value = 1,
      },
      .Tulip = {
        name = "Tulip",
        animations = #partial {
          .Idle = .Tulip,
        },
        value = 1,
      },
      .Lavender = {
        name = "Lavender",
        animations = #partial {
          .Idle = .Lavender, 
        },
        value = 1,
      },
      .Brown_Mushroom = {
        name = "Brown Mushroom",
        animations = #partial {
          .Idle = .Brown_Mushroom, 
        },
        value = 1,
      },
      .Red_Mushroom = {
        name = "Red Mushroom",
        animations = #partial {
          .Idle = .Red_Mushroom, 
        },
        value = 1,
      },
    }
  }

  // - Loot tables ---
  {
    res.loot_tables = {
      .Nil = {
        {item = .Nil, rate = 1.0},
      },
      .Deer = {
        {item = .Venison, rate = 1.0},
      },
      .Rabbit = {
        {item = .Rabbit_Foot, rate = 1.0},
      },
      .Squirrel = {
        {item = .Squirrel_Tail, rate = 1.0},
      },
      .Chamomile = {
        {item = .Chamomile, rate = 1.0},
      },
      .Sunflower = {
        {item = .Sunflower, rate = 1.0},
      },
      .Tulip = {
        {item = .Tulip, rate = 1.0},
      },
      .Lavender = {
        {item = .Lavender, rate = 1.0},
      },
      .Brown_Mushroom = {
        {item = .Brown_Mushroom, rate = 1.0},
      },
      .Red_Mushroom = {
        {item = .Red_Mushroom, rate = 1.0},
      },
    }

    for loot_table in res.loot_tables
    {
      sum: f32
      for entry in loot_table
      {
        sum += entry.rate
      }

      assert(sum == 1.0)
    }
  }

  // - Particles ---
  {
    res.particles = {
      .Nil = {},
      .Gun_Smoke = {
        sprite = .Smoke_Particle,
        emmision_kind = .Burst,
        props = {},
        colors = {{0.5, 0.5, 0.5, 0.5}, {0.4, 0.4, 0.4, 0.5}, {0.3, 0.3, 0.3, 0.5}},
        count = {1, 2},
        kill_time = {3.0, 3.0},
        scl = 0.7,
        scl_dt = {-0.5, -0.5},
        vel = {48.0, 48.0},
        vel_dt = {0, -120},
      },
      .Hurt_Blood = {
        sprite = .Blood_Particle,
        emmision_kind = .Burst,
        props = {.Drop},
        colors = {{0.3, 0, 0, 1}, {0.2, 0, 0, 1}, {0.1, 0, 0, 1}},
        count = {2, 5},
        drop_time = {0.05, 0.15},
        scl = 0.3,
        scl_var = 0.2,
        vel = {48, 48},
        vel_dt = {0, 256},
      },
      .Shell_Casing = {
        sprite = .Shell_Casing,
        emmision_kind = .Burst,
        props = {.Drop},
        count = {1, 1},
        drop_time = {0.19, 0.21},
        kill_time = {1, 1},
        scl = 0.5,
        vel = {16, 48},
        vel_dt = {0, 256},
      },
    }
  }


}

build_sprite_atlas :: proc(textures_path, atlas_path: string)
{
  MAX_ATLAS_WIDTH :: 256
  PADDING         :: 1

  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)

  walker: os.Walker
  defer os.walker_destroy(&walker)

  atlas_width, atlas_height: int
  max_sprite_height: int
  num_rows := 1

  // - First pass ---

  sprite_name_found: [Sprite_Name]bool
  sprite_name_found[.UI_Rect] = true

  os.walker_init(&walker, textures_path)
  for fi in os.walker_walk(&walker)
  {
    if fi.name[len(fi.name)-4:] != ".tga" do continue

    sprite_name_str: string
    for i in 0..<len(fi.name)-3
    {
      if fi.name[i:i+4] == ".tga"
      {
        sprite_name_str = fi.name[:i]
        break
      }
    }

    sprite_name := sprite_name_from_string(sprite_name_str)
    sprite_name_found[sprite_name] = true
    if sprite_name == nil && sprite_name_str != "nil" do continue

    sprite_img, err := tga.load(fi.fullpath, allocator=mem.allocator(scratch))
    defer tga.destroy(sprite_img)
    if err != nil
    {
      log.fatalf("[game]: Failed to open texture '%s'\n", fi.name)
      os.exit(1)
    }

    if atlas_width + sprite_img.width + PADDING > MAX_ATLAS_WIDTH
    {
      atlas_width = 0
      num_rows += 1
    }

    atlas_width += sprite_img.width + 1
    max_sprite_height = max(max_sprite_height, sprite_img.height)
  }

  for found, name in sprite_name_found do if !found
  {
    log.warnf("[game]: Sprite '%s' not found!\n", name)
  }

  max_sprite_height += PADDING

  atlas_width = MAX_ATLAS_WIDTH
  atlas_height = max_sprite_height * num_rows

  atlas_pixels := make([]image.RGBA_Pixel, atlas_width * atlas_height, context.allocator)
  atlas_pos: [enum{Abs, Rel}][2]int

  // - Second pass ---

  os.walker_init(&walker, textures_path)
  for fi in os.walker_walk(&walker)
  {
    if fi.name[len(fi.name)-4:] != ".tga" do continue

    sprite_name_str: string
    for i in 0..<len(fi.name)-3
    {
      if fi.name[i:i+4] == ".tga"
      {
        sprite_name_str = fi.name[:i]
        break
      }
    }

    sprite_name := sprite_name_from_string(sprite_name_str)
    if sprite_name == nil && sprite_name_str != "nil" do continue

    sprite_img, err := tga.load(fi.fullpath)
    defer tga.destroy(sprite_img)
    if err != nil
    {
      log.fatalf("[game]: Failed to open texture '%s'", fi.name)
      os.exit(1)
    }

    sprite_pos: int

    if atlas_pos[.Abs].x + sprite_img.width + PADDING > MAX_ATLAS_WIDTH
    {
      atlas_pos[.Abs].x = 0
      atlas_pos[.Abs].y += max_sprite_height
    }

    for r in 0..<sprite_img.height
    {
      for c in 0..<sprite_img.width
      {
        pos := atlas_pos[.Abs] + atlas_pos[.Rel]
        atlas_pixels[pos.x + (pos.y * atlas_width)].r = sprite_img.pixels[sprite_pos+0]
        atlas_pixels[pos.x + (pos.y * atlas_width)].g = sprite_img.pixels[sprite_pos+1]
        atlas_pixels[pos.x + (pos.y * atlas_width)].b = sprite_img.pixels[sprite_pos+2]
        atlas_pixels[pos.x + (pos.y * atlas_width)].a = sprite_img.pixels[sprite_pos+3]
        sprite_pos += 4
        atlas_pos[.Rel].x += 1
      }

      atlas_pos[.Rel].x = 0
      atlas_pos[.Rel].y += 1
    }

    res.sprites[sprite_name].coord = cast(v2f32) atlas_pos[.Abs]
    res.sprites[sprite_name].size = cast(v2f32) [2]int{sprite_img.width, sprite_img.height}

    atlas_pos[.Rel].y = 0
    atlas_pos[.Abs].x += sprite_img.width + PADDING
  }

  atlas, ok := image.pixels_to_image(atlas_pixels[:], atlas_width, atlas_height)
  if ok
  {
    err := tga.save_to_file(atlas_path, &atlas)
    if err != nil
    {
      log.errorf("[game]: Failed to save sprite atlas to file. (%s)\n", err)
    }
  }
  else
  {
    log.error("[game]: Failed to make sprite atlas image from pixels.")
  }
}

sprite_name_from_string :: proc(str: string) -> Sprite_Name
{
  for field in reflect.enum_fields_zipped(Sprite_Name)
  {
    if strings.equal_fold(field.name, str)
    {
      return Sprite_Name(field.value)
    }
  }

  return .Nil
}
