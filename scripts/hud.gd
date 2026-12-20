extends CanvasLayer

@export var truck_path: NodePath = NodePath("../Truck")

@onready var status_label: Label = get_node_or_null("TopBar/StatusLabel")
@onready var zone_label: Label = get_node_or_null("TopBar/ZoneLabel")
@onready var awd_btn: Button = get_node_or_null("TopBar/AwdButton")
@onready var diff_btn: Button = get_node_or_null("TopBar/DiffLockButton")
@onready var cam_btn: Button = get_node_or_null("TopBar/CamViewButton")
@onready var reset_btn: Button = get_node_or_null("TopBar/ResetButton")
@onready var gear_down_btn: Button = get_node_or_null("TopBar/GearDownButton")
@onready var gear_up_btn: Button = get_node_or_null("TopBar/GearUpButton")

var _truck: Node = null

const ZONE_WAYPOINTS := [
	{"name": "HILL RIDGE", "pos": Vector3(0.0, 0.0, -10.0)},
	{"name": "MUD BOG", "pos": Vector3(-28.0, 0.0, -46.0)},
	{"name": "ROCK CANYON", "pos": Vector3(34.0, 0.0, -55.0)},
	{"name": "SAND DUNES", "pos": Vector3(0.0, 0.0, -135.0)}
]


func _ready() -> void:
	_truck = get_node_or_null(truck_path)
	if _truck == null:
		_truck = get_tree().current_scene.find_child("Truck", true, false)

	_connect_button(cam_btn, Callable(self, "_on_cam_pressed"))
	_connect_button(reset_btn, Callable(self, "_on_reset_pressed"))
	_connect_button(awd_btn, Callable(self, "_on_awd_pressed"))
	_connect_button(diff_btn, Callable(self, "_on_diff_pressed"))
	_connect_button(gear_down_btn, Callable(self, "_on_gear_delta").bind(-1))
	_connect_button(gear_up_btn, Callable(self, "_on_gear_delta").bind(1))

	if _truck and _truck.has_signal("state_changed"):
		if not _truck.state_changed.is_connected(_refresh_button_states):
			_truck.state_changed.connect(_refresh_button_states)
	_refresh_button_states()


func _connect_button(btn: Button, cb: Callable) -> void:
	if btn == null:
		return
	btn.disabled = false
	if not btn.pressed.is_connected(cb):
		btn.pressed.connect(cb)


func _on_cam_pressed() -> void:
	if _truck and _truck.has_method("toggle_camera"):
		_truck.call("toggle_camera")


func _on_reset_pressed() -> void:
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

	if status_label:
		status_label.text = "%d KM/H | G:%s | CAM:%s | AWD:%s | DIFF:%s" % [
			int(roundf(kmh)),
			gear_txt,
			cam_txt,
			"ON" if awd_on else "OFF",
			"ON" if diff_on else "OFF"
		]
		if zone_label:
			zone_label.text = nearest
		elif nearest != "":
			status_label.text += " | %s" % nearest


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

	if awd_btn:
		awd_btn.modulate = Color(0.75, 1.0, 0.75, 1.0) if awd_on else Color(1.0, 1.0, 1.0, 0.75)
	if diff_btn:
		diff_btn.modulate = Color(1.0, 0.85, 0.55, 1.0) if diff_on else Color(1.0, 1.0, 1.0, 0.75)
