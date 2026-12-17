extends CanvasLayer

@export var truck_path: NodePath

@onready var status_label: Label = get_node_or_null("TopBar/StatusLabel")
@onready var zone_label: Label = get_node_or_null("TopBar/ZoneLabel")
@onready var awd_btn: Button = get_node_or_null("TopBar/AwdButton")
@onready var diff_btn: Button = get_node_or_null("TopBar/DiffLockButton")

var _truck: Node = null

const ZONE_WAYPOINTS := [
	{"name": "HILL RIDGE", "pos": Vector3(0.0, 0.0, -10.0)},
	{"name": "MUD BOG", "pos": Vector3(-28.0, 0.0, -46.0)},
	{"name": "ROCK CANYON", "pos": Vector3(34.0, 0.0, -55.0)},
	{"name": "SAND DUNES", "pos": Vector3(0.0, 0.0, -135.0)}
]


func _ready() -> void:
	if truck_path != NodePath(""):
		_truck = get_node_or_null(truck_path)
	if _truck and _truck.has_signal("state_changed"):
		_truck.state_changed.connect(_refresh_button_states)
	_refresh_button_states()


func _process(_delta: float) -> void:
	if _truck == null:
		return

	var kmh := 0.0
	if _truck.has_method("get_speed_kmh"):
		kmh = float(_truck.call("get_speed_kmh"))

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
	elif status_label:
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
