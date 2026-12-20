extends Node3D

@export var model_path := "res://jeep.glb"
@export var auto_fit_length := true
@export var target_length_meters := 4.3
@export var model_scale := 1.0
@export var model_offset := Vector3(0.0, 0.35, 0.0)
@export var yaw_degrees := 180.0
@export var hide_imported_wheels := false

var _instance: Node3D = null


func _ready() -> void:
	if not ResourceLoader.exists(model_path):
		push_warning("Missing GLB at: " + model_path)
		return

	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Failed to load PackedScene: " + model_path)
		return

	var instance := packed.instantiate() as Node3D
	if instance == null:
		return

	_instance = instance
	add_child(instance)

	instance.position = Vector3.ZERO
	instance.rotation = Vector3.ZERO
	instance.scale = Vector3.ONE

	var final_scale := model_scale
	if auto_fit_length:
		var bounds := _compute_local_aabb(instance)
		var longest_xz := maxf(bounds.size.x, bounds.size.z)
		if longest_xz > 0.001:
			final_scale = (target_length_meters / longest_xz) * model_scale

	instance.scale = Vector3.ONE * final_scale
	instance.rotation_degrees = Vector3(0.0, yaw_degrees, 0.0)
	instance.position = model_offset

	if hide_imported_wheels:
		_hide_wheel_meshes(instance)


func _compute_local_aabb(root: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]

	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current is VisualInstance3D:
			var vis := current as VisualInstance3D
			var local_aabb := vis.get_aabb()
			if local_aabb.size.length_squared() > 0.0001:
				var xform := root.global_transform.affine_inverse() * vis.global_transform
				var transformed := _transform_aabb(xform, local_aabb)
				if not has_any:
					combined = transformed
					has_any = true
				else:
					combined = combined.merge(transformed)

		for child in current.get_children():
			stack.append(child)

	return combined if has_any else AABB(Vector3.ZERO, Vector3.ONE)


func _transform_aabb(xform: Transform3D, aabb: AABB) -> AABB:
	var min_pt := xform * aabb.position
	var max_pt := min_pt
	var corners := [
		Vector3(aabb.size.x, 0.0, 0.0),
		Vector3(0.0, aabb.size.y, 0.0),
		Vector3(0.0, 0.0, aabb.size.z),
		Vector3(aabb.size.x, aabb.size.y, 0.0),
		Vector3(aabb.size.x, 0.0, aabb.size.z),
		Vector3(0.0, aabb.size.y, aabb.size.z),
		aabb.size
	]
	for offset in corners:
		var pt := xform * (aabb.position + offset)
		min_pt = min_pt.min(pt)
		max_pt = max_pt.max(pt)
	return AABB(min_pt, max_pt - min_pt)


func _hide_wheel_meshes(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		var n := current.name.to_lower()
		if current is Node3D and (n.contains("wheel") or n.contains("tire") or n.contains("tyre") or n.contains("rim")):
			(current as Node3D).visible = false
		for child in current.get_children():
			stack.append(child)
