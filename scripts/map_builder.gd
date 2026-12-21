extends Node3D

@export var map_half_size := 250.0
@export var seed_value := 4242

var _rng := RandomNumberGenerator.new()

const CHECKPOINTS := [
	{"name": "HILL RIDGE", "pos": Vector3(0.0, 0.0, -10.0), "color": Color(0.95, 0.72, 0.20, 1.0)},
	{"name": "MUD BOG", "pos": Vector3(-28.0, 0.0, -46.0), "color": Color(0.32, 0.62, 0.30, 1.0)},
	{"name": "ROCK CANYON", "pos": Vector3(34.0, 0.0, -55.0), "color": Color(0.88, 0.34, 0.24, 1.0)},
	{"name": "SAND DUNES", "pos": Vector3(0.0, 0.0, -135.0), "color": Color(0.92, 0.80, 0.45, 1.0)},
	{"name": "SPEED FLAT", "pos": Vector3(0.0, 0.0, -185.0), "color": Color(0.25, 0.75, 0.95, 1.0)},
	{"name": "TIMBER TRAIL", "pos": Vector3(-115.0, 0.0, -110.0), "color": Color(0.68, 0.45, 0.24, 1.0)},
	{"name": "QUARRY MESA", "pos": Vector3(115.0, 0.0, -115.0), "color": Color(0.85, 0.52, 0.28, 1.0)},
	{"name": "MUD BASIN", "pos": Vector3(-110.0, 0.0, 85.0), "color": Color(0.45, 0.33, 0.22, 1.0)}
]


func _ready() -> void:
	_rng.seed = seed_value
	_build_ground_and_skirt()
	_build_starter_boulders()
	_spawn_checkpoints()
	_expand_world_sectors()


func _make_shared_mat(color: Color, roughness := 0.92, metallic := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	return mat


func _build_ground_and_skirt() -> void:
	var ground_mat := _make_shared_mat(Color(0.44, 0.34, 0.23, 1.0), 0.95)
	var skirt_mat := _make_shared_mat(Color(0.28, 0.20, 0.14, 1.0), 0.98)

	var ground_body := StaticBody3D.new()
	ground_body.name = "DirtTownGround"
	var shape := BoxShape3D.new()
	shape.size = Vector3(map_half_size * 2.0, 1.0, map_half_size * 2.0)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, -1.45, 0.0)
	ground_body.add_child(col)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(map_half_size * 2.0, 0.4, map_half_size * 2.0)
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.material_override = ground_mat
	vis.position = Vector3(0.0, -0.55, 0.0)
	ground_body.add_child(vis)
	add_child(ground_body)

	var skirt_thickness := 10.0
	var skirt_depth := 28.0
	var span := map_half_size * 2.0
	var skirt_specs := [
		{"pos": Vector3(0.0, -skirt_depth * 0.5, -map_half_size), "size": Vector3(span, skirt_depth, skirt_thickness)},
		{"pos": Vector3(0.0, -skirt_depth * 0.5, map_half_size), "size": Vector3(span, skirt_depth, skirt_thickness)},
		{"pos": Vector3(-map_half_size, -skirt_depth * 0.5, 0.0), "size": Vector3(skirt_thickness, skirt_depth, span)},
		{"pos": Vector3(map_half_size, -skirt_depth * 0.5, 0.0), "size": Vector3(skirt_thickness, skirt_depth, span)}
	]
	for s in skirt_specs:
		var sm := BoxMesh.new()
		sm.size = s["size"]
		var s_node := MeshInstance3D.new()
		s_node.mesh = sm
		s_node.material_override = skirt_mat
		s_node.position = s["pos"]
		add_child(s_node)


func _build_starter_boulders() -> void:
	var rock_mat := _make_shared_mat(Color(0.42, 0.33, 0.24, 1.0), 0.93)
	var center := Vector3(34.0, 0.0, -55.0)

	for i in range(24):
		var angle := _rng.randf_range(0.0, TAU)
		var dist := _rng.randf_range(7.0, 34.0)
		var pos := center + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		var radius := _rng.randf_range(1.6, 3.8)
		var height := _rng.randf_range(1.2, 2.8)

		var body := StaticBody3D.new()
		body.position = pos + Vector3(0.0, height * 0.45, 0.0)

		var cyl := CylinderMesh.new()
		cyl.top_radius = radius * 0.72
		cyl.bottom_radius = radius
		cyl.height = height

		var vis := MeshInstance3D.new()
		vis.mesh = cyl
		vis.material_override = rock_mat
		vis.scale = Vector3(1.0, 1.0, _rng.randf_range(0.8, 1.25))
		body.add_child(vis)

		var shape := CylinderShape3D.new()
		shape.radius = radius * 0.88
		shape.height = height
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)

		add_child(body)


func _spawn_checkpoints() -> void:
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.22
	pole_mesh.bottom_radius = 0.26
	pole_mesh.height = 6.5

	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.75
	cap_mesh.height = 1.5

	for cp in CHECKPOINTS:
		var pos: Vector3 = cp["pos"]
		var color: Color = cp["color"]
		var mat := _make_shared_mat(color, 0.45)

		var pole := MeshInstance3D.new()
		pole.mesh = pole_mesh
		pole.material_override = _make_shared_mat(Color(0.24, 0.22, 0.20, 1.0), 0.85)
		pole.position = pos + Vector3(0.0, 3.25, 0.0)
		add_child(pole)

		var cap_node := MeshInstance3D.new()
		cap_node.mesh = cap_mesh
		cap_node.material_override = mat
		cap_node.position = pos + Vector3(0.0, 6.8, 0.0)
		add_child(cap_node)


func _expand_world_sectors() -> void:
	_build_perimeter_ridges()
	_build_speed_flat_north()
	_build_timber_trail_nw()
	_build_quarry_mesa_ne()
	_build_basin_crossing_sw()


func _build_perimeter_ridges() -> void:
	var rock_mat := _make_shared_mat(Color(0.36, 0.27, 0.19, 1.0), 0.94)
	var post_mat := _make_shared_mat(Color(0.22, 0.15, 0.09, 1.0), 0.92)

	var ridge_mesh := CylinderMesh.new()
	ridge_mesh.top_radius = 4.5
	ridge_mesh.bottom_radius = 11.0
	ridge_mesh.height = 9.0

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.45, 2.6, 0.45)

	var boundary := 225.0
	var step := 36.0

	for i in range(13):
		var offset := -boundary + (i * step)
		var edges := [
			Vector3(offset, 0.0, -boundary),
			Vector3(offset, 0.0, boundary),
			Vector3(-boundary, 0.0, offset),
			Vector3(boundary, 0.0, offset)
		]
		for pos in edges:
			var jitter := Vector3(_rng.randf_range(-4.0, 4.0), 0.0, _rng.randf_range(-4.0, 4.0))
			var scale_y := _rng.randf_range(0.75, 1.65)
			var scale_xz := _rng.randf_range(0.9, 1.4)

			var ridge_body := StaticBody3D.new()
			ridge_body.position = pos + jitter + Vector3(0.0, 3.8 * scale_y, 0.0)

			var mound := MeshInstance3D.new()
			mound.mesh = ridge_mesh
			mound.material_override = rock_mat
			mound.scale = Vector3(scale_xz, scale_y, scale_xz)
			ridge_body.add_child(mound)

			var shape := CylinderShape3D.new()
			shape.radius = 7.5 * scale_xz
			shape.height = 9.0 * scale_y
			var col := CollisionShape3D.new()
			col.shape = shape
			ridge_body.add_child(col)
			add_child(ridge_body)

			if i % 2 == 0:
				var post := MeshInstance3D.new()
				post.mesh = post_mesh
				post.material_override = post_mat
				post.position = pos + Vector3(0.0, 1.3, 0.0)
				add_child(post)


func _build_speed_flat_north() -> void:
	var strip_mat := _make_shared_mat(Color(0.44, 0.35, 0.25, 1.0), 0.82)
	var marker_mat := _make_shared_mat(Color(0.88, 0.68, 0.22, 1.0), 0.5)

	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(26.0, 0.14, 110.0)

	var strip := MeshInstance3D.new()
	strip.mesh = strip_mesh
	strip.material_override = strip_mat
	strip.position = Vector3(0.0, 0.08, -185.0)
	add_child(strip)

	var pylon_mesh := CylinderMesh.new()
	pylon_mesh.top_radius = 0.25
	pylon_mesh.bottom_radius = 0.35
	pylon_mesh.height = 4.2

	for z_step in range(5):
		var z_pos := -140.0 - (z_step * 24.0)
		for side in [-14.5, 14.5]:
			var pylon := MeshInstance3D.new()
			pylon.mesh = pylon_mesh
			pylon.material_override = marker_mat
			pylon.position = Vector3(side, 2.1, z_pos)
			add_child(pylon)


func _build_timber_trail_nw() -> void:
	var log_mat := _make_shared_mat(Color(0.28, 0.18, 0.10, 1.0), 0.92)
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.45
	log_mesh.bottom_radius = 0.52
	log_mesh.height = 7.5

	var center := Vector3(-115.0, 0.0, -110.0)
	for i in range(14):
		var row := i / 2
		var col := i % 2
		var yaw := _rng.randf_range(-0.45, 0.45)
		var pos := center + Vector3(
			(col - 0.5) * 14.0 + _rng.randf_range(-2.0, 2.0),
			0.35,
			-row * 11.0 + _rng.randf_range(-2.0, 2.0)
		)

		var log_body := StaticBody3D.new()
		log_body.position = pos
		log_body.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		log_body.rotation.y = yaw

		var log_node := MeshInstance3D.new()
		log_node.mesh = log_mesh
		log_node.material_override = log_mat
		log_body.add_child(log_node)

		var shape := CylinderShape3D.new()
		shape.radius = 0.48
		shape.height = 7.5
		var col_node := CollisionShape3D.new()
		col_node.shape = shape
		log_body.add_child(col_node)

		add_child(log_body)


func _build_quarry_mesa_ne() -> void:
	var mesa_mat := _make_shared_mat(Color(0.47, 0.31, 0.20, 1.0), 0.93)
	var center := Vector3(115.0, 0.0, -115.0)

	var tiers := [
		{"size": Vector3(38.0, 3.2, 34.0), "y": 1.6, "offset": Vector3.ZERO},
		{"size": Vector3(24.0, 3.2, 22.0), "y": 4.8, "offset": Vector3(-3.0, 0.0, -2.0)},
		{"size": Vector3(12.0, 3.0, 12.0), "y": 7.9, "offset": Vector3(4.0, 0.0, 3.0)}
	]

	for t in tiers:
		var tier_size: Vector3 = t["size"]
		var off: Vector3 = t["offset"]

		var body := StaticBody3D.new()
		body.position = center + off + Vector3(0.0, float(t["y"]), 0.0)

		var mesh := BoxMesh.new()
		mesh.size = tier_size
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mesa_mat
		body.add_child(node)

		var shape := BoxShape3D.new()
		shape.size = tier_size
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)

		add_child(body)


func _build_basin_crossing_sw() -> void:
	var mud_mat := _make_shared_mat(Color(0.18, 0.12, 0.08, 1.0), 0.45)
	var island_mat := _make_shared_mat(Color(0.39, 0.30, 0.21, 1.0), 0.9)

	var basin_mesh := BoxMesh.new()
	basin_mesh.size = Vector3(68.0, 0.12, 68.0)
	var basin := MeshInstance3D.new()
	basin.mesh = basin_mesh
	basin.material_override = mud_mat
	basin.position = Vector3(-110.0, 0.08, 85.0)
	add_child(basin)

	var island_mesh := CylinderMesh.new()
	island_mesh.top_radius = 6.5
	island_mesh.bottom_radius = 8.5
	island_mesh.height = 0.7

	for coords in [
		Vector3(-126.0, 0.3, 72.0),
		Vector3(-96.0, 0.3, 88.0),
		Vector3(-118.0, 0.3, 104.0)
	]:
		var body := StaticBody3D.new()
		body.position = coords

		var island := MeshInstance3D.new()
		island.mesh = island_mesh
		island.material_override = island_mat
		body.add_child(island)

		var shape := CylinderShape3D.new()
		shape.radius = 7.5
		shape.height = 0.7
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)

		add_child(body)
