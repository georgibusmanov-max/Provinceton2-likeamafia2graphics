extends SceneTree
## Offline scene author: imported geometry is preserved as an editable scene instance.
func _initialize() -> void:
	call_deferred("build")

func attach(world: Node3D, parent: Node, child: Node) -> void:
	parent.add_child(child)
	if world.is_ancestor_of(child):
		child.owner = world

func vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

func collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		collect_meshes(child, result)

func build() -> void:
	var config: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://generated/runtime_config.json"))
	if not config is Dictionary:
		push_error("Missing runtime_config.json")
		quit(2)
		return
	var asset := load("res://generated/world.glb") as PackedScene
	if asset == null:
		push_error("Missing imported GLB")
		quit(3)
		return
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var visual := asset.instantiate()
	visual.name = "ImportedGeometry"
	attach(world, world, visual)
	var collisions := Node3D.new()
	collisions.name = "StaticCollision"
	attach(world, world, collisions)
	var meshes: Array[MeshInstance3D] = []
	collect_meshes(visual, meshes)
	var counts := {"terrain":0, "road":0, "box":0, "bridge":0, "excluded":0}
	for mesh_instance in meshes:
		if mesh_instance.mesh == null:
			continue
		var n := String(mesh_instance.name)
		if n.begins_with("River_") or n.begins_with("Reservoir_") or n.begins_with("Marker_"):
			counts["excluded"] += 1
			continue
		var is_surface := n.begins_with("Terrain_") or n.begins_with("Road_") or n.begins_with("Bridge_")
		var body := StaticBody3D.new()
		body.name = "Collider_" + n
		body.collision_layer = 1
		body.collision_mask = 0
		attach(world, collisions, body)
		body.global_transform = mesh_instance.global_transform
		var shape := CollisionShape3D.new()
		if is_surface:
			var tri := mesh_instance.mesh.create_trimesh_shape()
			if tri == null:
				push_error("Trimesh shape failed: " + n)
				quit(4)
				return
			tri.backface_collision = true
			shape.shape = tri
			var category := "terrain" if n.begins_with("Terrain_") else ("road" if n.begins_with("Road_") else "bridge")
			counts[category] += 1
		else:
			var bounds := mesh_instance.mesh.get_aabb()
			var box := BoxShape3D.new()
			box.size = bounds.size
			shape.shape = box
			shape.position = bounds.get_center()
			counts["box"] += 1
		attach(world, body, shape)
	if counts["terrain"] < 1 or counts["road"] < 1 or meshes.size() != int(config["expected_meshes"]):
		push_error("Unexpected mesh count or missing named terrain/roads: " + str(counts))
		quit(5)
		return
	var env_node := WorldEnvironment.new()
	env_node.name = "Atmosphere"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65,0.72,0.82)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	attach(world, world, env_node)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42,-35,0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	attach(world, world, sun)
	var walker := CharacterBody3D.new()
	walker.name = "Walker"
	walker.set_script(load("res://walker.gd"))
	walker.set("initial_yaw", float(config.get("yaw", 0.0)))
	walker.collision_layer = 2
	walker.collision_mask = 1
	walker.position = vec(config["spawn"])
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	var capsule_node := CollisionShape3D.new()
	capsule_node.shape = capsule
	capsule_node.position.y = 0.9
	attach(world, walker, capsule_node)
	var avatar := MeshInstance3D.new()
	avatar.name = "TemporaryAvatar"
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.8
	avatar.mesh = mesh
	avatar.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24,0.28,0.34)
	avatar.material_override = mat
	attach(world, walker, avatar)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(0.45,1.55,0)
	attach(world, walker, pivot)
	var arm := SpringArm3D.new()
	arm.name = "Arm"
	arm.spring_length = 3.2
	arm.collision_mask = 1
	var probe := SphereShape3D.new()
	probe.radius = 0.18
	arm.shape = probe
	attach(world, pivot, arm)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 62
	camera.near = 0.1
	camera.far = 2400
	camera.current = true
	attach(world, arm, camera)
	# Keep _ready from running before all children exist, and assign scene ownership after parenting.
	world.add_child(walker)
	walker.owner = world
	for child in walker.find_children("*", "", true, false):
		child.owner = world
	var packed := PackedScene.new()
	if packed.pack(world) != OK or ResourceSaver.save(packed,"res://generated/world.tscn") != OK:
		push_error("Could not save world")
		quit(6)
		return
	print("WORLD_AUTHOR_PASS meshes=",meshes.size()," collision=",JSON.stringify(counts))
	quit()
