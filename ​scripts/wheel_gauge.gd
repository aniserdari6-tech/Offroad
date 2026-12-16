extends Control

var wheel_angle_rad := 0.0


func set_wheel_angle(rad: float) -> void:
	if not is_equal_approx(wheel_angle_rad, rad):
		wheel_angle_rad = rad
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.40

	# Outer rim
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.22, 0.24, 0.28, 1.0), 10.0)

	# Rotating spokes and top marker
	var cos_a := cos(wheel_angle_rad)
	var sin_a := sin(wheel_angle_rad)

	var rot_vec := func(v: Vector2) -> Vector2:
		return center + Vector2(v.x * cos_a - v.y * sin_a, v.x * sin_a + v.y * cos_a)

	# Left, right, and bottom spokes
	draw_line(rot_vec.call(Vector2(-radius * 0.9, 0.0)), rot_vec.call(Vector2(radius * 0.9, 0.0)), Color(0.35, 0.38, 0.44, 1.0), 6.0)
	draw_line(center, rot_vec.call(Vector2(0.0, radius * 0.9)), Color(0.35, 0.38, 0.44, 1.0), 6.0)

	# Center hub
	draw_circle(center, radius * 0.24, Color(0.14, 0.16, 0.19, 1.0))

	# Top center alignment stripe
	draw_line(rot_vec.call(Vector2(0.0, -radius * 0.72)), rot_vec.call(Vector2(0.0, -radius * 1.05)), Color(0.95, 0.45, 0.12, 1.0), 5.0)
