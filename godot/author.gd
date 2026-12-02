extends SceneTree

func _initialize() -> void:
	call_deferred("build")

func attach(root_node: Node3D, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root_node

func build() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var model := load("res://generated/model.glb") as PackedScene
	if model == null:
		quit(3)
		return
	var world := Node3D.new()
	world.name = "WorkshopDistrict"
	root.add_child(world)
	world.set_script(load("res://capture.gd"))
	var instance := model.instantiate()
	instance.name = "ImportedWorkshop"
	attach(world, world, instance)

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var terrain := BoxMesh.new()
	terrain.size = Vector3(70, 0.5, 70)
	ground.mesh = terrain
	ground.position.y = -0.25
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color(0.29, 0.34, 0.18)
	soil.roughness = 0.92
	ground.material_override = soil
	attach(world, world, ground)
	var body := StaticBody3D.new()
	body.name = "GroundCollider"
	attach(world, ground, body)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = terrain.size
	collision.shape = box
	attach(world, body, collision)

	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_SKY
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.57, 0.66, 0.83)
	sky.environment.ambient_light_energy = 0.60
	sky.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky_mat := ProceduralSkyMaterial.new()
	sky.environment.sky = Sky.new()
	sky.environment.sky.sky_material = sky_mat
	attach(world, world, sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,-29,0)
	sun.light_color = Color(1, 0.86, 0.69)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 38
	attach(world, world, sun)

	# Original foreground rocks and a gravel strip establish a readable scale.
	var gravel := StandardMaterial3D.new()
	gravel.albedo_color = Color(0.34, 0.29, 0.22)
	gravel.roughness = 0.96
	var road := MeshInstance3D.new()
	road.name = "Approach"
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(22, 0.035, 3.0)
	road.mesh = road_mesh
	road.material_override = gravel
	road.position = Vector3(0,0.01,6.0)
	attach(world, world, road)
	for i in 10:
		var stone := MeshInstance3D.new()
		var rock := SphereMesh.new()
		rock.radial_segments = 10
		rock.rings = 5
		stone.mesh = rock
		stone.material_override = gravel
		stone.scale = Vector3(0.42 + float(i % 3) * 0.22, 0.29, 0.34)
		stone.position = Vector3(-8.0 + i * 1.72, 0.08, 4.2 + sin(i * 1.4) * 0.34)
		attach(world, world, stone)
	var camera := Camera3D.new()
	camera.name = "ReviewCamera"
	camera.current = true
	camera.fov = 52
	attach(world, world, camera)
	var at := Vector3(7,4.1,10.4)
	if args[0] == "door":
		at = Vector3(-2.5,1.67,6.2)
	camera.look_at_from_position(at, Vector3(-0.6,1.48,0))
	var result := PackedScene.new()
	if result.pack(world) != OK or ResourceSaver.save(result,"res://generated/workshop.tscn") != OK:
		quit(4)
		return
	print("SCENE_PASS scene=res://generated/workshop.tscn camera=", args[0])
	quit()

