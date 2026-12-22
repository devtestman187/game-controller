## What the running picture engine is. graphics.gd asks here what to offer; tests put a fake in its place. The running
## engine counts, not project.godot: the phone app picks its own renderer and driver.
extends RefCounted


func driver() -> String:
	return RenderingServer.get_current_rendering_driver_name()


func method() -> String:
	return RenderingServer.get_current_rendering_method()


func has_metalfx_spatial() -> bool:
	# The Compatibility renderer has no rendering device.
	var device := RenderingServer.get_rendering_device()
	return device != null and device.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL)
