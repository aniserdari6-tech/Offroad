extends Node3D

@export var map_half_size := 250.0
@export var rock_count := 34
@export var dune_count := 18
@export var fence_post_count := 24

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 42077
	_apply_procedural_textures()
	_flush_terrain_mounds()
	_spawn_canyon_rocks()
	_spawn_sand_dunes()
	_spawn_mud_borders()
	_spawn_dirt_town_posts()


func _spawn_checkpoints() -> void:
	var checkpoints := [
		{"pos": Vector3(-5.5, 0.0, -10.0), "color": Color(0.35, 0.75, 0.35, 1.0)},
		{"pos": Vector3(-20.0, 0.0, -46.0), "color": Color(0.55, 0.32, 0.14, 1.0)},
		{"pos": Vector3(17.0, 0.0, -55.0), "color": Color(0.85, 0.45, 0.18, 1.0)},
		{"pos": Vector3(-12.0, 0.0, -135.0), "color": Color(0.92, 0.76, 0.38, 1.0)}
	]

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.24, 0.17, 0.11, 1.0)
	post_mat.roughness = 0.92

	for cp in checkpoints:
		var base_pos: Vector3 = cp["pos"]
		var cap_col: Color = cp["color"]

		var marker_root := Node3D.new()
		marker_root.position = base_pos

		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.14
		cyl.bottom_radius = 0.18
		cyl.height = 3.2
		post.mesh = cyl
		post.material_override = post_mat
		post.position = Vector3(0.0, 1.6, 0.0)
		marker_root.add_child(post)

		var cap := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.75, 0.45, 0.25)
		cap.mesh = box
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = cap_col
		cap_mat.roughness = 0.55
		cap.material_override = cap_mat
		cap.position = Vector3(0.0, 3.05, 0.0)
		marker_root.add_child(cap)

		add_child(marker_root)


func _make_dirt_texture(base_color: Color, var_color: Color, speck_color: Color, rut_strength := 0.0, tex_size := 512) -> ImageTexture:
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	for y in range(tex_size):
		for x in range(tex_size):
			var nx := float(x) / float(tex_size)
			var ny := float(y) / float(tex_size)

			var wave1 := sin(nx * TAU * 4.0 + cos(ny * TAU * 3.0) * 1.4) * 0.5 + 0.5
			var wave2 := sin(ny * TAU * 9.0 + cos(nx * TAU * 7.0) * 1.1) * 0.5 + 0.5
			var grain := fmod(sin(float(x * 12.9898 + y * 78.233)) * 43758.5453, 1.0)
			if grain < 0.0:
				grain += 1.0

			var blend := wave1 * 0.45 + wave2 * 0.25 + grain * 0.30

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
	var dirt_tex := _make_dirt_texture(
		Color(0.34, 0.25, 0.16, 1.0),
		Color(0.47, 0.36, 0.23, 1.0),
		Color(0.20, 0.14, 0.09, 1.0),
		0.18
	)
	var dirt_normal := _make_normal_from_noise(2.6)

	var mud_tex := _make_dirt_texture(
		Color(0.14, 0.08, 0.04, 1.0),
		Color(0.24, 0.14, 0.07, 1.0),
		Color(0.08, 0.04, 0.02, 1.0),
		0.35
	)
	var mud_normal := _make_normal_from_noise(3.4)

	var rock_tex := _make_dirt_texture(
		Color(0.38, 0.31, 0.25, 1.0),
		Color(0.52, 0.44, 0.36, 1.0),
		Color(0.22, 0.17, 0.13, 1.0),
		0.0
	)
	var rock_normal := _make_normal_from_noise(3.2)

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


func _flush_terrain_mounds() -> void:
	# Sink tilted mounds/bumps slightly and add a wider base skirt down to y = -0.05
	# so corners never float or show sharp gaps against the main ground plane.
	var skirt_mat := StandardMaterial3D.new()
	skirt_mat.albedo_color = Color(0.32, 0.23, 0.15, 1.0)
	skirt_mat.roughness = 0.95

	var sand_skirt_mat := StandardMaterial3D.new()
	sand_skirt_mat.albedo_color = Color(0.54, 0.42, 0.25, 1.0)
	sand_skirt_mat.roughness = 0.95

	for node_name in ["HillMound1", "BumpLeft1", "BumpRight1", "HillMound2", "TestRamp"]:
		var mound := get_node_or_null("../%s" % node_name) as Node3D
		if mound == null:
			continue
		mound.position.y -= 0.10
		var skirt := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(6.2, 0.36, 6.2) if "Bump" in node_name else Vector3(13.6, 0.42, 9.6)
		skirt.mesh = box
		skirt.material_override = skirt_mat
		skirt.position = Vector3(mound.position.x, -0.14, mound.position.z)
		add_child(skirt)

	var sand_zone := get_node_or_null("../SandTrialZone") as Node3D
	if sand_zone:
		sand_zone.position.y = 0.02
		var s_skirt := MeshInstance3D.new()
		var s_box := BoxMesh.new()
		s_box.size = Vector3(50.0, 0.24, 50.0)
		s_skirt.mesh = s_box
		s_skirt.material_override = sand_skirt_mat
		s_skirt.position = Vector3(sand_zone.position.x, -0.08, sand_zone.position.z)
		add_child(s_skirt)


func _spawn_canyon_rocks() -> void:
	var rock_tex := _make_dirt_texture(
		Color(0.38, 0.31, 0.25, 1.0),
		Color(0.52, 0.44, 0.36, 1.0),
		Color(0.22, 0.17, 0.13, 1.0),
		0.0,
		256
	)
	var rock_normal := _make_normal_from_noise(3.2, 128)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_texture = rock_tex
	rock_mat.normal_enabled = true
	rock_mat.normal_texture = rock_normal
	rock_mat.normal_scale = 1.0
	rock_mat.roughness = 0.88

	# Also soften existing scene rocks (ObstacleRock1..3) by adding a flattened boulder cap
	for existing_name in ["ObstacleRock1", "ObstacleRock2", "ObstacleRock3"]:
		var ex := get_node_or_null("../%s" % existing_name) as Node3D
		if ex:
			var cap := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 1.25
			sph.height = 1.65
			cap.mesh = sph
			cap.material_override = rock_mat
			cap.scale = Vector3(1.15, 0.85, 1.1)
			ex.add_child(cap)

	for i in range(rock_count):
		var body := StaticBody3D.new()
		var sx := _rng.randf_range(1.8, 4.2)
		var sy := _rng.randf_range(0.8, 2.2)
		var sz := _rng.randf_range(1.8, 4.2)

		var rx := _rng.randf_range(18.0, 54.0)
		var rz := _rng.randf_range(-88.0, -24.0)
		body.position = Vector3(rx, sy * 0.42, rz)
		body.rotation_degrees = Vector3(
			_rng.randf_range(-8.0, 8.0),
			_rng.randf_range(0.0, 360.0),
			_rng.randf_range(-8.0, 8.0)
		)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx * 0.92, sy * 0.9, sz * 0.92)
		col.shape = shape
		body.add_child(col)

		var mesh_inst := MeshInstance3D.new()
		if i % 2 == 0:
			var sph := SphereMesh.new()
			sph.radius = 0.5
			sph.height = 1.0
			sph.radial_segments = 16
			sph.rings = 10
			mesh_inst.mesh = sph
			mesh_inst.scale = Vector3(sx, sy, sz)
		else:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.36
			cyl.bottom_radius = 0.52
			cyl.height = 1.0
			cyl.radial_segments = 14
			mesh_inst.mesh = cyl
			mesh_inst.scale = Vector3(sx, sy, sz)

		mesh_inst.material_override = rock_mat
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
		var sx := _rng.randf_range(10.0, 19.0)
		var sy := _rng.randf_range(0.55, 1.25)
		var sz := _rng.randf_range(9.0, 17.0)

		var pitch := _rng.randf_range(-7.0, 7.0)
		body.position = Vector3(dx, sy * 0.25, dz)
		body.rotation_degrees = Vector3(pitch, _rng.randf_range(-15.0, 15.0), _rng.randf_range(-4.0, 4.0))

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(sx * 0.9, sy * 0.85, sz * 0.9)
		col.shape = shape
		body.add_child(col)

		var mesh_inst := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.5
		sph.height = 1.0
		sph.radial_segments = 16
		sph.rings = 10
		mesh_inst.mesh = sph
		mesh_inst.scale = Vector3(sx, sy, sz)
		mesh_inst.material_override = sand_mat

		body.add_child(mesh_inst)
		body.add_to_group("sand_zones")
		add_child(body)


func _spawn_mud_borders() -> void:
	# Adds a slightly wider damp-earth apron around mud zones so edges blend into dirt
	var damp_tex := _make_dirt_texture(
		Color(0.22, 0.15, 0.09, 1.0),
		Color(0.32, 0.22, 0.13, 1.0),
		Color(0.13, 0.08, 0.04, 1.0),
		0.28,
		256
	)
	var damp_mat := StandardMaterial3D.new()
	damp_mat.albedo_texture = damp_tex
	damp_mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
	damp_mat.roughness = 0.48
	damp_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	damp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for mud_node in get_tree().get_nodes_in_group("mud_zones"):
		if not (mud_node is Node3D):
			continue
		var m_3d := mud_node as Node3D
		var apron := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(17.5, 0.06, 19.5)
		apron.mesh = box
		apron.material_override = damp_mat
		apron.position = Vector3(m_3d.global_position.x, 0.025, m_3d.global_position.z)
		add_child(apron)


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
