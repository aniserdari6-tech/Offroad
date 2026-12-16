extends Area3D

@export var drag_force_strength := 950.0
@export var awd_reduction := 0.25
@export var diff_lock_reduction := 0.35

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


func _physics_process(_delta: float) -> void:
	for truck in _active_trucks:
		if not is_instance_valid(truck):
			continue

		var speed := truck.linear_velocity.length()
		if speed < 0.15:
			continue

		var mult := 1.0
		if truck.get("awd_enabled"):
			mult -= awd_reduction
		if truck.get("diff_lock_enabled"):
			mult -= diff_lock_reduction

		var resist := (drag_force_strength * maxf(mult, 0.25)) * minf(speed, 8.0)
		truck.apply_central_force(-truck.linear_velocity.normalized() * resist)
