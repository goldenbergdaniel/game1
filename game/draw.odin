package game

import "core:slice"
import "basic/vmath"
import "basic/mem"
import "platform"
import "render"
import tt "transform_tree"
import "ui"

MAX_VERTEX_COUNT :: 40000
MAX_INDEX_COUNT  :: MAX_VERTEX_COUNT * 1.5

Vertex :: union
{
  Sprite_Vertex,
  GUI_Vertex,
}

Sprite_Vertex :: struct
{
  pos:   v2f32,
  tint:  v4f32,
  color: v4f32,
  uv:    v2f32,
  tex:   u32,
}

GUI_Vertex :: distinct Sprite_Vertex

Draw_State :: struct
{
  sprite_vertices:   [dynamic; MAX_VERTEX_COUNT]Sprite_Vertex,
  sprite_indices:    [dynamic; MAX_INDEX_COUNT]u16,
  gui_vertices:      [dynamic; MAX_VERTEX_COUNT]GUI_Vertex,
  gui_indices:       [dynamic; MAX_INDEX_COUNT]u16,
  sprite_vertex_buf: render.Buffer,
  sprite_index_buf:  render.Buffer,
  gui_vertex_buf:    render.Buffer,
  gui_index_buf:     render.Buffer,
  pipeline:          render.Pipeline,
  push_data:         struct
  {
    xform:           m3x3f32,
    light_color:     v4f32,
    vertex_buf:      u64,
  },  
}

draw_st: Draw_State

init_draw :: proc()
{
  render.init_renderer(slice.enumerated_array(&res.textures))

  draw_st.sprite_vertex_buf = render.create_buffer(.Storage, size_of(draw_st.sprite_vertices))
  draw_st.sprite_index_buf = render.create_buffer(.Index, cap(draw_st.sprite_indices) * size_of(u16))

  draw_st.gui_vertex_buf = render.create_buffer(.Storage, size_of(draw_st.sprite_vertices))
  draw_st.gui_index_buf = render.create_buffer(.Index, cap(draw_st.sprite_indices) * size_of(u16))

  draw_st.pipeline = render.create_graphics_pipeline({
    vert_shader_src = #load("shaders/out/shader.vert.spv"),
    frag_shader_src = #load("shaders/out/shader.frag.spv"),
    push_data_size = size_of(draw_st.push_data),
    color_attachment_fmt = render.get_color_target().format,
    depth_test_en = false,
    stencil_test_en = false,
    blend_en = true,
  })
}

flush_sprite_vertices :: proc()
{
  render.write_buffer(draw_st.sprite_vertex_buf, 
                      raw_data(draw_st.sprite_vertices[:]), 
                      len(draw_st.sprite_vertices) * size_of(Sprite_Vertex), 
                      0)

  render.write_buffer(draw_st.sprite_index_buf, 
                      raw_data(draw_st.sprite_indices[:]), 
                      len(draw_st.sprite_indices) * size_of(u16), 
                      0)

  render.draw_indexed(len(draw_st.sprite_indices), 1, 0, 0)

  clear(&draw_st.sprite_vertices)
  clear(&draw_st.sprite_indices)
}

flush_gui_vertices :: proc()
{
  render.write_buffer(draw_st.gui_vertex_buf, 
                      raw_data(draw_st.gui_vertices[:]), 
                      len(draw_st.gui_vertices) * size_of(GUI_Vertex), 
                      0)

  render.write_buffer(draw_st.gui_index_buf, 
                      raw_data(draw_st.gui_indices[:]), 
                      len(draw_st.gui_indices) * size_of(u16), 
                      0)

  render.draw_indexed(len(draw_st.gui_indices), 1, 0, 0)

  clear(&draw_st.gui_vertices)
  clear(&draw_st.gui_indices)
}

push_vertex :: proc(vertex: Vertex)
{
  switch v in vertex
  {
  case Sprite_Vertex:
    if len(draw_st.sprite_vertices) == cap(draw_st.sprite_vertices)
    {
      flush_sprite_vertices()
    }
    append(&draw_st.sprite_vertices, v)

  case GUI_Vertex:
    if len(draw_st.gui_vertices) == cap(draw_st.gui_vertices)
    {
      flush_gui_vertices()
    }
    append(&draw_st.gui_vertices, v)
  }
}

push_sprite_indices :: proc()
{
  @(static)
  layout: [6]u16 = {
    0, 1, 3, 
    1, 2, 3,
  }

  offset := cast(u16) len(draw_st.sprite_vertices) - 4

  for i in layout
  {
    append(&draw_st.sprite_indices, i + offset)
  }
}

push_gui_indices :: proc()
{
  @(static)
  layout: [6]u16 = {
    0, 1, 3, 
    1, 2, 3,
  }

  offset := cast(u16) len(draw_st.gui_vertices) - 4

  for i in layout
  {
    append(&draw_st.gui_indices, i + offset)
  }
}


// Sprite /////////////////////////////////////////////////////////////////////////////////////////


Sprite :: struct
{
  coord: v2f32,
  size:  v2f32,
  pivot: v3f32,
}

draw_ground :: proc(pos, dim: v2f32)
{
  xform := vmath.translation_3x3f(pos)
  xform *= vmath.scale_3x3f(dim)

  p1 := xform * v3f32{0, 0, 1}
  p2 := xform * v3f32{1, 0, 1}
  p3 := xform * v3f32{1, 1, 1}
  p4 := xform * v3f32{0, 1, 1}

  push_vertex(Sprite_Vertex{p1.xy, {1, 1, 1, 1}, {0, 0, 0, 0}, {0, 0}, u32(Texture_Name.Ground)})
  push_vertex(Sprite_Vertex{p2.xy, {1, 1, 1, 1}, {0, 0, 0, 0}, {1, 0}, u32(Texture_Name.Ground)})
  push_vertex(Sprite_Vertex{p3.xy, {1, 1, 1, 1}, {0, 0, 0, 0}, {1, 1}, u32(Texture_Name.Ground)})
  push_vertex(Sprite_Vertex{p4.xy, {1, 1, 1, 1}, {0, 0, 0, 0}, {0, 1}, u32(Texture_Name.Ground)})
  push_sprite_indices()
}

draw_sprite :: proc(
  sprite: Sprite_Name,
  pos:    v2f32,
  scl:    v2f32,
  rot:    f32 = 0,
  tint:   v4f32 = {1, 1, 1, 1},
  color:  v4f32 = {0, 0, 0, 0},
){
  sprite_data := &res.sprites[sprite]
  dim := scl * sprite_data.size
  offset := dim * sprite_data.pivot.xy

  xform := vmath.translation_3x3f(pos - offset)
  xform *= vmath.translation_3x3f(offset)
  xform *= vmath.rotation_3x3f(rot)
  xform *= vmath.translation_3x3f(-offset)
  xform *= vmath.scale_3x3f(dim)

  p1 := xform * v3f32{0, 0, 1}
  p2 := xform * v3f32{1, 0, 1}
  p3 := xform * v3f32{1, 1, 1}
  p4 := xform * v3f32{0, 1, 1}

  tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Sprite_Atlas].width), 
                                        f32(res.textures[.Sprite_Atlas].height),
                                        sprite_data.coord, 
                                        sprite_data.size)

  push_vertex(Sprite_Vertex{p1.xy, tint, color, tl, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(Sprite_Vertex{p2.xy, tint, color, tr, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(Sprite_Vertex{p3.xy, tint, color, br, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(Sprite_Vertex{p4.xy, tint, color, bl, u32(Texture_Name.Sprite_Atlas)})
  push_sprite_indices()
}

draw_gui_quad :: proc(
  sprite: Sprite_Name,
  pos:    v2f32,
  scl:    v2f32,
  rot:    f32 = 0,
  tint:   v4f32 = {1, 1, 1, 1},
  color:  v4f32 = {0, 0, 0, 0},
){
  sprite_data := &res.sprites[sprite]
  dim := scl * sprite_data.size
  offset := dim * sprite_data.pivot.xy

  xform := vmath.translation_3x3f(pos - offset)
  xform *= vmath.translation_3x3f(offset)
  xform *= vmath.rotation_3x3f(rot)
  xform *= vmath.translation_3x3f(-offset)
  xform *= vmath.scale_3x3f(dim)

  p1 := xform * v3f32{0, 0, 1}
  p2 := xform * v3f32{1, 0, 1}
  p3 := xform * v3f32{1, 1, 1}
  p4 := xform * v3f32{0, 1, 1}

  tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Sprite_Atlas].width), 
                                        f32(res.textures[.Sprite_Atlas].height),
                                        sprite_data.coord, 
                                        sprite_data.size)

  push_vertex(GUI_Vertex{p1.xy, tint, color, tl, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p2.xy, tint, color, tr, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p3.xy, tint, color, br, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p4.xy, tint, color, bl, u32(Texture_Name.Sprite_Atlas)})
  push_gui_indices()
}

draw_wui_quad :: proc(
  sprite: Sprite_Name,
  pos:    v2f32,
  scl:    v2f32,
  rot:    f32 = 0,
  tint:   v4f32 = {1, 1, 1, 1},
  color:  v4f32 = {0, 0, 0, 0},
  camera: Camera,
){
  sprite_data := &res.sprites[sprite]
  dim := scl * sprite_data.size
  offset := dim * sprite_data.pivot.xy

  xform := vmath.translation_3x3f(pos - offset)
  xform *= vmath.translation_3x3f(offset)
  xform *= vmath.rotation_3x3f(rot)
  xform *= vmath.translation_3x3f(-offset)
  xform *= vmath.scale_3x3f(dim)

  p1 := xform * v3f32{0, 0, 1}
  p2 := xform * v3f32{1, 0, 1}
  p3 := xform * v3f32{1, 1, 1}
  p4 := xform * v3f32{0, 1, 1}

  p1.xy = world_to_screan(p1.xy, camera)
  p2.xy = world_to_screan(p2.xy, camera)
  p3.xy = world_to_screan(p3.xy, camera)
  p4.xy = world_to_screan(p4.xy, camera)

  tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Sprite_Atlas].width), 
                                        f32(res.textures[.Sprite_Atlas].height),
                                        sprite_data.coord, 
                                        sprite_data.size)

  push_vertex(GUI_Vertex{p1.xy, tint, color, tl, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p2.xy, tint, color, tr, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p3.xy, tint, color, br, u32(Texture_Name.Sprite_Atlas)})
  push_vertex(GUI_Vertex{p4.xy, tint, color, bl, u32(Texture_Name.Sprite_Atlas)})
  push_gui_indices()
}


// Text //////////////////////////////////////////////////////////////////////////////////


draw_text :: proc(
  text:        string,
  pos:         v2f32,
  size:        f32 = 1,
  line_height: f32 = 1,
  color:       v4f32 = {1, 1, 1, 0},
){
  cursor: v2f32
  for r in text
  {
    if r == '\n'
    {
      cursor.x = 0
      cursor.y += 15 * line_height * size
      continue
    }

    glyph := ui.glyph_from_rune(r)
    tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Glyph_Atlas].width), 
                                          f32(res.textures[.Glyph_Atlas].height),
                                          v2f32(glyph.coord), 
                                          {f32(glyph.width), f32(glyph.height)})

    offset := pos + {cursor.x + glyph.bearing.x * size, cursor.y - glyph.bearing.y * size}
    offset.y += 10 * line_height * size

    xform := vmath.translation_3x3f(offset)
    cursor += glyph.advance * size

    xform *= vmath.scale_3x3f({f32(glyph.width), f32(glyph.height)} * size)

    p1 := xform * v3f32{0, 0, 1}
    p2 := xform * v3f32{1, 0, 1}
    p3 := xform * v3f32{1, 1, 1}
    p4 := xform * v3f32{0, 1, 1}

    push_vertex(GUI_Vertex{p1.xy, {1, 1, 1, 1}, color, tl, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p2.xy, {1, 1, 1, 1}, color, tr, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p3.xy, {1, 1, 1, 1}, color, br, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p4.xy, {1, 1, 1, 1}, color, bl, u32(Texture_Name.Glyph_Atlas)})
    push_gui_indices()
  }
}

draw_world_text :: proc(
  text:        string,
  pos:         v2f32,
  size:        f32 = 1,
  line_height: f32 = 1,
  color:       v4f32 = {1, 1, 1, 0},
  camera:      Camera,
){
  cursor: v2f32
  for r in text
  {
    if r == '\n'
    {
      cursor.x = 0
      cursor.y += 15 * line_height * size
      continue
    }

    glyph := ui.glyph_from_rune(r)
    tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Glyph_Atlas].width), 
                                          f32(res.textures[.Glyph_Atlas].height),
                                          v2f32(glyph.coord), 
                                          {f32(glyph.width), f32(glyph.height)})

    offset := pos + {cursor.x + glyph.bearing.x * size, cursor.y - glyph.bearing.y * size}
    offset.y += 10 * line_height * size

    xform := vmath.translation_3x3f(offset)
    cursor += glyph.advance * size

    xform *= vmath.scale_3x3f({f32(glyph.width), f32(glyph.height)} * size)

    p1 := xform * v3f32{0, 0, 1}
    p2 := xform * v3f32{1, 0, 1}
    p3 := xform * v3f32{1, 1, 1}
    p4 := xform * v3f32{0, 1, 1}

    p1.xy = world_to_screan(p1.xy, camera)
    p2.xy = world_to_screan(p2.xy, camera)
    p3.xy = world_to_screan(p3.xy, camera)
    p4.xy = world_to_screan(p4.xy, camera)

    push_vertex(GUI_Vertex{p1.xy, {1, 1, 1, 1}, color, tl, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p2.xy, {1, 1, 1, 1}, color, tr, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p3.xy, {1, 1, 1, 1}, color, br, u32(Texture_Name.Glyph_Atlas)})
    push_vertex(GUI_Vertex{p4.xy, {1, 1, 1, 1}, color, bl, u32(Texture_Name.Glyph_Atlas)})
    push_gui_indices()
  }
}

draw_decorated_text :: proc(
  text:        ui.Decorated_String,
  pos:         v2f32,
  size:        f32 = 1,
  line_height: f32 = 1,
){
  cursor: v2f32

  for chunk in text.chunks
  {
    color := v4f32{chunk.color.r, chunk.color.g, chunk.color.b, 0}
    {
      for r in chunk.text
      {
        if r == '\n'
        {
          cursor.x = 0
          cursor.y += 15 * line_height * size
          continue
        }

        glyph := ui.glyph_from_rune(r)
        tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Glyph_Atlas].width), 
                                              f32(res.textures[.Glyph_Atlas].height),
                                              v2f32(glyph.coord), 
                                              {f32(glyph.width), f32(glyph.height)})

        offset := pos + {cursor.x + glyph.bearing.x * size, cursor.y - glyph.bearing.y * size}
        offset.y += 10 * line_height * size

        xform := vmath.translation_3x3f(offset)
        cursor += glyph.advance * size

        xform *= vmath.scale_3x3f({f32(glyph.width), f32(glyph.height)} * size)

        p1 := xform * v3f32{0, 0, 1}
        p2 := xform * v3f32{1, 0, 1}
        p3 := xform * v3f32{1, 1, 1}
        p4 := xform * v3f32{0, 1, 1}

        push_vertex(GUI_Vertex{p1.xy, {1, 1, 1, 1}, color, tl, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p2.xy, {1, 1, 1, 1}, color, tr, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p3.xy, {1, 1, 1, 1}, color, br, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p4.xy, {1, 1, 1, 1}, color, bl, u32(Texture_Name.Glyph_Atlas)})
        push_gui_indices()
      }
    }
  }
}

draw_world_decorated_text :: proc(
  text:        ui.Decorated_String,
  pos:         v2f32,
  size:        f32 = 1,
  line_height: f32 = 1,
  camera:      Camera,
){
  cursor: v2f32

  for chunk in text.chunks
  {
    color := v4f32{chunk.color.r, chunk.color.g, chunk.color.b, 0}
    {
      for r in chunk.text
      {
        if r == '\n'
        {
          cursor.x = 0
          cursor.y += 15 * line_height * size
          continue
        }

        glyph := ui.glyph_from_rune(r)
        tl, tr, br, bl := render.uv_from_rect(f32(res.textures[.Glyph_Atlas].width), 
                                              f32(res.textures[.Glyph_Atlas].height),
                                              v2f32(glyph.coord), 
                                              {f32(glyph.width), f32(glyph.height)})

        offset := pos + {cursor.x + glyph.bearing.x * size, cursor.y - glyph.bearing.y * size}
        offset.y += 10 * line_height * size

        xform := vmath.translation_3x3f(offset)
        cursor += glyph.advance * size

        xform *= vmath.scale_3x3f({f32(glyph.width), f32(glyph.height)} * size)

        p1 := xform * v3f32{0, 0, 1}
        p2 := xform * v3f32{1, 0, 1}
        p3 := xform * v3f32{1, 1, 1}
        p4 := xform * v3f32{0, 1, 1}

        p1.xy = world_to_screan(p1.xy, camera)
        p2.xy = world_to_screan(p2.xy, camera)
        p3.xy = world_to_screan(p3.xy, camera)
        p4.xy = world_to_screan(p4.xy, camera)

        push_vertex(GUI_Vertex{p1.xy, {1, 1, 1, 1}, color, tl, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p2.xy, {1, 1, 1, 1}, color, tr, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p3.xy, {1, 1, 1, 1}, color, br, u32(Texture_Name.Glyph_Atlas)})
        push_vertex(GUI_Vertex{p4.xy, {1, 1, 1, 1}, color, bl, u32(Texture_Name.Glyph_Atlas)})
        push_gui_indices()
      }
    }
  }
}


// Game //////////////////////////////////////////////////////////////////////////////////


game_draw :: proc(gm: ^Game)
{
  set_active_game(gm)

  window_size := platform.window_get_size(&user.window)

  render.transition_image(render.get_color_target(), .Color_Attachment)

  render.begin_pass({
    pipeline = draw_st.pipeline,
    color_attachments = {{
      image = render.get_color_target(),
      load_op = .Clear,
      store_op = .Store,
      clear_color = {0, 0, 0, 1},
    }},
    index_buf = &draw_st.sprite_index_buf,
    viewport = user.viewport,
    scissor = {0, 0, window_size.x, window_size.y},
  })

  draw_st.push_data.xform = vmath.IDENTITY_3X3F
  draw_st.push_data.xform[1][1] *= -1
  draw_st.push_data.xform *= vmath.orthographic(0, VIEWPORT_WIDTH, 0, VIEWPORT_HEIGHT)
  draw_st.push_data.xform *= vmath.transform_3x3f(-gm.camera.pos, gm.camera.rot, gm.camera.scl)
  draw_st.push_data.light_color = gm.light_color
  draw_st.push_data.vertex_buf = draw_st.sprite_vertex_buf.addr
  render.push_data(&draw_st.push_data, size_of(draw_st.push_data))

  draw_ground({0, 0}, {MAP_SIZE, MAP_SIZE})

  // - Draw region ---
  // for tile_idx in 0..<len(gm.tiles)
  // {
  //   tile := &gm.tiles[tile_idx]
  //   if tile.sprite != .Nil
  //   {
  //     pos := cast(v2f32) tile_coord_from_idx(tile_idx)
  //     pos *= TILE_SIZE
  //     // pos += ({REGION_SPAN, REGION_SPAN}) * v2f32(region_coord)
  //     pos += {TILE_SIZE/2.0, TILE_SIZE/2.0}

  //     draw_sprite(tile.sprite, pos, scl={1.01, 1.01}, rot=f32(tile.rot))
  //   }
  // }

  // TODO(dg): Have one array of render objects so that entities,
  //           particles, and other objects can be sorted together.

  @(static)
  en_targets: [MAX_ENTITIES]^Entity
  en_targets_cnt: int
  for i in 0..<MAX_ENTITIES do if gm.entities[i].flags.render
  {
    en_targets[en_targets_cnt] = &gm.entities[i]
    en_targets_cnt += 1
  }

  slice.stable_sort_by(en_targets[:en_targets_cnt], proc(i, j: ^Entity) -> bool {
    if i.z_layer == j.z_layer
    {
      return i.z_index < j.z_index
    }
    else
    {
      return i.z_layer < j.z_layer
    }
  })

  // slice.sort_by(en_targets[:en_targets_cnt], proc(i, j: ^Entity) -> bool {
  //   if i.z_layer == j.z_layer
  //   {
  //     return tt.global_pos(i).y < tt.global_pos(j).y
  //   }
  //   else
  //   {
  //     return i.z_layer < j.z_layer
  //   }
  // })

  // - Draw entities ---
  for en in en_targets[:en_targets_cnt]
  {
    flip: v2f32
    flip.x = -1 if en.flip_h else 1
    flip.y = -1 if en.flip_v else 1

    en_pos := tt.global_pos(en)
    en_scl := tt.global_scl(en)
    en_rot := tt.global_rot(en)
    draw_sprite(en.sprite, en_pos, en_scl * flip, en_rot, en.tint, en.color)
  }

  // - Draw particle ---
  for &par in gm.particles do if .Render in par.props
  {
    draw_sprite(par.sprite, par.pos, par.scl, par.rot, par.tint, par.color)
  }

  // - Draw debug entities ---
  if global.debug.enabled
  {
    for &den in gm.debug_entities do if den.flags.render
    {
      den_pos := tt.global_pos(den)
      den_scl := tt.global_scl(den)
      den_rot := tt.global_rot(den)
      draw_sprite(den.sprite, den_pos, den_scl, den_rot, den.tint, den.color)
    }
  }

  flush_sprite_vertices()
  render.end_pass()

  set_active_game(nil)
}


// UI ////////////////////////////////////////////////////////////////////////////////////


ui_draw :: proc(tree: ^ui.Tree, space: enum{Screen, World}, camera := Camera{{0, 0}, {1, 1}, 0})
{
  scratch := mem.temp_begin(mem.get_scratch())
  defer mem.temp_end(scratch)

  window_size := platform.window_get_size(&user.window)

  ui.tree_resolve(tree, camera.pos, camera.scl)

  render.transition_image(render.get_color_target(), .Color_Attachment)
  
  render.begin_pass({
    pipeline = draw_st.pipeline,
    color_attachments = {{
      image = render.get_color_target(),
      load_op = .None,
      store_op = .Store,
    }},
    index_buf = &draw_st.sprite_index_buf,
    viewport = {0, 0, window_size.x, window_size.y},
    scissor = {0, 0, window_size.x, window_size.y},
  })

  draw_st.push_data.xform = vmath.IDENTITY_3X3F
  draw_st.push_data.xform[1][1] *= -1
  draw_st.push_data.xform *= vmath.orthographic(0, window_size.x, 0, window_size.y)
  draw_st.push_data.light_color = 1
  draw_st.push_data.vertex_buf = draw_st.gui_vertex_buf.addr
  render.push_data(&draw_st.push_data, size_of(draw_st.push_data))

  iter := ui.make_iterator_preorder(tree.root, scratch)
  for box in ui.iterate_preorder(&iter)
  {
    sprite := cast(Sprite_Name) box.sprite
    if sprite == nil
    {
      sprite = .UI_Rect
    }

    if space == .Screen
    {
      draw_gui_quad(sprite=sprite,
                    pos=box.rect_pos,
                    scl=box.rect_dim/16,
                    color=vmath.concat(box.color.rgb, 0),
                    tint={1, 1, 1, box.color.a})

      if box.decorated_text.len != 0
      {
        draw_decorated_text(text=box.decorated_text, 
                            pos=box.rect_pos, 
                            size=box.text_size, 
                            line_height=1)
      }
      else if box.text != ""
      {
        draw_text(text=box.text, 
                  pos=box.rect_pos, 
                  size=box.text_size, 
                  line_height=1,
                  color=vmath.concat(box.text_color, 0))
      }
    }
    else if space == .World
    {
      draw_wui_quad(sprite=sprite,
                    pos=box.rect_pos,
                    scl=box.rect_dim/16,
                    color=vmath.concat(box.color.rgb, 0),
                    tint={1, 1, 1, box.color.a},
                    camera=camera)

      if box.decorated_text.len != 0
      {
        draw_world_decorated_text(text=box.decorated_text, 
                                  pos=box.rect_pos, 
                                  size=box.text_size, 
                                  line_height=1,
                                  camera=camera)
      }
      else if box.text != ""
      {
        draw_world_text(text=box.text, 
                        pos=box.rect_pos, 
                        size=box.text_size, 
                        line_height=1,
                        color=vmath.concat(box.text_color, 0),
                        camera=camera)
      }
    }
  }

  flush_gui_vertices()
  render.end_pass()
}


// Util //////////////////////////////////////////////////////////////////////////////////


rgba_from_hsva :: proc(hsva: v4f32) -> (rgba: v4f32)
{
  h, s, v, a := hsva[0], hsva[1], hsva[2], hsva[3]

  if s == 0 do return {v, v, v, a}

  h6 := h * 6
  if h6 >= 6 do h6 = 0

  sector := cast(int) h6
  f := h6 - cast(f32) sector

  p := v * (1 - s)
  q := v * (1 - s * f)
  t := v * (1 - s * (1 - f))

  r, g, b: f32
  switch sector
  {
  case 0: r, g, b = v, t, p
  case 1: r, g, b = q, v, p
  case 2: r, g, b = p, v, t
  case 3: r, g, b = p, q, v
  case 4: r, g, b = t, p, v
  case 5: r, g, b = v, p, q
  }

  return {r, g, b, a}
}
