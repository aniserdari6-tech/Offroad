extends CanvasLayer

@export var truck_path: NodePath = NodePath("../Truck")

var _truck: Node = null
var _status_label: Label = null
var _zone_label: Label = null
var _awd_btn: Button = null
var _diff_btn: Button = null

var _throttle := 0.0
var _steer := 0.0
var _gas_held := false
var _brake_held := false
var _left_held := false
var _right_held := false

var _orbit_touch_index := -1
var _last_orbit_pos := Vector2.ZERO
var _button_rects: Array[Rect2] = []

const ZONE_WAYPOINTS := [
	{"name": "HILL RIDGE", "pos": Vector3(0.0, 0.0, -10.0)},
	{"name": "MUD BOG", "pos": Vector3(-28.0, 0.0, -46.0)},
	{"name": "ROCK CANYON", "pos": Vector3(34.0, 0.0, -55.0)},
	{"name": "SAND DUNES", "pos": Vector3(0.0, 0.0, -135.0)},
	{"name": "SPEED FLAT", "pos": Vector3(0.0, 0.0, -185.0)},
	{"name": "TIMBER TRAIL", "pos": Vector3(-115.0, 0.0, -110.0)},
	{"name": "QUARRY MESA", "pos": Vector3(115.0, 0.0, -115.0)},
	{"name": "MUD BASIN", "pos": Vector3(-110.0, 0.0, 85.0)}
]


func _ready() -> void:
	mouse_filter_ignore_tree(self)

	_truck = get_node_or_null(truck_path)
	if _truck == null and get_tree().current_scene:
		_truck = get_tree().current_scene.find_child("Truck", true, false)

	_button_rects.clear()
	_scan_controls(self)

	if _truck and _truck.has_signal("state_changed"):
		if not _truck.state_changed.is_connected(_refresh_button_states):
			_truck.state_changed.connect(_refresh_button_states)
	_refresh_button_states()


func _unhandled_input(event: InputEvent) -> void:
	if _truck == null or not _truck.has_method("add_camera_look"):
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _orbit_touch_index == -1 and not _is_point_on_button(touch.position):
				_orbit_touch_index = touch.index
				_last_orbit_pos = touch.position
		elif touch.index == _orbit_touch_index:
			_orbit_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _orbit_touch_index:
			var delta := drag.position - _last_orbit_pos
			_last_orbit_pos = drag.position
			_truck.call("add_camera_look", delta)


func _is_point_on_button(pt: Vector2) -> bool:
	for rect in _button_rects:
		if rect.has_point(pt):
			return true
	return false


func mouse_filter_ignore_tree(node: Node) -> void:
	for child in node.get_children():
		if child is Control and not (child is BaseButton):
			var ctrl := child as Control
			if ctrl.size.x > 600 and ctrl.size.y > 300:
				ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_filter_ignore_tree(child)


func _scan_controls(node: Node) -> void:
	for child in node.get_children():
		if child is Label:
			var lbl := child as Label
			if lbl.name.to_lower().contains("zone"):
				_zone_label = lbl
			elif _status_label == null:
				_status_label = lbl
		elif child is BaseButton:
			var btn := child as Button
			btn.disabled = false
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
			_button_rects.append(btn.get_global_rect())
			_bind_button(btn)
		_scan_controls(child)


func _bind_button(btn: Button) -> void:
	var key := (btn.name + " " + btn.text).to_lower()

	if key.contains("cam"):
		_connect_pressed(btn, Callable(self, "_on_cam_pressed"))
	elif key.contains("reset"):
		_connect_pressed(btn, Callable(self, "_on_reset_pressed"))
	elif key.contains("awd"):
		_awd_btn = btn
		_connect_pressed(btn, Callable(self, "_on_awd_pressed"))
	elif key.contains("diff"):
		_diff_btn = btn
		_connect_pressed(btn, Callable(self, "_on_diff_pressed"))
	elif key.contains("g+") or key.contains("gearup") or key.contains("gear_up"):
		_connect_pressed(btn, Callable(self, "_on_gear_delta").bind(1))
	elif key.contains("g-") or key.contains("geardown") or key.contains("gear_down"):
		_connect_pressed(btn, Callable(self, "_on_gear_delta").bind(-1))
	elif key.contains("gas") or key.contains("throttle"):
		_connect_hold(btn, "gas")
	elif key.contains("brake") or key.contains("rev"):
		_connect_hold(btn, "brake")
	elif key.contains("left"):
		_connect_hold(btn, "left")
	elif key.contains("right"):
		_connect_hold(btn, "right")


func _connect_pressed(btn: Button, cb: Callable) -> void:
	if not btn.pressed.is_connected(cb):
		btn.pressed.connect(cb)


func _connect_hold(btn: Button, action: String) -> void:
	var down_cb := Callable(self, "_on_hold_changed").bind(action, true)
	var up_cb := Callable(self, "_on_hold_changed").bind(action, false)
	if not btn.button_down.is_connected(down_cb):
		btn.button_down.connect(down_cb)
	if not btn.button_up.is_connected(up_cb):
		btn.button_up.connect(up_cb)


func _on_hold_changed(action: String, pressed: bool) -> void:
	match action:
		"gas":
			_gas_held = pressed
		"brake":
			_brake_held = pressed
		"left":
			_left_held = pressed
		"right":
			_right_held = pressed

	_throttle = (1.0 if _gas_held else 0.0) - (1.0 if _brake_held else 0.0)
	_steer = (1.0 if _left_held else 0.0) - (1.0 if _right_held else 0.0)

	if _truck and _truck.has_method("set_controls"):
		_truck.call("set_controls", _throttle, _steer)


func _on_cam_pressed() -> void:
	if _truck and _truck.has_method("toggle_camera"):
		_truck.call("toggle_camera")


func _on_reset_pressed() -> void:
	_gas_held = false
	_brake_held = false
	_left_held = false
	_right_held = false
	_throttle = 0.0
	_steer = 0.0
	if _truck and _truck.has_method("reset_truck"):
		_truck.call("reset_truck")


func _on_awd_pressed() -> void:
	if _truck and _truck.has_method("toggle_awd"):
		_truck.call("toggle_awd")


func _on_diff_pressed() -> void:
	if _truck and _truck.has_method("toggle_diff_lock"):
		_truck.call("toggle_diff_lock")


func _on_gear_delta(delta_gear: int) -> void:
	if _truck and _truck.has_method("shift_gear"):
		_truck.call("shift_gear", delta_gear)


func _process(_delta: float) -> void:
	if _truck == null:
		return

	var kmh := float(_truck.call("get_speed_kmh")) if _truck.has_method("get_speed_kmh") else 0.0
	var cam_txt := "INTERIOR" if bool(_truck.get("use_cockpit")) else "EXTERIOR"
	var gear_val := int(_truck.get("gear"))
	var gear_txt := "R" if gear_val == -1 else ("N" if gear_val == 0 else str(gear_val))
	var awd_on := bool(_truck.get("awd_enabled"))
	var diff_on := bool(_truck.get("diff_lock_enabled"))
	var nearest := _get_nearest_zone_text()

	if _status_label:
		_status_label.text = "%d KM/H | G:%s | CAM:%s | AWD:%s | DIFF:%s" % [
			int(roundf(kmh)),
			gear_txt,
			cam_txt,
			"ON" if awd_on else "OFF",
			"ON" if diff_on else "OFF"
		]
		if _zone_label:
			_zone_label.text = nearest
		elif nearest != "":
			_status_label.text += " | %s" % nearest


func _get_nearest_zone_text() -> String:
	if not (_truck is Node3D):
		return ""
	var t_pos := (_truck as Node3D).global_position
	var best_name := ""
	var best_dist := INF

	for z in ZONE_WAYPOINTS:
		var z_pos: Vector3 = z["pos"]
		var d := Vector2(t_pos.x - z_pos.x, t_pos.z - z_pos.z).length()
		if d < best_dist:
			best_dist = d
			best_name = String(z["name"])

	return "%s (%dm)" % [best_name, int(roundf(best_dist))]


func _refresh_button_states() -> void:
	if _truck == null:
		return
	var awd_on := bool(_truck.get("awd_enabled"))
	var diff_on := bool(_truck.get("diff_lock_enabled"))

	if _awd_btn:
		_awd_btn.modulate = Color(0.75, 1.0, 0.75, 1.0) if awd_on else Color(1.0, 1.0, 1.0, 0.75)
	if _diff_btn:
		_diff_btn.modulate = Color(1.0, 0.85, 0.55, 1.0) if diff_on else Color(1.0, 1.0, 1.0, 0.75)
