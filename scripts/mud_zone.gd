extends Area3D

@export var drag_per_second := 2.4
@export var angular_drag_per_second := 1.6
@export var diff_lock_assist := 0.35

var _active_trucks: Array[VehicleBody3D] = []


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is VehicleBody3D and not _active_trucks.has(body):
		_active_trucks.append(body as VehicleBody3D)


func _on_body_exited(body: Node) -> void:
	if body is VehicleBody3D:
		_active_trucks.erase(body as VehicleBody3D)


func _physics_process(delta: float) -> void:
	for truck in _active_trucks:
		if not is_instance_valid(truck):
			continue

		var resistance := drag_per_second
		if truck.get("awd_enabled"):
			resistance *= 0.75
		if truck.get("diff_lock_enabled"):
			resistance *= (1.0 - diff_lock_assist)

		var damping := clampf(1.0 - (resistance * delta), 0.1, 1.0)
		truck.linear_velocity *= damping
		truck.angular_velocity *= clampf(1.0 - (angular_drag_per_second * delta), 0.1, 1.0)
