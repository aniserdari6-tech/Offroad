extends Node

@export var body_material: Material
@export var trim_material: Material
@export var glass_material: Material
@export var accent_material: Material


func _ready() -> void:
	var truck := get_parent() as VehicleBody3D
	if truck == null:
		return

	_ensure_materials()
	_hide_legacy_box_meshes(truck)
	_build_crawler_meshes(truck)


func _ensure_materials() -> void:
	if body_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.32, 0.08, 1.0)
		m.metallic = 0.12
		m.roughness = 0.34
		body_material = m
	if trim_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.13, 0.15, 1.0)
		m.roughness = 0.78
		trim_material = m
	if glass_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.22, 0.28, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.12
		glass_material = m
	if accent_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.14, 0.1, 1.0)
		m.metallic = 0.35
		m.roughness = 0.4
		accent_material = m


func _hide_legacy_box_meshes(truck: Node) -> void:
	for rel_path in [
		"TubMesh",
		"CabLowerMesh",
		"CabGlassMesh",
		"RoofRackMesh",
		"BedWallMesh",
		"GrilleMesh",
		"RearBumper",
		"Parts/Hood/Mesh",
		"Parts/BumperFront/Mesh"
	]:
		var m := truck.get_node_or_null(rel_path) as MeshInstance3D
		if m:
			m.visible = false


func _add_box(parent: Node, node_name: String, size_xyz: Vector3, pos_xyz: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size_xyz
	mi.mesh = box
	mi.position = pos_xyz
	mi.rotation_degrees = rot_deg
	if mat:
		mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_crawler_meshes(truck: VehicleBody3D) -> void:
	var root := Node3D.new()
	root.name = "CrawlerBodyVisuals"
	truck.add_child(root)

	# Lower main body tub + angled front nose slope
	_add_box(root, "MainTub", Vector3(1.96, 0.44, 3.2), Vector3(0.0, 0.56, 0.45), Vector3.ZERO, body_material)
	_add_box(root, "FrontHoodSlope", Vector3(1.82, 0.24, 1.45), Vector3(0.0, 0.72, -1.52), Vector3(-6.0, 0.0, 0.0), body_material)
	_add_box(root, "FrontGrillePanel", Vector3(1.62, 0.42, 0.16), Vector3(0.0, 0.64, -2.24), Vector3(4.0, 0.0, 0.0), trim_material)

	# Raked windshield & side cab glass + roof cap
	_add_box(root, "WindshieldGlass", Vector3(1.74, 0.54, 0.12), Vector3(0.0, 1.16, -0.45), Vector3(-28.0, 0.0, 0.0), glass_material)
	_add_box(root, "RearWindowGlass", Vector3(1.74, 0.48, 0.12), Vector3(0.0, 1.16, 0.65), Vector3(14.0, 0.0, 0.0), glass_material)
	_add_box(root, "CabinRoof", Vector3(1.82, 0.12, 1.24), Vector3(0.0, 1.44, 0.10), Vector3.ZERO, trim_material)

	# Rear cargo deck / tailgate trim
	_add_box(root, "RearDeckCap", Vector3(1.88, 0.14, 1.35), Vector3(0.0, 0.84, 1.55), Vector3.ZERO, trim_material)
	_add_box(root, "RearBumperBar", Vector3(2.26, 0.28, 0.34), Vector3(0.0, 0.46, 2.34), Vector3.ZERO, trim_material)

	# Angled front bullbar / stinger + red tow hooks
	_add_box(root, "BullBarLower", Vector3(1.32, 0.14, 0.35), Vector3(0.0, 0.56, -2.42), Vector3(0.0, 0.0, 0.0), trim_material)
	_add_box(root, "BullBarUpper", Vector3(1.08, 0.12, 0.14), Vector3(0.0, 0.82, -2.26), Vector3(24.0, 0.0, 0.0), trim_material)
	_add_box(root, "TowHookL", Vector3(0.14, 0.12, 0.24), Vector3(-0.74, 0.44, -2.44), Vector3.ZERO, accent_material)
	_add_box(root, "TowHookR", Vector3(0.14, 0.12, 0.24), Vector3(0.74, 0.44, -2.44), Vector3.ZERO, accent_material)
