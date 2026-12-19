package game

import "basic/mem"
import "basic/rand"

MAP_SIZE       :: 768
TILE_SIZE      :: 8
MAX_ZONE_TILES :: 128 * 128

Zone_Name :: enum
{
  Wilderness,
  Shop,
}

Zone_Desc :: struct
{
  name:   string,
  width:  int,
  height: int,
}

Tile :: struct
{
  sprite: Sprite_Name,
  rot:    f16,
}

Tile_Coord :: distinct [2]f32

tile_idx_from_coord :: proc(coord: Tile_Coord) -> int
{
  gm := get_active_game()
  zone := res.zones[gm.active_zone]
  return int(coord.x + (coord.y * f32(zone.width / TILE_SIZE)))
}

tile_coord_from_idx :: proc(idx: int) -> Tile_Coord
{
  gm := get_active_game()
  zone := res.zones[gm.active_zone]
  return {f32(idx % (zone.width / TILE_SIZE)), f32(idx / (zone.width / TILE_SIZE))}
}

point_in_zone_bounds :: proc(point: v2f32, region: Zone_Name) -> bool
{
  gm := get_active_game()
  zone := res.zones[gm.active_zone]
  return point_rect_overlap(point, Rect{{0, 0}, {f32(zone.width), f32(zone.height)}})
}

generate_clump :: proc(names: []Entity_Name, count, radius: i32)
{
  gm := get_active_game()
  zone := res.zones[gm.active_zone]

  radius := min(radius, i32(zone.width/2), i32(zone.height/2))

  bounds := [2]Range(i32){
    {radius, i32(zone.width) - radius},
    {radius, i32(zone.height) - radius},
  }
  origin := rand.range_2i32(bounds)

  for _ in 0..<count
  {
    offset := rand.range_2i32({{-radius, radius}, {-radius, radius}})
    entity := spawn_entity(rand.choice_slice(names[:]), v2f32(origin + offset))
  }
}

generate_grid :: proc(names: []Entity_Name, size, margin: int, chance: f32)
{
  gm := get_active_game()
  zone := res.zones[gm.active_zone]

  span := size - 2 * margin

  for y := margin; y < zone.height - margin; y += size
  {
    for x := margin; x < zone.width - margin; x += size
    {
      if rand.range_f32({0, 1}) >= chance do continue

      pos := rand.range_2f32({
        {f32(x), f32(min(x + span, zone.width - margin))},
        {f32(y), f32(min(y + span, zone.height - margin))},
      })
      spawn_entity(rand.choice_slice(names[:]), pos)
    }
  }
}

generate_wilderness :: proc()
{
  gm := get_active_game()
  zone := &res.zones[.Wilderness]

  mem.zero(&gm.tiles[0], size_of(gm.tiles))

  {
    grasses := [?]Entity_Name{.Grass_1, .Grass_2, .Grass_3}

    generate_grid(grasses[:], 48, 12, 0.75)

    for _ in 0..<3
    {
      generate_clump(grasses[:], 16, 32)
    }
  }

  for _ in 0..<4
  {
    lavenders := [?]Entity_Name{.Lavender}
    generate_clump(lavenders[:], 8, 16)
  }

  for _ in 0..<4
  {
    flowers := [?]Entity_Name{.Chamomile, .Sunflower, .Tulip}
    generate_clump(flowers[:], 8, 16)
  }

  for _ in 0..<64
  {
    pos := rand.range_2f32({{0, f32(zone.width)}, {0, f32(zone.height)}})
    choice := cast(Entity_Name) rand.range_i32({i32(Entity_Name.Chamomile), i32(Entity_Name.Red_Mushroom)})
    spawn_entity(choice, pos)
  }

  // unpause_sound_group(.Ambience)
  // play_sound(.Forest_Ambience, volume=0.1)
}

generate_shop :: proc()
{
  gm := get_active_game()
  zone := &res.zones[.Shop]
  size := (zone.width / TILE_SIZE) * (zone.height / TILE_SIZE)

  mem.zero(&gm.tiles[0], size_of(gm.tiles))

  for tile_idx in 0..<len(gm.tiles[:size])
  {
    sprite: Sprite_Name

    roll := rand.range_i32({1, 5})
    switch roll
    {
    case 1:
      sprite = .Tile_Floor_1
    case 2:
      sprite = .Tile_Floor_3
    case:
      sprite = .Tile_Floor_2
    }

    gm.tiles[tile_idx].sprite = sprite

    @(static)
    rotations := [?]f16{0}
    gm.tiles[tile_idx].rot = rotations[rand.range_i32({0, len(rotations)-1})]
  }

  // NOTE(dg): Killing causes freeze
  // spawn_creature(.Zombie, {20, 20})

  pause_sound_group(.Ambience)
  reset_sound_group(.Ambience)
}
