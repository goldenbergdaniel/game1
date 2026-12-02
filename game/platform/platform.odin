package platform

import "core:fmt"
import "core:log"
import "core:math"
import "core:strings"
import "core:os"
import "ext:sdl"
import imgui "ext:dear_imgui"
import imgui_sdl "ext:dear_imgui/imgui_impl_sdl3"
import imgui_vk "ext:dear_imgui/imgui_impl_vulkan"
import "../basic/mem"

when ODIN_OS == .Linux || ODIN_OS == .Windows
{
	RENDER_BACKEND :: "vulkan"
}
else when ODIN_OS == .Darwin
{
	RENDER_BACKEND :: "metal"
}

Window :: struct
{
  handle:       		^sdl.Window,
  desc:							Window_Desc,
  imio_handle:  		^imgui.IO,
  should_close: 		bool,
	update_swapchain: bool,
}

Window_Props :: enum
{
	Always_On_Top,
  Borderless,
  Fullscreen,
  Resizeable,
  Maximized,
  Vsync,
}

Window_Desc :: struct #all_or_none
{
  title:  	string,
  width:  	int,
  height: 	int,
  props:  	bit_set[Window_Props],
}

Event :: struct
{
  kind:           Event_Kind,
  key_kind:       Key_Kind,
  mouse_btn_kind: Mouse_Btn_Kind,
  mouse_pos:      [2]f32,
}

Event_Kind :: enum
{
  Nil,
  Quit,
  Key_Down,
	Window_Resized,
  Key_Up,
  Mouse_Btn_Down,
  Mouse_Btn_Up,
}

create_window :: proc(desc: Window_Desc, arena: ^mem.Arena) -> Window
{
	result: Window
	result.desc = desc

	scratch := mem.temp_begin(mem.get_scratch())
	defer mem.temp_end(scratch)

	when ODIN_OS == .Linux
	{
		deco: cstring = .Borderless in desc.props ? "0" : "1"
		sdl.SetHint("SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR", deco)
		sdl.SetHint("SDL_VIDEO_DOUBLE_BUFFER", "1")
	}

	if !sdl.Init({.VIDEO, .EVENTS})
	{
		log.fatal("[platform]: Failed to init SDL3!")
		os.exit(1)
	}

	// log.infof("[platform]: %i\n", sdl.GetVersion())

	window_flags: sdl.WindowFlags

	when ODIN_OS == .Darwin
	{
		window_flags += {.METAL}
	}
	else
	{
		window_flags += {.VULKAN}
	}

	for prop in desc.props
	{
		#partial switch prop
		{
		case .Always_On_Top: window_flags += {.ALWAYS_ON_TOP}
		case .Borderless:    window_flags += {.BORDERLESS}
		case .Fullscreen:		 window_flags += {.FULLSCREEN}
		case .Maximized:		 window_flags += {.MAXIMIZED}
		case .Resizeable:		 window_flags += {.RESIZABLE}
		}
	}

  title_cstr := strings.clone_to_cstring(desc.title, mem.allocator(scratch.arena))
	sdl_window := sdl.CreateWindow(title_cstr, i32(desc.width), i32(desc.height), window_flags)

	result.handle = sdl_window

	return result
}

destroy_window :: proc(window: ^Window)
{
	when RENDER_BACKEND == "vulkan"
	{
		// imgui_gl.Shutdown()
		// imgui_sdl.Shutdown()
		// imgui.DestroyContext()
	}

	sdl.DestroyWindow(window.handle)
	sdl.Quit()
}

window_toggle_fullscreen :: proc(window: ^Window)
{
	fs := transmute(b64) (sdl.GetWindowFlags(window.handle) & sdl.WINDOW_FULLSCREEN)
	sdl.SetWindowFullscreen(window.handle, bool(!fs))
}

@(require_results)
window_get_size :: proc(window: ^Window) -> [2]f32
{
	result: [2]i32

	sdl.GetWindowSize(auto_cast window.handle, &result.x, &result.y)

	return {
		cast(f32) result.x,
		cast(f32) result.y,
	}
}

@(require_results)
window_get_size_in_pixels :: proc(window: ^Window) -> [2]f32
{
	result: [2]i32

	sdl.GetWindowSizeInPixels(auto_cast window.handle, &result.x, &result.y)

	return {
		cast(f32) result.x,
		cast(f32) result.y,
	}
}

window_pump_events :: proc(window: ^Window)
{
  poll_event :: proc(window: ^Window, event: ^Event) -> bool
  {
  	result: bool
  	sdl_event: sdl.Event

  	result = sdl.PollEvent(&sdl_event)
  	event^ = sdl_translate_event(&sdl_event)

		when RENDER_BACKEND == "vulkan"
		{
	  	// imgui_sdl.ProcessEvent(&sdl_event)
	  	// if window.imio_handle.WantCaptureMouse && event.mouse_btn_kind != .Nil
	  	// {
	  	// 	event.kind = .Nil
	  	// }
		}

  	return result
  }

  event: Event
  for poll_event(window, &event)
  {
    switch event.kind
    {
    case .Nil:
		case .Window_Resized:
			window.update_swapchain = true
    case .Quit:
      window.should_close = true
    case .Key_Down:
      input.keys[event.key_kind] = true
    case .Key_Up:
      input.keys[event.key_kind] = false
    case .Mouse_Btn_Down:
      input.mouse_btns[event.mouse_btn_kind] = true
    case .Mouse_Btn_Up:
      input.mouse_btns[event.mouse_btn_kind] = false
    }
  }
}

window_init_imgui :: proc(window: ^Window)
{
	when RENDER_BACKEND == "vulkan"
	{
		// imgui.CreateContext()
		// imgui.StyleColorsDark()
		// imgui_sdl.InitForOpenGL(window.handle, window.render_ctx.gl.ctx)
		// imgui_gl.Init()
		// window.imio_handle = imgui.GetIO()
	}
}

window_set_relative_cursor :: proc(window: ^Window, enabled: bool) -> bool
{
	return sdl.SetWindowRelativeMouseMode(window.handle, enabled)
}

@(require_results)
get_cursor_position :: proc() -> [2]f32
{
	result: [2]f32
	_ = sdl.GetMouseState(&result.x, &result.y)
	return {math.round(result.x), math.round(result.y)}
}

@(require_results)
get_mouse_scroll :: proc() -> [2]f32
{
	return input.mouse_scroll
}

reset_mouse_scroll :: proc()
{
	input.mouse_scroll = 0
}

@(require_results)
get_display_scale :: proc(window: ^Window) -> f32
{
	display_id := sdl.GetDisplayForWindow(window.handle)
	return sdl.GetDisplayContentScale(display_id)
}

@(require_results)
get_display_dpi :: proc(window: ^Window) -> int
{
	return cast(int) get_display_scale(window) * 96
}

@(require_results)
get_display_bounds :: proc(window: ^Window) -> [4]f32
{
	display_id := sdl.GetDisplayForWindow(window.handle)
	rect: sdl.Rect
	sdl.GetDisplayBounds(display_id, &rect)
	return {f32(rect.x), f32(rect.y), f32(rect.w), f32(rect.h)}
}

vk_create_surface 	:: sdl.Vulkan_CreateSurface
vk_destroy_surface 	:: sdl.Vulkan_DestroySurface
vk_get_proc_address :: sdl.Vulkan_GetVkGetInstanceProcAddr

imgui_begin :: proc()
{
  // imgui_gl.NewFrame()
  imgui_sdl.NewFrame()
  imgui.NewFrame()
}

imgui_end :: proc()
{
  imgui.Render()
  // imgui_gl.RenderDrawData(imgui.GetDrawData())
}
