extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := load("res://generated/world.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	root.add_child(scene.instantiate())
	var method := RenderingServer.get_current_rendering_method()
	var driver := RenderingServer.get_current_rendering_driver_name()
	if method != "forward_plus" or driver != "vulkan" or RenderingServer.get_rendering_device() == null:
		push_error("Forward+ Vulkan required")
		quit(2)
		return
	for i in 12:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		quit(3)
		return
	var output := OS.get_cmdline_user_args()
	var path := "user://qa_frame.png"
	for arg in output:
		if arg.begins_with("--capture="):
			path = arg.trim_prefix("--capture=")
	if img.save_png(path) != OK:
		quit(4)
		return
	print("FORWARD_CAPTURE_PASS ",img.get_size()," device=",RenderingServer.get_video_adapter_name())
	quit()
