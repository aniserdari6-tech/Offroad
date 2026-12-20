extends Node3D

@export var model_path := "res://assets/vehicles/wrangler.glb"
@export var model_scale := 1.0
@export var model_offset := Vector3(0.0, 0.35, 0.0)
@export var yaw_degrees := 180.0


func _ready() -> void:
	if not ResourceLoader.exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return

	var instance := packed.instantiate() as Node3D
	if instance == null:
		return

	instance.position = model_offset
	instance.rotation_degrees = Vector3(0.0, yaw_degrees, 0.0)
	instance.scale = Vector3.ONE * model_scale
	add_child(instance)
