package game

import "core:math"
import "basic/rand"

MAX_PARTICLES :: 4 << 10

Particle :: struct
{
  gen:        u16,
  props:      bit_set[Particle_Prop],
  name:       Particle_Name,
  drop_timer: Timer,
  kill_timer: Timer,
  tint:       v4f32,
  color:      v4f32,
  pos:        v2f32,
  scl:        v2f32,
  vel:        v2f32,
  dir:        f32,
  rot:        f32,
}

Particle_Prop :: enum
{
  Active,
  Render,
  Interpolate,
  Drop,
}

Particle_Emmision_Kind :: enum
{
  Static,
  Burst,
}

spawn_particles :: proc(kind: Particle_Name, pos: v2f32)
{
  push_particle :: proc(gm: ^Game) -> ^Particle
  {
    result := &gm.particles[gm.particles_pos % MAX_PARTICLES]
    gm.particles_pos += 1

    old_gen := result.gen
    result^ = {}
    result.gen = old_gen + 1
    result.props = {.Active, .Render, .Interpolate}
    result.tint = {1, 1, 1, 1}
    result.color = {0, 0, 0, 1}

    return result
  }

  gm := get_active_game()
  desc := &res.particles[kind]

  for i in 0..<rand.range_i32(desc.count)
  {
    par := push_particle(gm)
    par.name = kind
    par.props += desc.props
    par.pos = pos
    par.scl = desc.scl + rand.range_f32({-desc.scl_var, desc.scl_var})
    par.rot = desc.rot
    par.vel = desc.vel
    par.color = rand.choice_slice(desc.colors[:])
    par.tint = par.color.a
    par.color.a = 0

    if desc.drop_time.max > 0
    {
      timer_start(&par.drop_timer, rand.range_f32(desc.drop_time))
    }

    if desc.kill_time.max > 0
    {
      timer_start(&par.kill_timer, rand.range_f32(desc.kill_time))
    }

    switch desc.emmision_kind
    {
    case .Static:

    case .Burst:
      par.dir = rand.range_f32({0, 2*math.PI})
      par.vel.x *= math.cos(par.dir)
      par.vel.y *= math.sin(par.dir)
    }
  }
}

clear_particles :: proc()
{
  gm := get_active_game()

  for &par in gm.particles
  {
    par.props -= {.Active, .Render}
  }
}

update_particles :: proc(dt: f32)
{
  gm := get_active_game()

  for &par in gm.particles do if .Active in par.props
  {
    desc := &res.particles[par.name]

    if .Drop in par.props && timer_timeout(par.drop_timer)
    {
      if desc.kill_time.max == 0
      {
        par.props -= {.Active}
      }
    }
    else
    {
      par.vel += desc.vel_dt * dt
      par.pos += par.vel * dt

      par.rot += desc.rot_dt * dt

      par.scl += desc.scl_dt * dt
      par.scl.x = max(par.scl.x, 0)
      par.scl.y = max(par.scl.y, 0)
    }

    if timer_timeout(par.kill_timer)
    {
      par.tint.a -= 1.0 * dt
      par.tint.a = max(par.tint.a, 0)
      if par.tint.a == 0
      {
        par.props -= {.Active, .Render}
      }
    }
  }
}
