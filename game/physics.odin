package game

import "core:math"
import "basic"
import "basic/vmath"

Circle :: struct
{
  origin: v2f32,
  radius: f32,
}

Rect :: struct
{
  origin: v2f32,
  size:   v2f32,
}

Polygon :: struct
{
  vertices: [dynamic; 8]v2f32,
}

Shape :: union
{
  v2f32,
  Circle,
  Polygon,
}

point_point_overlap :: proc(a: v2f32, b: v2f32) -> bool
{
  return a == b
}

point_rect_overlap :: proc(point: v2f32, rect: Rect) -> bool
{
  return point.x >= rect.origin.x && point.x <= rect.origin.x + rect.size.x &&
         point.y >= rect.origin.y && point.y <= rect.origin.y + rect.size.y
}

point_circle_overlap :: proc(point: v2f32, circle: Circle) -> bool
{
  return vmath.distance_squared(point, circle.origin) <= circle.radius * circle.radius
}

point_polygon_overlap :: proc(point: v2f32, polygon: Polygon) -> bool
{
  inside: bool
  n := len(polygon.vertices)

  for i in 0..<n
  {
    j := (i + 1) % n
    vi, vj := polygon.vertices[i], polygon.vertices[j]

    // Check if point is between y-coords of edge and to the left of the edge
    if (vi.y > point.y) != (vj.y > point.y) &&
        point.x < (vj.x - vi.x) * (point.y - vi.y) / (vj.y - vi.y) + vi.x
    {
      inside = !inside
    }
  }

  return inside
}

circle_circle_overlap :: proc(a, b: Circle) -> bool
{
  return vmath.distance_squared(a.origin, b.origin) <= math.pow(a.radius + b.radius, 2)
}

circle_polygon_overlap :: proc(circle: Circle, polygon: Polygon) -> bool
{
  for i in 0..<len(polygon.vertices)
  {
    j := (i + 1) % len(polygon.vertices)
    vi, vj := polygon.vertices[i], polygon.vertices[i]

    edge := vj - vi
    proj := vmath.dot(circle.origin - vi, edge) / vmath.magnitude_squared(edge)

    edge_point: v2f32
    if proj <= 0
    {
      edge_point = vi
    }
    else if proj >= 1
    {
      edge_point = vj
    }
    else
    {
      edge_point = vi + edge * proj
    }
    
    dist_to_circle_sq := vmath.distance_squared(edge_point, circle.origin)
    if dist_to_circle_sq <= circle.radius * circle.radius do return true

    if point_polygon_overlap(circle.origin, polygon) do return true
  }

  return false
}

polygon_polygon_overlap :: proc(a, b: Polygon) -> bool
{
  // - Collider A ---
  for i in 0..<len(a.vertices)
  {
    j := (i + 1) % len(a.vertices)
    proj_axis := vmath.normal(a.vertices[i], a.vertices[j])
    
    min_pa, max_pa := max(f32), min(f32)
    for k in 0..<len(a.vertices)
    {
      p := vmath.dot(a.vertices[k], proj_axis)
      min_pa = min(min_pa, p)
      max_pa = max(max_pa, p)
    }

    min_pb, max_pb := max(f32), min(f32)
    for k in 0..<len(b.vertices)
    {
      p := vmath.dot(b.vertices[k], proj_axis)
      min_pb = min(min_pb, p)
      max_pb = max(max_pb, p)
    }

    if basic.range_overlap(Range(f32){min_pa, max_pa}, Range(f32){min_pb, max_pb}) do return false
  }

  // - Collider B ---
  for i in 0..<len(b.vertices)
  {
    j := (i + 1) % len(b.vertices)
    proj_axis := vmath.normal(b.vertices[i], b.vertices[j])
    
    min_pa, max_pa := max(f32), min(f32)
    for k in 0..<len(a.vertices)
    {
      p := vmath.dot(a.vertices[k], proj_axis)
      min_pa = min(min_pa, p)
      max_pa = max(max_pa, p)
    }

    min_pb, max_pb := max(f32), min(f32)
    for k in 0..<len(b.vertices)
    {
      p := vmath.dot(b.vertices[k], proj_axis)
      min_pb = min(min_pb, p)
      max_pb = max(max_pb, p)
    }

    if basic.range_overlap(Range(f32){min_pa, max_pa}, Range(f32){min_pb, max_pb}) do return false
  }

  return true
}

shape_overlap :: proc(a, b: Shape) -> bool
{
  switch va in a
  {
  case v2f32:
    switch vb in b
    {
      case v2f32:   return point_point_overlap(va, vb)
      case Circle:  return point_circle_overlap(va, vb)
      case Polygon: return point_polygon_overlap(va, vb)
    }
    
  case Circle:
    switch vb in b
    {
    case v2f32:   return point_circle_overlap(vb, va)
    case Circle:  return circle_circle_overlap(va, vb)
    case Polygon: return circle_polygon_overlap(va, vb)
    }

  case Polygon:
    switch vb in b
    {
    case v2f32:   return point_polygon_overlap(vb, va)
    case Circle:  return circle_polygon_overlap(vb, va)
    case Polygon: return polygon_polygon_overlap(va, vb)
    }
  }

  return false
}

polygon_is_rectangular :: proc(poly: Polygon) -> bool
{
  if len(poly.vertices) == 4
  {
    va, vb, vc, vd := poly.vertices[0], poly.vertices[1], poly.vertices[2], poly.vertices[3]
    return va.x == vd.x && vb.x == vc.x && va.y == vb.y && vc.y == vd.y
  }
  else
  {
    return false
  }
}

move_to_point :: proc(src, dst: v2f32, r: f32) -> v2f32
{
  dx := dst.x - src.x
  dy := dst.y - src.y

  dist := math.sqrt(dx*dx + dy*dy)

  if dist == 0 do return src

  if r > dist do return dst

  return {
    src.x + (dx * (r / dist)), 
    src.y + (dy * (r / dist)),
  } 
}
