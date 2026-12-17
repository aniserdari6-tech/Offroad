extends Area3D

@export var drag_force_strength := 850.0
@export var max_mud_speed := 7.5


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is VehicleBody3D:
			var veh := body as VehicleBody3D
			var speed := veh.linear_velocity.length()
			if speed > 0.2:
				var drag_dir := -veh.linear_velocity.normalized()
				var diff_factor := 0.55 if veh.get("diff_lock_enabled") else 1.0
				veh.apply_central_force(drag_dir * drag_force_strength * diff_factor)
				if speed > max_mud_speed:
					veh.linear_velocity = veh.linear_velocity.normalized() * max_mud_speed


func _on_body_entered(body: Node) -> void:
	if body is VehicleBody3D:
		pass


func _on_body_exited(body: Node) -> void:
	if body is VehicleBody3D:
		pass
