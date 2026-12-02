extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func check(condition: bool, description: String) -> void:
	if condition:
		print("CHECK_PASS ", description)
	else:
		push_error(description)
		quit(5)

func verify() -> void:
	var model := load("res://generated/workshop.tscn") as PackedScene
	if model == null:
		quit(4)
		return
	var scene := model.instantiate()
	root.add_child(scene)
	var workshop := scene.get_node_or_null("ImportedWorkshop")
	if workshop == null:
		quit(5)
		return
	var meshes := workshop.find_children("*", "MeshInstance3D", true, false)
	var floor := meshes.size() >= 10
	var pbr := false
	for m in meshes:
		var mesh_node := m as MeshInstance3D
		var surface := mesh_node.get_active_material(0)
		if surface is StandardMaterial3D and surface.resource_name == "WorkshopFacade":
			pbr = true
	check(floor, "GLB meshes imported")
	check(pbr, "GLB PBR material imported")
	await physics_frame
	await physics_frame
	var ray := PhysicsRayQueryParameters3D.create(Vector3(9,4,2),Vector3(9,-2,2))
	var hit := root.world_3d.direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(), "ground has ray collision")
	if floor and pbr and not hit.is_empty():
		print("SMOKE_PASS meshes=",meshes.size())
		quit()

