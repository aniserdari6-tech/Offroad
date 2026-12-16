extends Node3D

@export var world_half_size := 240.0
@export var add_procedural_texture := true

var _mud_script := preload("res://scripts/mud_zone.gd")


func _ready() -> void:
	_build_expanded_world()


func _build_expanded_world() -> void:
	var root := get_parent()
	if root == null:
		root = self

	var ground := root.get_node_or_null("Ground")
	if ground:
		var col := ground.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col and col.shape is BoxShape3D:
			(col.shape as BoxShape3D).size = Vector3(world_half_size * 2.0, 2.0, world_half_size * 2.0)
		var mesh_inst := ground.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if mesh_inst:
			var box_mesh := BoxMesh.new()
			box_mesh.size = Vector3(world_half_size * 2.0, 2.0, world_half_size * 2.0)
			mesh_inst.mesh = box_mesh
			mesh_inst.surface_material_override/0 = _make_terrain_mat(Color(0.20, 0.31, 0.17, 1.0), 0.88, 0.10)

	# 1. NORTH OFF-ROAD RIDGE & ROCK CRAWL (z = -112 to -155)
	_create_box_prop(root, "RidgeClimb1", Vector3(0.0, 1.2, -112.0), Vector3(18.0, 0.7, 14.0), Vector3(11.0, 0.0, 0.0), _make_terrain_mat(Color(0.34, 0.27, 0.19, 1.0), 0.9, 0.14))
	_create_box_prop(root, "RidgePlateau1", Vector3(0.0, 2.55, -124.0), Vector3(18.0, 0.8, 12.0), Vector3.ZERO, _make_terrain_mat(Color(0.28, 0.23, 0.17, 1.0), 0.92, 0.16))
	_create_box_prop(root, "RidgeDescent1", Vector3(0.0, 1.2, -136.0), Vector3(18.0, 0.7, 14.0), Vector3(-11.0, 0.0, 0.0), _make_terrain_mat(Color(0.34, 0.27, 0.19, 1.0), 0.9, 0.14))

	for i in range(6):
		var rx := -6.5 + float(i) * 2.6
		var rz := -150.0 - float(i % 2) * 5.0
		var r_size := Vector3(2.2 + float(i % 3) * 0.5, 1.1 + float(i % 2) * 0.45, 2.2)
		_create_box_prop(root, "CrawlerBoulder_%d" % i, Vector3(rx, r_size.y * 0.5, rz), r_size, Vector3(4.0 * (i % 2), 15.0 * i, 3.0), _make_terrain_mat(Color(0.40, 0.41, 0.44, 1.0), 0.78, 0.22))

	# 2. EAST MUD BOG & LOG BRIDGES (x = +45 to +52, z = -32 to -77)
	_create_mud_zone(root, "EastMudBog1", Vector3(45.0, 0.08, -32.0), Vector3(16.0, 1.4, 22.0), 1150.0)
	_create_mud_zone(root, "EastMudBog2", Vector3(52.0, 0.08, -62.0), Vector3(20.0, 1.4, 24.0), 1400.0)
	_create_box_prop(root, "SwampLogBridge1", Vector3(48.0, 0.35, -46.5), Vector3(4.2, 0.35, 7.5), Vector3(2.0, 0.0, -2.0), _make_terrain_mat(Color(0.36, 0.22, 0.12, 1.0), 0.85, 0.12))
	_create_box_prop(root, "SwampLogBridge2", Vector3(50.0, 0.4, -77.0), Vector3(4.4, 0.35, 8.0), Vector3(-2.5, 0.0, 2.0), _make_terrain_mat(Color(0.36, 0.22, 0.12, 1.0), 0.85, 0.12))

	# 3. WEST DUNE / MOGUL ROLLERS (x = -48 to -53.5, z = -16 to -82)
	for m in range(7):
		var mz := -16.0 - float(m) * 11.0
		var mx := -48.0 - float(m % 2) * 5.5
		var pitch := 8.0 if (m % 2 == 0) else -8.0
		_create_box_prop(root, "DuneRoller_%d" % m, Vector3(mx, 0.55, mz), Vector3(14.0, 0.65, 8.5), Vector3(pitch, float(m) * 6.0, 2.5 if m % 2 == 0 else -2.5), _make_terrain_mat(Color(0.58, 0.48, 0.28, 1.0), 0.92, 0.08))

	# 4. SOUTH STUNT ARENA & AIR RAMP (z = +42 to +86)
	_create_box_prop(root, "SouthLaunchRamp", Vector3(0.0, 1.45, 42.0), Vector3(7.5, 0.65, 11.0), Vector3(-16.0, 0.0, 0.0), _make_terrain_mat(Color(0.62, 0.38, 0.16, 1.0), 0.7, 0.15))
	_create_box_prop(root, "SouthLandingMound", Vector3(0.0, 1.1, 68.0), Vector3(12.0, 0.75, 14.0), Vector3(9.0, 0.0, 0.0), _make_terrain_mat(Color(0.32, 0.36, 0.22, 1.0), 0.88, 0.12))
	for s in range(4):
		var sx := -6.0 + float(s) * 4.0
		_create_box_prop(root, "ArenaPillar_%d" % s, Vector3(sx, 1.2, 86.0), Vector3(1.8, 2.4, 1.8), Vector3.ZERO, _make_terrain_mat(Color(0.75, 0.55, 0.15, 1.0), 0.5, 0.25))

	# 5. OUTER BOUNDARY BERMS
	var wall_h := 8.0
	var wall_t := 4.0
	var span := world_half_size * 2.0
	var berm_mat := _make_terrain_mat(Color(0.26, 0.29, 0.22, 1.0), 0.95, 0.08)
	_create_box_prop(root, "BorderNorth", Vector3(0.0, wall_h * 0.5, -world_half_size), Vector3(span, wall_h, wall_t), Vector3.ZERO, berm_mat)
	_create_box_prop(root, "BorderSouth", Vector3(0.0, wall_h * 0.5, world_half_size), Vector3(span, wall_h, wall_t), Vector3.ZERO, berm_mat)
	_create_box_prop(root, "BorderEast", Vector3(world_half_size, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, span), Vector3.ZERO, berm_mat)
	_create_box_prop(root, "BorderWest", Vector3(-world_half_size, wall_h * 0.5, 0.0), Vector3(wall_t, wall_h, span), Vector3.ZERO, berm_mat)


func _make_terrain_mat(base_color: Color, roughness: float, bump_strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.roughness = roughness
	if add_procedural_texture:
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var border := (x % 32 < 2) or (y % 32 < 2)
				var speckle := ((x * 73856093) ^ (y * 19349663)) & 15
				var shade := 0.86 if border else (0.96 + float(speckle) * 0.005)
				img.set_pixel(x, y, Color(clampf(base_color.r * shade, 0.0, 1.0), clampf(base_color.g * shade, 0.0, 1.0), clampf(base_color.b * shade, 0.0, 1.0), base_color.a))
		var tex := ImageTexture.create_from_image(img)
		mat.albedo_texture = tex
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.15, 0.15, 0.15)
		if bump_strength > 0.0:
			mat.normal_enabled = true
			mat.normal_scale = bump_strength
			mat.normal_texture = tex
	return mat


func _create_box_prop(parent_node: Node, node_name: String, pos: Vector3, box_size: Vector3, rot_deg: Vector3, mat: Material) -> void:
	if parent_node.has_node(node_name):
		return
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation_degrees = rot_deg

	var shape := BoxShape3D.new()
	shape.size = box_size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	mesh_inst.mesh = box_mesh
	if mat:
		mesh_inst.surface_material_override/0 = mat
	body.add_child(mesh_inst)

	parent_node.add_child(body)


func _create_mud_zone(parent_node: Node, node_name: String, pos: Vector3, zone_size: Vector3, drag_strength: float) -> void:
	if parent_node.has_node(node_name):
		return
	var area := Area3D.new()
	area.name = node_name
	area.position = pos
	area.set_script(_mud_script)
	area.set("drag_force_strength", drag_strength)

	var shape := BoxShape3D.new()
	shape.size = zone_size
	var col := CollisionShape3D.new()
	col.shape = shape
	area.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(zone_size.x, 0.14, zone_size.z)
	mesh_inst.mesh = box_mesh
	var mud_mat := StandardMaterial3D.new()
	mud_mat.albedo_color = Color(0.18, 0.11, 0.05, 0.88)
	mud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mud_mat.roughness = 0.25
	mesh_inst.surface_material_override/0 = mud_mat
	area.add_child(mesh_inst)

	parent_node.add_child(area)
