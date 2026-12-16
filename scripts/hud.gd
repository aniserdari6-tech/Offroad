extends CanvasLayer

@export var truck_path: NodePath

@onready var status_label: Label = $StatusLabel
@onready var btn_camera: Button = $BtnCamera
@onready var btn_reset: Button = $BtnReset
@onready var btn_awd: Button = $BtnAWD
@onready var btn_diff_lock: Button = $BtnDiffLock
@onready var btn_gear_down: Button = $BtnGearDown
@onready var btn_gear_up: Button = $BtnGearUp
@onready var interior_cluster: Control = $InteriorCluster
@onready var wheel_gauge = $InteriorCluster/WheelGauge
@onready var speed_gauge = $InteriorCluster/SpeedGauge
@onready var btn_steer_left: Button = $BtnSteerLeft
@onready var btn_steer_right: Button = $BtnSteerRight
@onready var btn_brake: Button = $BtnBrake
@onready var btn_gas: Button = $BtnGas

var truck: Node = null
var steer_left_held := false
var steer_right_held := false
var gas_held := false
var brake_held := false
var _look_touch_index: int = -1


func _ready() -> void:
	if not truck_path.is_empty():
		truck = get_node(truck_path)
		if truck and truck.has_signal("state_changed"):
			truck.state_changed.connect(_refresh_status)

	btn_camera.pressed.connect(_on_camera_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_awd.pressed.connect(_on_awd_pressed)
	btn_diff_lock.pressed.connect(_on_diff_lock_pressed)
	btn_gear_down.pressed.connect(_on_gear_down_pressed)
	btn_gear_up.pressed.connect(_on_gear_up_pressed)

	_bind_hold_button(btn_steer_left, func(v: bool) -> void: steer_left_held = v)
	_bind_hold_button(btn_steer_right, func(v: bool) -> void: steer_right_held = v)
	_bind_hold_button(btn_gas, func(v: bool) -> void: gas_held = v)
	_bind_hold_button(btn_brake, func(v: bool) -> void: brake_held = v)

	_refresh_status()


func _bind_hold_button(btn: Button, setter: Callable) -> void:
	btn.button_down.connect(func() -> void: setter.call(true))
	btn.button_up.connect(func() -> void: setter.call(false))
	btn.mouse_exited.connect(func() -> void: setter.call(false))


func _unhandled_input(event: InputEvent) -> void:
	if truck == null or not truck.has_method("add_camera_look"):
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _look_touch_index == -1:
			_look_touch_index = touch.index
		elif not touch.pressed and touch.index == _look_touch_index:
			_look_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_index:
			truck.call("add_camera_look", drag.relative)


func _process(_delta: float) -> void:
	if truck == null:
		return

	var steer := 0.0
	if steer_left_held:
		steer += 1.0
	if steer_right_held:
		steer -= 1.0

	var throttle := 0.0
	if gas_held:
		throttle += 1.0
	if brake_held:
		throttle -= 1.0

	if truck.has_method("set_controls"):
		truck.set_controls(throttle, steer)

	if interior_cluster and interior_cluster.visible:
		_refresh_interior_gauges()


func _on_camera_pressed() -> void:
	if truck and truck.has_method("toggle_camera"):
		truck.toggle_camera()


func _on_reset_pressed() -> void:
	steer_left_held = false
	steer_right_held = false
	gas_held = false
	brake_held = false
	_look_touch_index = -1
	if truck and truck.has_method("reset_truck"):
		truck.reset_truck()


func _on_awd_pressed() -> void:
	if truck and truck.has_method("toggle_awd"):
		truck.toggle_awd()


func _on_diff_lock_pressed() -> void:
	if truck and truck.has_method("toggle_diff_lock"):
		truck.toggle_diff_lock()


func _on_gear_down_pressed() -> void:
	if truck and truck.has_method("shift_gear"):
		truck.shift_gear(-1)


func _on_gear_up_pressed() -> void:
	if truck and truck.has_method("shift_gear"):
		truck.shift_gear(1)


func _gear_label() -> String:
	if truck == null:
		return "1"
	var gear_val: int = int(truck.get("gear"))
	return "R" if gear_val == -1 else ("N" if gear_val == 0 else str(gear_val))


func _refresh_status() -> void:
	if truck == null:
		return
	var is_cockpit := bool(truck.get("use_cockpit"))
	var cam_name := "INTERIOR" if is_cockpit else "EXTERIOR"
	var gear_text := _gear_label()
	var awd_text := "ON" if truck.get("awd_enabled") else "OFF"
	var diff_text := "ON" if truck.get("diff_lock_enabled") else "OFF"
	status_label.text = "CAM: %s | GEAR: %s | AWD: %s | DIFF: %s" % [cam_name, gear_text, awd_text, diff_text]

	if interior_cluster:
		interior_cluster.visible = is_cockpit
		if is_cockpit:
			_refresh_interior_gauges()


func _refresh_interior_gauges() -> void:
	if truck == null:
		return
	var steer_rad := float(truck.get("steering"))
	if wheel_gauge and wheel_gauge.has_method("set_wheel_angle"):
		wheel_gauge.set_wheel_angle(-steer_rad * 2.2)

	var kmh := float(truck.call("get_speed_kmh")) if truck.has_method("get_speed_kmh") else 0.0
	if speed_gauge and speed_gauge.has_method("update_telemetry"):
		speed_gauge.update_telemetry(
			kmh,
			_gear_label(),
			bool(truck.get("awd_enabled")),
			bool(truck.get("diff_lock_enabled"))
		)
