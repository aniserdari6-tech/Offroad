extends Node3D

@export var map_half_size := 250.0
@export var rock_count := 28
@export var dune_count := 16

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 42077
	_apply_procedural_textures()
	_spawn_canyon_rocks()
	_spawn_sand_dunes()


func _make_noise_texture(base_color: Color, var_color: Color, speck_color: Color, tex_size := 512) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	for y in range(tex_size):
		for x in range(tex_size):
			var nx := float(x) / float(tex_size)
			var ny := float(y) / float(tex_size)
			var wave := sin(nx * TAU * 6.0 + cos(ny * TAU * 4.0) * 1.5) * 0.5 + 0.5
			var grain := fmod(sin(float(x * 12.9898 + y * 78.233)) * 43758.5453, 1.0)
			if grain < 0.0:
				grain += 1.0

			var col := base_color.lerp(var_color, wave * 0.65 + grain * 0.35)
			if grain > 0.88:
				col = col.lerp(speck_color, 0.55)
			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	return tex


func _apply_procedural_textures() -> void:
	var grass_tex := _make_noise_texture(
		Color(0.18, 0.29, 0.14, 1.0),
		Color(0.28, 0.40, 0.19, 1.0),
		Color(0.12, 0.20, 0.09, 1.0)
	)
	var mud_tex := _make_noise_texture(
		Color(0.19, 0.11, 0.05, 1.0),
		Color(0.29, 0.18, 0.09, 1.0),
		Color(0.11, 0.06, 0.03, 1.0)
	)
	var rock_tex := _make_noise_texture(
		Color(0.36, 0.36, 0.39, 1.0),
		Color(0.50, 0.49, 0.52, 1.0),
		Color(0.22, 0.22, 0.25, 1.0)
	)
	var sand_tex := _make_noise_texture(
		Color(0.68, 0.56, 0.36, 1.0),
		Color(0.78, 0.67, 0.45, 1.0),
		Color(0.54, 0.43, 0.26, 1.0)
	)
	var body_tex := _make_noise_texture(
		Color(0.84, 0.30, 0.07, 1.0),
		Color(0.92, 0.38, 0.11, 1.0),
		Color(0.68, 0.22, 0.05, 1.0),
		256
	)
	var tread_tex := _make_noise_texture(
		Color(0.10, 0.11, 0.13, 1.0),
		Color(0.18, 0.19, 0.22, 1.0),
		Color(0.06, 0.06, 0.07, 1.0),
		256
	)

	var ground_mesh := get_node_or_null("../Ground/MeshInstance3D") as MeshInstance3D
	if ground_mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = grass_tex
		mat.uv1_scale = Vector3(48.0, 48.0, 1.0)
		mat.roughness = 0.9
		ground_mesh.material_override = mat

	for mud_node in get_tree().get_nodes_in_group("mud_zones"):
		var m_mesh := mud_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if m_mesh:
			var m_mat := StandardMaterial3D.new()
			m_mat.albedo_texture = mud_tex
			m_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.88)
			m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_mat.uv1_scale = Vector3(3.0, 3.0, 1.0)
			m_mat.roughness = 0.35
			m_mesh.material_override = m_mat

	for rock_node in get_tree().get_nodes_in_group("rocks"):
		var r_mesh := rock_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if r_mesh:
			var r_mat := StandardMaterial3D.new()
			r_mat.albedo_texture = rock_tex
			r_mat.uv1_scale = Vector3(1.5, 1.5, 1.0)
			r_mat.roughness = 0.85
			r_mesh.material_override = r_mat

	for sand_node in get_tree().get_nodes_in_group("sand_zones"):
		var s_mesh := sand_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if s_mesh:
			var s_mat := StandardMaterial3D.new()
			s_mat.albedo_texture = sand_tex
			s_mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
			s_mat.roughness = 0.92
			s_mesh.material_override = s_mat

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_texture = body_tex
	body_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
	body_mat.metallic = 0.15
	body_mat.roughness = 0.32

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_texture = tread_tex
	tire_mat.uv1_scale = Vector3(6.0, 6.0, 1.0)
	tire_mat.roughness = 0.82

	for mesh_path in ["../Truck/TubMesh", "../Truck/CabLowerMesh", "../Truck/Parts/Hood/Mesh"]:
		var m := get_node_or_null(mesh_path) as MeshInstance3D
		if m:
			m.material_override = body_mat

	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w_mesh := get_node_or_null("../Truck/%s/Mesh" % wheel_name) as MeshInstance3D
		if w_mesh:
			w_mesh.material_override = tire_mat


func _spawn_canyon_rocks() -> void:
	var rock_tex := _make_noise_texture(
		Color(0.36, 0.36, 0.39, 1.0),
		Color(0.50, 0.49, 0.52, 1.0),
		Color(0.22, 0.22, 0.25, 1.0),
		256
	)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_texture = rock_tex
	rock_mat.roughness = 0.85

	for i in range(rock_count):
		var body := StaticBody3D.new()
		var sx := _rng.randf_range(1.6, 3.8)
		var sy := _rng.randf_range(0.7, 2.1)
		var sz := _rng.randf_range(1.6, 3.8)

		var rx := _rng.randf_range(18.0, 52.0)
		var rz := _rng.randf_range(-85.0, -25.0)
		body.position = Vector3(rx, sy * 0.5, rz)
		body.rotation_degrees = Vector3(
			_rng.randf_range(-6.0, 6.0),
			_rng.randf_range(0.0, 360.0),
			_rng.randf_range(-6.0, 6.0)
		)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx, sy, sz)
		col.shape = shape

		var mesh_inst := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(sx, sy, sz)
		mesh_inst.mesh = mesh
		mesh_inst.material_override = rock_mat

		body.add_child(col)
		body.add_child(mesh_inst)
		body.add_to_group("rocks")
		add_child(body)


func _spawn_sand_dunes() -> void:
	var sand_tex := _make_noise_texture(
		Color(0.68, 0.56, 0.36, 1.0),
		Color(0.78, 0.67, 0.45, 1.0),
		Color(0.54, 0.43, 0.26, 1.0),
		256
	)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_texture = sand_tex
	sand_mat.roughness = 0.92

	for i in range(dune_count):
		var body := StaticBody3D.new()
		var dx := _rng.randf_range(-45.0, 45.0)
		var dz := _rng.randf_range(-165.0, -105.0)
		var sx := _rng.randf_range(9.0, 18.0)
		var sy := _rng.randf_range(0.5, 1.2)
		var sz := _rng.randf_range(8.0, 16.0)

		var pitch := _rng.randf_range(-8.0, 8.0)
		body.position = Vector3(dx, sy * 0.35, dz)
		body.rotation_degrees = Vector3(pitch, _rng.randf_range(-15.0, 15.0), _rng.randf_range(-4.0, 4.0))

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx, sy, sz)
		col.shape = shape

		var mesh_inst := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(sx, sy, sz)
		mesh_inst.mesh = mesh
		mesh_inst.material_override = sand_mat

		body.add_child(col)
		body.add_child(mesh_inst)
		body.add_to_group("sand_zones")
		add_child(body)
