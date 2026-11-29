#+feature using-stmt
package vmath

import "base:intrinsics"
import "base:builtin"
import "core:math"


// Vector ///////////////////////////////////////////////////////////////////////////


v2f32 :: [2]f32
v3f32 :: [3]f32
v4f32 :: [4]f32

concat :: proc
{
  concat_1f32_2f32,
  concat_1f32_3f32,
  concat_2f32_1f32,
  concat_2f32_2f32,
  concat_3f32_1f32,
  concat_1f32_2f32_1f32,
}

@(require_results)
concat_1f32_2f32 :: #force_inline proc(a: f32, b: v2f32) -> v3f32
{
  return {a, b[0], b[1]}
}

@(require_results)
concat_2f32_1f32 :: #force_inline proc(a: v2f32, b: f32) -> v3f32
{
  return {a[0], a[1], b}
}

@(require_results)
concat_1f32_3f32 :: #force_inline proc(a: f32, b: v3f32) -> v4f32
{
  return {a, b[0], b[1], b[2]}
}

@(require_results)
concat_2f32_2f32 :: #force_inline proc(a: v2f32, b: v2f32) -> v4f32
{
  return {a[0], a[1], b[0], b[1]}
}

@(require_results)
concat_3f32_1f32 :: #force_inline proc(a: v3f32, b: f32) -> v4f32
{
  return {a[0], a[1], a[2], b}
}

@(require_results)
concat_1f32_2f32_1f32 :: #force_inline proc(a: f32, b: v2f32, c: f32) -> v4f32
{
  return {a, b[0], b[1], c}
}

dot :: proc
{
  dot_2f,
  dot_3f,
}

@(require_results)
dot_2f :: #force_inline proc(a, b: [2]$T) -> T where intrinsics.type_is_numeric(T)
{
  return (a.x * b.x) + (a.y * b.y)
}

@(require_results)
dot_3f :: #force_inline proc(a, b: [3]$T) -> T where intrinsics.type_is_numeric(T)
{
  return (a.x * b.x) + (a.y * b.y) + (a.z * b.z)
}

cross :: proc
{
  cross_2f,
  cross_3f,
}

@(require_results)
cross_2f :: #force_inline proc(a, b: v2f32) -> f32
{
  return a.x * b.y + a.y * b.x
}

@(require_results)
cross_3f :: #force_inline proc(a, b: v3f32) -> v3f32
{
  return {
     (a.y * b.z) - (a.z * b.y), 
    -(a.x * b.z) + (a.z * b.x), 
     (a.x * b.y) - (a.y * b.x),
  }
}

normal :: proc
{
  normal_2f32,
  normal_3f32,
}

@(require_results)
normal_2f32 :: #force_inline proc(a, b: v2f32) -> v2f32
{
  return {-(b.y - a.y), b.x - a.x}
}

@(require_results)
normal_3f32 :: #force_inline proc(a, b: v3f32) -> v3f32
{
  return cross(a, b)
}

projection :: proc
{
  projection_2f32,
}

@(require_results)
projection_2f32 :: #force_inline proc(a, b: v2f32) -> v2f32
{
  return (dot(a, b) / magnitude_squared(b)) * b
}

abs :: proc
{
  abs_2f32,
  abs_3f32,
}

@(require_results)
abs_2f32 :: proc(v: v2f32) -> v2f32
{
  return {builtin.abs(v.x), builtin.abs(v.y)}
}

@(require_results)
abs_3f32 :: proc(v: v3f32) -> v3f32
{
  return {builtin.abs(v.x), builtin.abs(v.y), builtin.abs(v.z)}
}

length :: proc
{
  length_2f32,
  length_3f32,
}

@(require_results)
length_2f32 :: #force_inline proc(v: v2f32) -> f32
{
  return math.sqrt(math.pow(v.x, 2) + math.pow(v.y, 2))
}

@(require_results)
length_3f32 :: #force_inline proc(v: v3f32) -> f32
{
  return math.sqrt(math.pow(v.x, 2) + math.pow(v.y, 2) + math.pow(v.z, 2))
}

magnitude_squared :: proc
{
  magnitude_squared_2f32,
  magnitude_squared_3f32,
}

@(require_results)
magnitude_squared_2f32 :: #force_inline proc(v: v2f32) -> f32
{
  return math.pow(v.x, 2) + math.pow(v.y, 2)
}

@(require_results)
magnitude_squared_3f32 :: #force_inline proc(v: v3f32) -> f32
{
  return math.pow(v.x, 2) + math.pow(v.y, 2) + math.pow(v.z, 2)
}

distance :: proc
{
  distance_2f32,
  distance_3f32,
}

@(require_results)
distance_2f32 :: #force_inline proc(a, b: v2f32) -> f32
{
  v := b - a
  return math.sqrt(math.pow(v.x, 2) + math.pow(v.y, 2))
}

@(require_results)
distance_3f32 :: #force_inline proc(a, b: v3f32) -> f32
{
  v := b - a
  return math.sqrt(math.pow(v.x, 2) + math.pow(v.y, 2) + math.pow(v.z, 2))
}

distance_squared :: proc
{
  distance_squared_2f32,
  distance_squared_3f32,
}

@(require_results)
distance_squared_2f32 :: #force_inline proc(a, b: v2f32) -> f32
{
  c := b - a
  return math.pow(c.x, 2) + math.pow(c.y, 2)
}

@(require_results)
distance_squared_3f32 :: #force_inline proc(a, b: v3f32) -> f32
{
  v := b - a
  return math.pow(v.x, 2) + math.pow(v.y, 2) + math.pow(v.z, 2)
}

midpoint :: proc
{
  midpoint_2f32,
  midpoint_3f32,
}

@(require_results)
midpoint_2f32 :: #force_inline proc(a, b: v2f32) -> v2f32
{
  return {(a.x + b.x) / 2.0, (a.y + b.y) / 2.0}
}

@(require_results)
midpoint_3f32 :: #force_inline proc(a, b: v3f32) -> v3f32
{
  return {(a.x + b.x) / 2.0, (a.y + b.y) / 2.0, (a.z + b.z) / 2.0}
}

normalize :: proc
{
  normalize_2f32,
  normalize_3f32,
}

@(require_results)
normalize_2f32 :: #force_inline proc(v: v2f32) -> v2f32
{
  mag := length_2f32(v)
  return 0 if mag == 0 else v / mag
}

@(require_results)
normalize_3f32 :: #force_inline proc(v: v3f32) -> v3f32
{
  mag := length_3f32(v)
  return 0 if mag == 0 else v / mag
}

@(require_results)
lerp :: #force_inline proc(curr, target, rate: $T) -> T
{
  return curr + ((target - curr) * rate)
}

@(require_results)
lerp_angle :: proc(current, target, t: $T) -> T where intrinsics.type_is_float(T)
{
  result: T

  current := math.mod(current, math.TAU)
  target := math.mod(target, math.TAU)

  diff := target - current
  if diff > math.PI
  {
    diff -= math.TAU
  }
  else if diff < -math.PI
  {
    diff += math.TAU
  }
  
  result = current + diff * t

  // Ensure result stays in [0, 2π)
  result = math.mod(result + math.TAU, math.TAU)
  
  return result;
}

@(require_results)
clamp :: proc(v: [$N]$T, min: [N]T, max: [N]T) -> (result: [N]T)
{
  #unroll(N) for i in 0..<N
  {
    result[i] = builtin.clamp(v[i], min[i], max[i])
  }

  return
}

@(require_results)
round :: proc(v: [$N]$T) -> (result: [N]T)
{
  #unroll(N) for i in 0..<N
  {
    result[i] = math.round(v[i])
  }

  return
}


// Matrix ///////////////////////////////////////////////////////////////////////////


m2x2f32 :: matrix[2,2]f32
m3x3f32 :: matrix[3,3]f32

IDENTITY_2X2F :: m2x2f32{
  1, 0,
  0, 1,
}

IDENTITY_3X3F :: m3x3f32{
  1, 0, 0,
  0, 1, 0,
  0, 0, 1,
}

translation :: proc
{
  translation_3x3f,
}

@(require_results)
translation_3x3f :: proc(v: v2f32) -> m3x3f32
{
  return {
    1, 0, v.x,
    0, 1, v.y,
    0, 0, 1,
  }
}

scale :: proc
{
  scale_3x3f,
}

@(require_results)
scale_2x2f :: proc(v: v2f32) -> m3x3f32
{
  result: m3x3f32
  result[0,0] = v.x
  result[1,1] = v.y
  return result
}

@(require_results)
scale_3x3f :: proc(v: v2f32) -> m3x3f32
{
  result: m3x3f32
  result[0,0] = v.x
  result[1,1] = v.y
  result[2,2] = 1
  return result
}

@(require_results)
shear_2x2f :: proc(v: v2f32) -> m2x2f32
{
  result: m2x2f32 = IDENTITY_2X2F
  result[0,1] = v.x
  result[1,0] = v.y
  return result
}

@(require_results)
shear_3x3f :: proc(v: v2f32) -> m3x3f32
{
  result: m3x3f32 = IDENTITY_3X3F
  result[0,1] = v.x
  result[1,0] = v.y
  return result
}

@(require_results)
rotation_2x2f :: proc(rads: f32) -> m2x2f32
{
  result: m2x2f32
  result[0,0] = math.cos(rads)
  result[0,1] = -math.sin(rads)
  result[1,0] = math.sin(rads)
  result[1,1] = math.cos(rads)
  return result
}

rotation :: proc
{
  rotation_3x3f,
}

@(require_results)
rotation_3x3f :: proc(rads: f32) -> m3x3f32
{
  result: m3x3f32
  result[0,0] = math.cos(rads)
  result[0,1] = -math.sin(rads)
  result[1,0] = math.sin(rads)
  result[1,1] = math.cos(rads)
  result[2,2] = 1.0
  return result
}

@(require_results)
transform_3x3f :: proc(pos: v2f32, rot: f32, scl: v2f32) -> m3x3f32
{
  result := translation_3x3f(pos)
  result *= rotation_3x3f(rot)
  result *= scale_3x3f(scl)
  return result
}

@(require_results)
orthographic :: proc(left, right, top, bot: f32) -> m3x3f32
{
  result: m3x3f32
  result[0,0] = 2.0 / (right - left)
  result[1,1] = 2.0 / (top - bot)
  result[0,2] = -(right + left) / (right - left)
  result[1,2] = -(top + bot) / (top - bot)
  result[2,2] = 1.0
  return result
}
