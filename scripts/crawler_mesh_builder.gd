extends Node

@export var body_material: Material
@export var trim_material: Material
@export var glass_material: Material
@export var accent_material: Material


func _ready() -> void:
	var truck := get_parent() as VehicleBody3D
	if truck == null:
		return

	_prepare_materials()
	_hide_legacy_box_meshes(truck)
	_build_contoured_body(truck)
	_build_raked_cabin_and_glass(truck)
	_build_front_bullbar_and_hooks(truck)


func _prepare_materials() -> void:
	if body_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.32, 0.08, 1.0)
		m.metallic = 0.12
		m.roughness = 0.34
		body_material = m
	if trim_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.11, 0.12, 0.14, 1.0)
		m.roughness = 0.78
		trim_material = m
	if glass_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.2, 0.26, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.12
		glass_material = m
	if accent_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.82, 0.14, 0.1, 1.0)
		m.metallic = 0.35
		m.roughness = 0.4
		accent_material = m

	for mat in [body_material, trim_material, glass_material, accent_material]:
		if mat is BaseMaterial3D:
			(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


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


func _make_quad_mesh(v00: Vector3, v10: Vector3, v11: Vector3, v01: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var e1 := v10 - v00
	var e2 := v01 - v00
	var n := e1.cross(e2).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP

	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(v00)

	st.set_normal(n)
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(v10)

	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(v11)

	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(v00)

	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(v11)

	st.set_normal(n)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(v01)

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = st.commit()
	if mat:
		mesh_inst.material_override = mat
	return mesh_inst


func _add_closed_prism(parent: Node, name: String, pts_bottom: Array[Vector3], pts_top: Array[Vector3], mat: Material) -> void:
	var holder := Node3D.new()
	holder.name = name
	var count := pts_bottom.size()
	if count < 3 or pts_top.size() != count:
		return

	# Top face
	for i in range(1, count - 1):
		var st_top := SurfaceTool.new()
		st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := pts_top[0]
		var b := pts_top[i]
		var c := pts_top[i + 1]
		var n := (b - a).cross(c - a).normalized()
		st_top.set_normal(n)
		st_top.add_vertex(a)
		st_top.add_vertex(b)
		st_top.add_vertex(c)
		var mi := MeshInstance3D.new()
		mi.mesh = st_top.commit()
		if mat:
			mi.material_override = mat
		holder.add_child(mi)

	# Bottom face
	for i in range(1, count - 1):
		var st_bot := SurfaceTool.new()
		st_bot.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := pts_bottom[0]
		var b := pts_bottom[i + 1]
		var c := pts_bottom[i]
		var n := (b - a).cross(c - a).normalized()
		st_bot.set_normal(n)
		st_bot.add_vertex(a)
		st_bot.add_vertex(b)
		st_bot.add_vertex(c)
		var mi := MeshInstance3D.new()
		mi.mesh = st_bot.commit()
		if mat:
			mi.material_override = mat
		holder.add_child(mi)

	# Side quads
	for i in range(count):
		var nxt := (i + 1) % count
		var quad := _make_quad_mesh(pts_bottom[i], pts_bottom[nxt], pts_top[nxt], pts_top[i], mat)
		holder.add_child(quad)

	parent.add_child(holder)


func _build_contoured_body(truck: VehicleBody3D) -> void:
	var bot: Array[Vector3] = [
		Vector3(-0.88, 0.34, -2.28),
		Vector3(0.88, 0.34, -2.28),
		Vector3(1.04, 0.34, -0.65),
		Vector3(1.02, 0.34, 2.34),
		Vector3(-1.02, 0.34, 2.34),
		Vector3(-1.04, 0.34, -0.65)
	]
	var top: Array[Vector3] = [
		Vector3(-0.82, 0.86, -2.18),
		Vector3(0.82, 0.86, -2.18),
		Vector3(0.98, 0.90, -0.55),
		Vector3(0.96, 0.92, 2.28),
		Vector3(-0.96, 0.92, 2.28),
		Vector3(-0.98, 0.90, -0.55)
	]
	_add_closed_prism(truck, "ContouredTub", bot, top, body_material)

	var bed_bot: Array[Vector3] = [
		Vector3(-0.92, 0.90, 0.65),
		Vector3(0.92, 0.90, 0.65),
		Vector3(0.90, 0.90, 2.26),
		Vector3(-0.90, 0.90, 2.26)
	]
	var bed_top: Array[Vector3] = [
		Vector3(-0.86, 1.04, 0.72),
		Vector3(0.86, 1.04, 0.72),
		Vector3(0.84, 1.02, 2.20),
		Vector3(-0.84, 1.02, 2.20)
	]
	_add_closed_prism(truck, "ContouredRearDeck", bed_bot, bed_top, trim_material)


func _build_raked_cabin_and_glass(truck: VehicleBody3D) -> void:
	var glass_bot: Array[Vector3] = [
		Vector3(-0.84, 0.90, -0.62),
		Vector3(0.84, 0.90, -0.62),
		Vector3(0.84, 0.90, 0.68),
		Vector3(-0.84, 0.90, 0.68)
	]
	var glass_top: Array[Vector3] = [
		Vector3(-0.76, 1.48, -0.10),
		Vector3(0.76, 1.48, -0.10),
		Vector3(0.76, 1.48, 0.62),
		Vector3(-0.76, 1.48, 0.62)
	]
	_add_closed_prism(truck, "RakedCabinGlass", glass_bot, glass_top, glass_material)

	var roof_bot: Array[Vector3] = [
		Vector3(-0.82, 1.48, -0.14),
		Vector3(0.82, 1.48, -0.14),
		Vector3(0.82, 1.48, 0.66),
		Vector3(-0.82, 1.48, 0.66)
	]
	var roof_top: Array[Vector3] = [
		Vector3(-0.75, 1.60, -0.06),
		Vector3(0.75, 1.60, -0.06),
		Vector3(0.75, 1.58, 0.60),
		Vector3(-0.75, 1.58, 0.60)
	]
	_add_closed_prism(truck, "RakedRoofCap", roof_bot, roof_top, trim_material)


func _build_front_bullbar_and_hooks(truck: VehicleBody3D) -> void:
	var bar_bot: Array[Vector3] = [
		Vector3(-0.62, 0.48, -2.42),
		Vector3(0.62, 0.48, -2.42),
		Vector3(0.56, 0.48, -2.62),
		Vector3(-0.56, 0.48, -2.62)
	]
	var bar_top: Array[Vector3] = [
		Vector3(-0.50, 0.78, -2.28),
		Vector3(0.50, 0.78, -2.28),
		Vector3(0.46, 0.78, -2.44),
		Vector3(-0.46, 0.78, -2.44)
	]
	_add_closed_prism(truck, "FrontBullBar", bar_bot, bar_top, trim_material)

	for side_x in [-0.72, 0.72]:
		var hk_bot: Array[Vector3] = [
			Vector3(side_x - 0.08, 0.36, -2.35),
			Vector3(side_x + 0.08, 0.36, -2.35),
			Vector3(side_x + 0.08, 0.36, -2.56),
			Vector3(side_x - 0.08, 0.36, -2.56)
		]
		var hk_top: Array[Vector3] = [
			Vector3(side_x - 0.08, 0.48, -2.35),
			Vector3(side_x + 0.08, 0.48, -2.35),
			Vector3(side_x + 0.08, 0.48, -2.56),
			Vector3(side_x - 0.08, 0.48, -2.56)
		]
		_add_closed_prism(truck, "TowHook_%s" % ("L" if side_x < 0.0 else "R"), hk_bot, hk_top, accent_material)
