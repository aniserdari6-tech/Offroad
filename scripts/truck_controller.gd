extends VehicleBody3D

signal state_changed

@export var max_engine_force := 3800.0
@export var max_brake_force := 52.0
@export var max_steer_angle := 0.48
@export var min_high_speed_steer := 0.15
@export var look_sensitivity := 0.0055
@export var orbit_distance := 8.4
@export var orbit_height := 2.8
@export var camera_follow_smoothing := 11.0
@export var damage_impulse_threshold := 14.0
@export var part_max_hp := 100.0
@export var max_detached_parts := 8

@onready var cockpit_cam: Camera3D = get_node_or_null("CockpitCam")
@onready var chase_cam: Camera3D = get_node_or_null("ChaseCam")
@onready var parts_container: Node = get_node_or_null("Parts")

var throttle_input := 0.0
var steer_input := 0.0
var awd_enabled := true
var diff_lock_enabled := false
var gear := 1
var use_cockpit := false
var surface_name := "DIRT"

var _look_yaw := 0.0
var _look_pitch := 0.25
var _cockpit_base_rot := Vector3.ZERO
var _spawn_transform: Transform3D
var _pending_reset := false
var _part_hp: Dictionary = {}
var _detached_count := 0
var _last_impact_pos := Vector3.ZERO
var _has_impact_pos := false
var _cam_initialized := false


func _ready() -> void:
	_spawn_transform = global_transform
	if cockpit_cam:
		_cockpit_base_rot = cockpit_cam.rotation

	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.10, 0.05)

	contact_monitor = true
	if max_contacts_reported < 4:
		max_contacts_reported = 4
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	for child in get_children():
		if child is VehicleWheel3D:
			var wheel := child as VehicleWheel3D
			wheel.wheel_friction_slip = 2.4
			wheel.suspension_stiffness = 44.0
			wheel.suspension_travel = 0.36
			wheel.suspension_rest_length = 0.22
			wheel.damping_compression = 3.2
			wheel.damping_relaxation = 3.8
			wheel.wheel_roll_influence = 0.14

	if parts_container != null:
		for part in parts_container.get_children():
			if part is Node3D:
				_part_hp[part.get_instance_id()] = part_max_hp

	var loader_script := load("res://scripts/wrangler_loader.gd")
	if loader_script != null and loader_script.has_method("attach_to_truck"):
		loader_script.call("attach_to_truck", self)

	_update_camera()
	_apply_camera_look(1.0)
	state_changed.emit()


func add_camera_look(delta_px: Vector2) -> void:
	_look_yaw -= delta_px.x * look_sensitivity
	if use_cockpit:
		_look_pitch = clampf(_look_pitch - (delta_px.y * look_sensitivity), deg_to_rad(-38.0), deg_to_rad(50.0))
	else:
		_look_pitch = clampf(_look_pitch + (delta_px.y * look_sensitivity), deg_to_rad(4.0), deg_to_rad(68.0))
	_apply_camera_look(1.0)


func reset_camera_look() -> void:
	_look_yaw = 0.0
	_look_pitch = deg_to_rad(22.0) if not use_cockpit else 0.0
	_cam_initialized = false
	_apply_camera_look(1.0)


func _detect_surface() -> String:
	var p := global_position
	if absf(p.x - (-28.0)) <= 18.0 and absf(p.z - (-46.0)) <= 18.0:
		return "MUD"
	if absf(p.x - (-110.0)) <= 35.0 and absf(p.z - 85.0) <= 35.0:
		return "MUD"
	if absf(p.x - 0.0) <= 28.0 and absf(p.z - (-135.0)) <= 28.0:
		return "SAND"
	if absf(p.x - 34.0) <= 36.0 and absf(p.z - (-55.0)) <= 36.0:
		return "ROCK"
	return "DIRT"


func _apply_camera_look(smooth_weight := 1.0) -> void:
	if cockpit_cam:
		cockpit_cam.rotation = Vector3(
			_cockpit_base_rot.x + _look_pitch,
			_cockpit_base_rot.y + _look_yaw,
			_cockpit_base_rot.z
		)

	if chase_cam:
		var horiz_dist := orbit_distance * cos(_look_pitch)
		var vert_offset := orbit_height + (orbit_distance * sin(_look_pitch) * 0.55)
		var offset := Vector3(
			sin(_look_yaw) * horiz_dist,
			vert_offset,
			cos(_look_yaw) * horiz_dist
		)
		var target_pos := global_position + Vector3(0.0, 1.0, 0.0)
		var desired_cam_pos := target_pos + offset

		if not _cam_initialized or smooth_weight >= 0.999:
			chase_cam.global_position = desired_cam_pos
			_cam_initialized = true
		else:
			chase_cam.global_position = chase_cam.global_position.lerp(desired_cam_pos, clampf(smooth_weight, 0.0, 1.0))

		chase_cam.look_at(target_pos, Vector3.UP)


func reset_truck() -> void:
	throttle_input = 0.0
	steer_input = 0.0
	steering = 0.0
	gear = 1
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_camera_look()
	_pending_reset = true

	for child in get_children():
		if child is VehicleWheel3D:
			var wheel := child as VehicleWheel3D
			wheel.engine_force = 0.0
			wheel.brake = 0.0
			wheel.steering = 0.0

	global_transform = _spawn_transform
	reset_physics_interpolation()
	state_changed.emit()


func set_controls(throttle: float, steer: float) -> void:
	throttle_input = clampf(throttle, -1.0, 1.0)
	steer_input = clampf(steer, -1.0, 1.0)


func toggle_camera() -> void:
	use_cockpit = !use_cockpit
	reset_camera_look()
	_update_camera()
	state_changed.emit()


func toggle_awd() -> void:
	awd_enabled = !awd_enabled
	state_changed.emit()


func toggle_diff_lock() -> void:
	diff_lock_enabled = !diff_lock_enabled
	state_changed.emit()


func shift_gear(delta_gear: int) -> void:
	gear = clampi(gear + delta_gear, -1, 4)
	state_changed.emit()


func get_speed_kmh() -> float:
	return linear_velocity.length() * 3.6


func get_pitch_deg() -> float:
	return rad_to_deg(rotation.x)


func get_roll_deg() -> float:
	return rad_to_deg(rotation.z)


func _update_camera() -> void:
	if cockpit_cam:
		cockpit_cam.current = use_cockpit
	if chase_cam:
		chase_cam.current = not use_cockpit
		chase_cam.top_level = not use_cockpit


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _pending_reset:
		state.transform = _spawn_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_pending_reset = false

	surface_name = _detect_surface()

	# Surface drag & rotational damping for heavier off-road feel
	var drag_mult := 1.0
	var ang_damp := 0.992
	match surface_name:
		"MUD":
			drag_mult = 0.965 if diff_lock_enabled else 0.935
			ang_damp = 0.965
		"SAND":
			drag_mult = 0.985 if awd_enabled else 0.965
			ang_damp = 0.982
		"ROCK":
			drag_mult = 0.992
			ang_damp = 0.975
		_:
			drag_mult = 0.995
			ang_damp = 0.990

	state.linear_velocity = Vector3(
		state.linear_velocity.x * drag_mult,
		state.linear_velocity.y,
		state.linear_velocity.z * drag_mult
	)
	state.angular_velocity *= ang_damp

	if state.get_contact_count() > 0:
		_last_impact_pos = state.get_contact_collider_position(0)
		_has_impact_pos = true


func _on_body_entered(other_body: Node) -> void:
	var impact_speed := linear_velocity.length()
	if other_body is RigidBody3D:
		impact_speed += (other_body as RigidBody3D).linear_velocity.length()

	if impact_speed < damage_impulse_threshold:
		return

	var severity := clampf((impact_speed - damage_impulse_threshold) * 2.2, 8.0, 65.0)
	_apply_part_damage(severity)


func _apply_part_damage(amount: float) -> void:
	if parts_container == null:
		return

	var local_hit := to_local(_last_impact_pos) if _has_impact_pos else Vector3.ZERO

	for part in parts_container.get_children():
		if not (part is Node3D):
			continue
		var part_3d := part as Node3D
		var pid := part_3d.get_instance_id()
		if not _part_hp.has(pid):
			continue

		var weight := 1.0
		if _has_impact_pos:
			var dist := part_3d.position.distance_to(local_hit)
			weight = clampf(1.35 - (dist * 0.35), 0.25, 1.35)

		_part_hp[pid] = float(_part_hp[pid]) - (amount * weight)
		part_3d.position.y -= 0.015 * weight
		part_3d.rotation.x += deg_to_rad(1.2 * weight)

		if float(_part_hp[pid]) <= 0.0:
			_part_hp.erase(pid)
			_detach_part(part_3d)


func _detach_part(part_3d: Node3D) -> void:
	if _detached_count >= max_detached_parts:
		part_3d.queue_free()
		return

	_detached_count += 1
	var world_xf := part_3d.global_transform
	var parent_node := part_3d.get_parent()
	if parent_node:
		parent_node.remove_child(part_3d)

	var debris := RigidBody3D.new()
	debris.global_transform = world_xf
	debris.linear_velocity = linear_velocity + Vector3(0.0, 2.0, 0.0)
	debris.angular_velocity = Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 0.25, 0.8)
	col.shape = box
	debris.add_child(col)

	debris.add_child(part_3d)
	part_3d.position = Vector3.ZERO
	part_3d.rotation = Vector3.ZERO

	get_tree().current_scene.add_child(debris)


func _get_gear_multiplier() -> float:
	match gear:
		-1:
			return -0.82
		0:
			return 0.0
		1:
			return 1.0
		2:
			return 0.75
		3:
			return 0.55
		4:
			return 0.40
		_:
			return 0.0


func _physics_process(delta: float) -> void:
	if _pending_reset:
		return

	var speed := linear_velocity.length()

	if throttle_input < -0.1 and gear > 0 and speed < 1.6:
		gear = -1
		state_changed.emit()

	var speed_factor := clampf(speed / 22.0, 0.0, 1.0)
	var allowed_steer := lerpf(max_steer_angle, min_high_speed_steer, speed_factor)
	var steer_rate := lerpf(0.09, 0.045, speed_factor)
	steering = move_toward(steering, steer_input * allowed_steer, steer_rate)

	var gear_mult := _get_gear_multiplier()
	var effective_throttle := throttle_input
	if gear == -1 and throttle_input < 0.0:
		effective_throttle = absf(throttle_input)

	var drive_force := effective_throttle * max_engine_force * gear_mult
	var brake_val := max_brake_force if (throttle_input < 0.0 and gear > 0 and speed >= 1.6) else 0.0

	var rear_force := drive_force
	var front_force := drive_force if awd_enabled else 0.0
	if diff_lock_enabled:
		rear_force *= 1.55
		front_force *= 1.55

	var target_slip := 2.4
	match surface_name:
		"MUD":
			target_slip = 3.65 if not diff_lock_enabled else 2.25
			rear_force *= 0.80
			front_force *= 0.85
		"SAND":
			target_slip = 3.30 if not awd_enabled else 2.55
			rear_force *= 0.88
		"ROCK":
			target_slip = 1.95 if diff_lock_enabled else 2.35
		_:
			target_slip = 1.75 if diff_lock_enabled else 2.35

	for child in get_children():
		if child is VehicleWheel3D:
			var wheel := child as VehicleWheel3D
			wheel.brake = brake_val
			wheel.wheel_friction_slip = target_slip
			if wheel.use_as_traction:
				if wheel.position.z < 0.0:
					wheel.engine_force = -front_force
				else:
					wheel.engine_force = -rear_force
			else:
				wheel.engine_force = 0.0

	if not use_cockpit:
		_apply_camera_look(delta * camera_follow_smoothing)
