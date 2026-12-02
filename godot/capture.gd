extends Node3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].begins_with("--capture="):
		return
	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	if method != "forward_plus" or driver != "vulkan" or RenderingServer.get_rendering_device() == null:
		push_error("Forward+ Vulkan device required")
		get_tree().quit(2)
		return
	for frame in 8:
		await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(args[0].trim_prefix("--capture=")) != OK:
		push_error("PNG capture failed")
		get_tree().quit(3)
		return
	print("CAPTURE_PASS method=",method," driver=",driver," device=",RenderingServer.get_video_adapter_name())
	get_tree().quit()

