extends Node3D

@export var map_half_size := 250.0
@export var rock_count := 32
@export var dune_count := 18
@export var fence_post_count := 24

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 42077
	_apply_procedural_textures()
	_spawn_canyon_rocks()
	_spawn_sand_dunes()
	_spawn_dirt_town_posts()


func _make_dirt_texture(base_color: Color, var_color: Color, speck_color: Color, rut_strength := 0.0, tex_size := 512) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	for y in range(tex_size):
		for x in range(tex_size):
			var nx := float(x) / float(tex_size)
			var ny := float(y) / float(tex_size)

			# Layered organic soil waves + fine pebble grain
			var wave1 := sin(nx * TAU * 4.0 + cos(ny * TAU * 3.0) * 1.4) * 0.5 + 0.5
			var wave2 := sin(ny * TAU * 9.0 + cos(nx * TAU * 7.0) * 1.1) * 0.5 + 0.5
			var grain := fmod(sin(float(x * 12.9898 + y * 78.233)) * 43758.5453, 1.0)
			if grain < 0.0:
				grain += 1.0

			var blend := wave1 * 0.45 + wave2 * 0.25 + grain * 0.30

			# Optional parallel tire-rut darkening for dirt tracks / mud
			if rut_strength > 0.0:
				var rut := pow(abs(sin(nx * TAU * 2.0)), 6.0)
				blend = clampf(blend - rut * rut_strength, 0.0, 1.0)

			var col := base_color.lerp(var_color, blend)
			if grain > 0.86:
				col = col.lerp(speck_color, 0.65)
			elif grain < 0.12:
				col = col.darkened(0.18)

			img.set_pixel(x, y, col)

	return ImageTexture.create_from_image(img)


func _make_normal_from_noise(strength := 2.4, tex_size := 256) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	for y in range(tex_size):
		for x in range(tex_size):
			var h_l := fmod(sin(float((x - 1) * 12.9898 + y * 78.233)) * 43758.5453, 1.0)
			var h_r := fmod(sin(float((x + 1) * 12.9898 + y * 78.233)) * 43758.5453, 1.0)
			var h_d := fmod(sin(float(x * 12.9898 + (y - 1) * 78.233)) * 43758.5453, 1.0)
			var h_u := fmod(sin(float(x * 12.9898 + (y + 1) * 78.233)) * 43758.5453, 1.0)

			var dx := (h_l - h_r) * strength * 0.15
			var dy := (h_d - h_u) * strength * 0.15
			var n := Vector3(dx, dy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))

	return ImageTexture.create_from_image(img)


func _apply_procedural_textures() -> void:
	# Hard-packed dusty Dirt Town earth
	var dirt_tex := _make_dirt_texture(
		Color(0.34, 0.25, 0.16, 1.0),
		Color(0.47, 0.36, 0.23, 1.0),
		Color(0.20, 0.14, 0.09, 1.0),
		0.18
	)
	var dirt_normal := _make_normal_from_noise(2.6)

	# Wet, dark rutted mud
	var mud_tex := _make_dirt_texture(
		Color(0.14, 0.08, 0.04, 1.0),
		Color(0.24, 0.14, 0.07, 1.0),
		Color(0.08, 0.04, 0.02, 1.0),
		0.35
	)
	var mud_normal := _make_normal_from_noise(3.4)

	# Dusty canyon sandstone/rock
	var rock_tex := _make_dirt_texture(
		Color(0.38, 0.31, 0.25, 1.0),
		Color(0.52, 0.44, 0.36, 1.0),
		Color(0.22, 0.17, 0.13, 1.0),
		0.0
	)
	var rock_normal := _make_normal_from_noise(3.2)

	# Dry ochre sand / dust
	var sand_tex := _make_dirt_texture(
		Color(0.62, 0.49, 0.30, 1.0),
		Color(0.75, 0.61, 0.39, 1.0),
		Color(0.44, 0.33, 0.19, 1.0),
		0.12
	)

	var ground_mesh := get_node_or_null("../Ground/MeshInstance3D") as MeshInstance3D
	if ground_mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = dirt_tex
		mat.normal_enabled = true
		mat.normal_texture = dirt_normal
		mat.normal_scale = 0.85
		mat.uv1_scale = Vector3(54.0, 54.0, 1.0)
		mat.roughness = 0.94
		ground_mesh.material_override = mat

	for mud_node in get_tree().get_nodes_in_group("mud_zones"):
		var m_mesh := mud_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if m_mesh:
			var m_mat := StandardMaterial3D.new()
			m_mat.albedo_texture = mud_tex
			m_mat.normal_enabled = true
			m_mat.normal_texture = mud_normal
			m_mat.normal_scale = 1.1
			m_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.94)
			m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m_mat.uv1_scale = Vector3(3.5, 3.5, 1.0)
			# Wet glossy mud sheen
			m_mat.roughness = 0.22
			m_mat.metallic = 0.08
			m_mesh.material_override = m_mat

	for rock_node in get_tree().get_nodes_in_group("rocks"):
		var r_mesh := rock_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if r_mesh:
			var r_mat := StandardMaterial3D.new()
			r_mat.albedo_texture = rock_tex
			r_mat.normal_enabled = true
			r_mat.normal_texture = rock_normal
			r_mat.normal_scale = 1.0
			r_mat.uv1_scale = Vector3(1.8, 1.8, 1.0)
			r_mat.roughness = 0.88
			r_mesh.material_override = r_mat

	for sand_node in get_tree().get_nodes_in_group("sand_zones"):
		var s_mesh := sand_node.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if s_mesh:
			var s_mat := StandardMaterial3D.new()
			s_mat.albedo_texture = sand_tex
			s_mat.uv1_scale = Vector3(5.0, 5.0, 1.0)
			s_mat.roughness = 0.95
			s_mesh.material_override = s_mat

	# Subtle dusty coating on crawler paint & heavy mud-caked tires
	var body_tex := _make_dirt_texture(
		Color(0.82, 0.30, 0.08, 1.0),
		Color(0.90, 0.38, 0.12, 1.0),
		Color(0.45, 0.32, 0.18, 1.0),
		0.0,
		256
	)
	var tread_tex := _make_dirt_texture(
		Color(0.11, 0.09, 0.08, 1.0),
		Color(0.22, 0.17, 0.12, 1.0),
		Color(0.06, 0.05, 0.04, 1.0),
		0.25,
		256
	)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_texture = body_tex
	body_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
	body_mat.metallic = 0.14
	body_mat.roughness = 0.38

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_texture = tread_tex
	tire_mat.uv1_scale = Vector3(6.0, 6.0, 1.0)
	tire_mat.roughness = 0.88

	for mesh_path in ["../Truck/BodyTub", "../Truck/BodyHood"]:
		var m := get_node_or_null(mesh_path) as MeshInstance3D
		if m:
			m.material_override = body_mat

	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w_mesh := get_node_or_null("../Truck/%s/Mesh" % wheel_name) as MeshInstance3D
		if w_mesh:
			w_mesh.material_override = tire_mat


func _spawn_canyon_rocks() -> void:
	var rock_tex := _make_dirt_texture(
		Color(0.38, 0.31, 0.25, 1.0),
		Color(0.52, 0.44, 0.36, 1.0),
		Color(0.22, 0.17, 0.13, 1.0),
		0.0,
		256
	)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_texture = rock_tex
	rock_mat.roughness = 0.88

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
	var sand_tex := _make_dirt_texture(
		Color(0.62, 0.49, 0.30, 1.0),
		Color(0.75, 0.61, 0.39, 1.0),
		Color(0.44, 0.33, 0.19, 1.0),
		0.1,
		256
	)
	var sand_mat := StandardMaterial3D.new()
	sand_mat.albedo_texture = sand_tex
	sand_mat.roughness = 0.95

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


func _spawn_dirt_town_posts() -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.28, 0.20, 0.13, 1.0)
	wood_mat.roughness = 0.92

	for i in range(fence_post_count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z_pos := -8.0 - float(i / 2) * 8.5
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.09
		cyl.bottom_radius = 0.11
		cyl.height = 1.15
		post.mesh = cyl
		post.material_override = wood_mat
		post.position = Vector3(side * 9.5 + _rng.randf_range(-0.4, 0.4), 0.55, z_pos)
		post.rotation_degrees = Vector3(_rng.randf_range(-4.0, 4.0), 0.0, _rng.randf_range(-5.0, 5.0))
		add_child(post)
