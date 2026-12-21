extends Node3D

@export var model_path := "res://jeep.glb"
@export var auto_fit_length := false
@export var target_length_meters := 4.3
@export var model_scale := 1.0
@export var model_offset := Vector3(0.0, 0.55, 0.0)
@export var yaw_degrees := 0.0
@export var hide_imported_wheels := false
@export var hide_legacy_body_meshes := true

const LEGACY_BODY_NAMES := [
	"BodyTub",
	"BodyHood",
	"BodyGrille",
	"BodyWindshield",
	"BodyRearGlass",
	"BodyRoof",
	"BodyRearDeck",
	"BodyBullBar",
	"BodyBullBarLeft",
	"BodyBullBarRight",
	"BodyTowHook",
	"BodyTowHookLeft",
	"BodyTowHookRight"
]

var _instance: Node3D = null
var _status_banner: Label3D = null


static func attach_to_truck(truck: Node3D) -> Node3D:
	if truck == null:
		return null

	var script_res := load("res://scripts/wrangler_loader.gd") as Script
	var existing := truck.get_node_or_null("WranglerVisual") as Node3D

	if existing != null:
		if script_res != null and existing.get_script() != script_res:
			existing.set_script(script_res)
		if existing.has_method("apply_model"):
			existing.call("apply_model")
		return existing

	var loader := Node3D.new()
	loader.name = "WranglerVisual"
	if script_res != null:
		loader.set_script(script_res)
	truck.add_child(loader)
	if loader.has_method("apply_model"):
		loader.call("apply_model")
	return loader


func _ready() -> void:
	apply_model()


func apply_model() -> void:
	var parent_truck := get_parent() as Node3D
	if hide_legacy_body_meshes and parent_truck != null:
		_hide_legacy_meshes(parent_truck)

	if _instance != null and is_instance_valid(_instance):
		return

	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Failed to load PackedScene: " + model_path)
		_show_loader_warning("GLB LOAD FAIL: " + model_path)
		return

	var instance := packed.instantiate() as Node3D
	if instance == null:
		push_warning("Failed to instantiate: " + model_path)
		_show_loader_warning("GLB INST FAIL: " + model_path)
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


func _show_loader_warning(msg: String) -> void:
	if _status_banner != null and is_instance_valid(_status_banner):
		_status_banner.text = msg
		return
	var lbl := Label3D.new()
	lbl.text = msg
	lbl.position = Vector3(0.0, 2.4, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.015
	add_child(lbl)
	_status_banner = lbl


func _hide_legacy_meshes(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current == self or current == _instance:
			continue
		if _is_inside_protected_branch(current, root):
			continue

		if current is MeshInstance3D:
			var mesh_node := current as MeshInstance3D
			var lower_name := mesh_node.name.to_lower()
			var is_wheel := lower_name.contains("wheel") or lower_name.contains("tire") or lower_name.contains("tyre") or lower_name.contains("rim")
			if not is_wheel:
				mesh_node.visible = false
		elif current is Node3D and current.name in LEGACY_BODY_NAMES:
			(current as Node3D).visible = false

		for child in current.get_children():
			stack.append(child)


func _is_inside_protected_branch(node: Node, root: Node) -> bool:
	var cursor := node
	while cursor != null and cursor != root:
		if cursor == self or cursor == _instance:
			return true
		if cursor is VehicleWheel3D:
			return true
		var lower := cursor.name.to_lower()
		if lower.contains("interior") or lower.contains("cabin") or lower.contains("cockpit") or lower.contains("cam"):
			return true
		cursor = cursor.get_parent()
	return false


func _compute_local_aabb(root: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]

	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current is VisualInstance3D and not (current is Label3D):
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
