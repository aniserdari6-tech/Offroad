extends CanvasLayer

@export var truck_path: NodePath

@onready var status_label: Label = $StatusLabel
@onready var btn_camera: Button = $BtnCamera
@onready var btn_awd: Button = $BtnAWD
@onready var btn_diff_lock: Button = $BtnDiffLock
@onready var btn_gear_down: Button = $BtnGearDown
@onready var btn_gear_up: Button = $BtnGearUp
@onready var btn_steer_left: Button = $BtnSteerLeft
@onready var btn_steer_right: Button = $BtnSteerRight
@onready var btn_brake: Button = $BtnBrake
@onready var btn_gas: Button = $BtnGas

var truck: Node = null
var steer_left_held := false
var steer_right_held := false
var gas_held := false
var brake_held := false


func _ready() -> void:
	if not truck_path.is_empty():
		truck = get_node(truck_path)
		if truck and truck.has_signal("state_changed"):
			truck.state_changed.connect(_refresh_status)

	btn_camera.pressed.connect(_on_camera_pressed)
	btn_awd.pressed.connect(_on_awd_pressed)
	btn_diff_lock.pressed.connect(_on_diff_lock_pressed)
	btn_gear_down.pressed.connect(_on_gear_down_pressed)
	btn_gear_up.pressed.connect(_on_gear_up_pressed)

	btn_steer_left.button_down.connect(func() -> void: steer_left_held = true)
	btn_steer_left.button_up.connect(func() -> void: steer_left_held = false)

	btn_steer_right.button_down.connect(func() -> void: steer_right_held = true)
	btn_steer_right.button_up.connect(func() -> void: steer_right_held = false)

	btn_gas.button_down.connect(func() -> void: gas_held = true)
	btn_gas.button_up.connect(func() -> void: gas_held = false)

	btn_brake.button_down.connect(func() -> void: brake_held = true)
	btn_brake.button_up.connect(func() -> void: brake_held = false)

	_refresh_status()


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


func _on_camera_pressed() -> void:
	if truck and truck.has_method("toggle_camera"):
		truck.toggle_camera()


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


func _refresh_status() -> void:
	if truck == null:
		return
	var cam_name := "INTERIOR" if truck.get("use_cockpit") else "EXTERIOR"
	var gear_val: int = int(truck.get("gear"))
	var gear_text := "R" if gear_val == -1 else ("N" if gear_val == 0 else str(gear_val))
	var awd_text := "ON" if truck.get("awd_enabled") else "OFF"
	var diff_text := "ON" if truck.get("diff_lock_enabled") else "OFF"
	status_label.text = "CAM: %s | GEAR: %s | AWD: %s | DIFF: %s" % [cam_name, gear_text, awd_text, diff_text]
