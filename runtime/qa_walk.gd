extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func vec(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func fail(message: String) -> void:
	push_error(message)
	quit(1)

func run() -> void:
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://generated/runtime_config.json"))
	var packed := load("res://generated/world.tscn") as PackedScene
	if packed == null or not config is Dictionary:
		fail("Missing scene or config")
		return
	var world := packed.instantiate() as Node3D
	root.add_child(world)
	var walker := world.get_node("Walker") as CharacterBody3D
	for i in 45:
		await physics_frame
	if not walker.is_on_floor():
		fail("Walker failed to settle")
		return
	var state := world.get_world_3d().direct_space_state
	for point in config["probes"]:
		var p := vec(point)
		var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.0,p-Vector3.UP*2.0,1)
		var hit := state.intersect_ray(query)
		if hit.is_empty() or absf(float(hit["position"].y)-p.y)>0.55:
			fail("Ground probe failed at " + str(p))
			return
	var start := walker.global_position
	walker.set("qa_direction",vec(config["walk_direction"]).normalized())
	for i in int(config["walk_frames"]):
		await physics_frame
	walker.set("qa_direction",Vector3.ZERO)
	await physics_frame
	var moved := Vector2(walker.global_position.x-start.x,walker.global_position.z-start.z).length()
	if moved < float(config["min_travel"]) or moved > float(config["max_travel"]) or not walker.is_on_floor():
		fail("Walk test failed: " + str(moved) + " floor=" + str(walker.is_on_floor()))
		return
	print("WALK_QA_PASS probes=",config["probes"].size()," distance=",moved," floor=",walker.is_on_floor())
	quit()
