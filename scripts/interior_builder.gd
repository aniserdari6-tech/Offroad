extends Node

var _cabin_root: Node3D = null
var _steering_wheel_3d: Node3D = null
var _truck: VehicleBody3D = null


func _ready() -> void:
	_truck = get_parent() as VehicleBody3D
	if _truck == null:
		return

	_build_3d_cabin()
	_sync_visibility()
	if _truck.has_signal("state_changed"):
		_truck.state_changed.connect(_sync_visibility)


func _process(_delta: float) -> void:
	if _truck == null or _cabin_root == null:
		return

	var should_show := bool(_truck.get("use_cockpit"))
	if _cabin_root.visible != should_show:
		_cabin_root.visible = should_show

	if _cabin_root.visible and _steering_wheel_3d:
		var steer_rad := float(_truck.get("steering"))
		_steering_wheel_3d.rotation.z = -steer_rad * 2.4


func _sync_visibility() -> void:
	if _cabin_root and _truck:
		_cabin_root.visible = bool(_truck.get("use_cockpit"))


func _make_box(parent: Node3D, n: String, sz: Vector3, pos: Vector3, rot_deg: Vector3, col: Color, metallic := 0.1, roughness := 0.65) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var box := BoxMesh.new()
	box.size = sz
	mi.mesh = box
	mi.position = pos
	mi.rotation_degrees = rot_deg

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = roughness
	mi.material_override = mat

	parent.add_child(mi)
	return mi


func _make_cyl(parent: Node3D, n: String, r_top: float, r_bot: float, h: float, pos: Vector3, rot_deg: Vector3, col: Color, metallic := 0.2, roughness := 0.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var cyl := CylinderMesh.new()
	cyl.top_radius = r_top
	cyl.bottom_radius = r_bot
	cyl.height = h
	mi.mesh = cyl
	mi.position = pos
	mi.rotation_degrees = rot_deg

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metallic
	mat.roughness = roughness
	mi.material_override = mat

	parent.add_child(mi)
	return mi


func _build_3d_cabin() -> void:
	_cabin_root = Node3D.new()
	_cabin_root.name = "InteriorCabin3D"
	_truck.add_child(_cabin_root)

	var dash_dark := Color(0.11, 0.13, 0.17, 1.0)
	var trim_gunmetal := Color(0.22, 0.25, 0.30, 1.0)
	var orange_accent := Color(0.92, 0.36, 0.08, 1.0)
	var yellow_marker := Color(0.98, 0.82, 0.14, 1.0)

	# Main dashboard cowl across front of cab
	_make_box(_cabin_root, "DashCowl", Vector3(1.78, 0.20, 0.52), Vector3(0.0, 1.06, -0.84), Vector3(6.0, 0.0, 0.0), dash_dark, 0.1, 0.7)
	_make_box(_cabin_root, "DashAccentStripe", Vector3(1.72, 0.03, 0.06), Vector3(0.0, 1.09, -0.58), Vector3(0.0, 0.0, 0.0), orange_accent, 0.2, 0.4)

	# Windshield pillars (A-pillars) and top header bar
	_make_box(_cabin_root, "APillarL", Vector3(0.07, 0.56, 0.08), Vector3(-0.82, 1.32, -0.66), Vector3(-24.0, 0.0, -6.0), dash_dark)
	_make_box(_cabin_root, "APillarR", Vector3(0.07, 0.56, 0.08), Vector3(0.82, 1.32, -0.66), Vector3(-24.0, 0.0, 6.0), dash_dark)
	_make_box(_cabin_root, "TopHeaderBar", Vector3(1.74, 0.09, 0.12), Vector3(0.0, 1.56, -0.52), Vector3(0.0, 0.0, 0.0), dash_dark)

	# Top rearview mirror mount & housing
	_make_box(_cabin_root, "MirrorStalk", Vector3(0.03, 0.11, 0.03), Vector3(0.0, 1.50, -0.50), Vector3(0.0, 0.0, 0.0), trim_gunmetal, 0.5, 0.35)
	_make_box(_cabin_root, "MirrorHousing", Vector3(0.36, 0.09, 0.04), Vector3(0.0, 1.43, -0.50), Vector3(4.0, 0.0, 0.0), dash_dark, 0.2, 0.4)
	_make_box(_cabin_root, "MirrorGlass", Vector3(0.33, 0.065, 0.01), Vector3(0.0, 1.43, -0.478), Vector3(4.0, 0.0, 0.0), Color(0.55, 0.72, 0.85, 1.0), 0.85, 0.12)

	# Windshield wiper blades along lower glass
	_make_box(_cabin_root, "WiperL", Vector3(0.46, 0.02, 0.02), Vector3(-0.34, 1.15, -0.66), Vector3(-22.0, 8.0, 0.0), trim_gunmetal)
	_make_box(_cabin_root, "WiperR", Vector3(0.46, 0.02, 0.02), Vector3(0.34, 1.15, -0.66), Vector3(-22.0, -8.0, 0.0), trim_gunmetal)

	# Center switch panel + gear shifter
	_make_box(_cabin_root, "SwitchPanel", Vector3(0.34, 0.12, 0.18), Vector3(0.24, 1.03, -0.64), Vector3(18.0, 0.0, 0.0), trim_gunmetal, 0.3, 0.5)
	for i in range(4):
		var sx := 0.13 + float(i) * 0.072
		var sw_col := orange_accent if i == 0 else (yellow_marker if i == 1 else Color(0.85, 0.2, 0.18, 1.0))
		_make_box(_cabin_root, "ToggleSw_%d" % i, Vector3(0.025, 0.045, 0.025), Vector3(sx, 1.06, -0.58), Vector3(-25.0, 0.0, 0.0), sw_col)

	_make_box(_cabin_root, "CenterConsole", Vector3(0.30, 0.16, 0.55), Vector3(0.24, 0.94, -0.28), Vector3(0.0, 0.0, 0.0), dash_dark)
	_make_cyl(_cabin_root, "ShifterBoot", 0.045, 0.065, 0.08, Vector3(0.24, 1.04, -0.34), Vector3.ZERO, trim_gunmetal)
	_make_cyl(_cabin_root, "ShifterKnob", 0.042, 0.042, 0.055, Vector3(0.24, 1.11, -0.34), Vector3.ZERO, orange_accent, 0.2, 0.35)

	# 3D Steering wheel assembly in front of driver seat
	_steering_wheel_3d = Node3D.new()
	_steering_wheel_3d.name = "SteeringWheel3D"
	_steering_wheel_3d.position = Vector3(-0.34, 1.16, -0.62)
	_steering_wheel_3d.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	_cabin_root.add_child(_steering_wheel_3d)

	_make_cyl(_steering_wheel_3d, "WheelColumn", 0.045, 0.045, 0.20, Vector3(0.0, 0.0, -0.10), Vector3(90.0, 0.0, 0.0), trim_gunmetal)
	_make_cyl(_steering_wheel_3d, "WheelHub", 0.075, 0.075, 0.04, Vector3(0.0, 0.0, 0.01), Vector3(90.0, 0.0, 0.0), trim_gunmetal, 0.4, 0.35)
	_make_box(_steering_wheel_3d, "SpokeL", Vector3(0.14, 0.032, 0.02), Vector3(-0.11, -0.02, 0.0), Vector3(0.0, 0.0, -10.0), trim_gunmetal)
	_make_box(_steering_wheel_3d, "SpokeR", Vector3(0.14, 0.032, 0.02), Vector3(0.11, -0.02, 0.0), Vector3(0.0, 0.0, 10.0), trim_gunmetal)
	_make_box(_steering_wheel_3d, "SpokeB", Vector3(0.032, 0.14, 0.02), Vector3(0.0, -0.11, 0.0), Vector3.ZERO, trim_gunmetal)

	# Rim segments forming a rally steering wheel + yellow 12-o'clock marker
	_make_box(_steering_wheel_3d, "RimTop", Vector3(0.22, 0.036, 0.036), Vector3(0.0, 0.19, 0.0), Vector3.ZERO, dash_dark)
	_make_box(_steering_wheel_3d, "RimBottom", Vector3(0.22, 0.036, 0.036), Vector3(0.0, -0.19, 0.0), Vector3.ZERO, dash_dark)
	_make_box(_steering_wheel_3d, "RimLeft", Vector3(0.036, 0.22, 0.036), Vector3(-0.19, 0.0, 0.0), Vector3.ZERO, dash_dark)
	_make_box(_steering_wheel_3d, "RimRight", Vector3(0.036, 0.22, 0.036), Vector3(0.19, 0.0, 0.0), Vector3.ZERO, dash_dark)
	_make_box(_steering_wheel_3d, "RimDiagFL", Vector3(0.14, 0.036, 0.036), Vector3(-0.135, 0.135, 0.0), Vector3(0.0, 0.0, -45.0), dash_dark)
	_make_box(_steering_wheel_3d, "RimDiagFR", Vector3(0.14, 0.036, 0.036), Vector3(0.135, 0.135, 0.0), Vector3(0.0, 0.0, 45.0), dash_dark)
	_make_box(_steering_wheel_3d, "RimDiagBL", Vector3(0.14, 0.036, 0.036), Vector3(-0.135, -0.135, 0.0), Vector3(0.0, 0.0, 45.0), dash_dark)
	_make_box(_steering_wheel_3d, "RimDiagBR", Vector3(0.14, 0.036, 0.036), Vector3(0.135, -0.135, 0.0), Vector3(0.0, 0.0, -45.0), dash_dark)
	_make_box(_steering_wheel_3d, "YellowTopMarker", Vector3(0.045, 0.042, 0.042), Vector3(0.0, 0.195, 0.005), Vector3.ZERO, yellow_marker)
