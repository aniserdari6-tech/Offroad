extends Control

var speed_kmh := 0.0
var gear_text := "1"
var awd_on := true
var diff_on := false


func update_telemetry(kmh: float, g_text: String, awd: bool, diff: bool) -> void:
	speed_kmh = maxf(kmh, 0.0)
	gear_text = g_text
	awd_on = awd
	diff_on = diff
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.56)
	var radius := minf(size.x, size.y) * 0.38

	var start_deg := 135.0
	var sweep_deg := 270.0
	draw_arc(center, radius, deg_to_rad(start_deg), deg_to_rad(start_deg + sweep_deg), 48, Color(0.24, 0.27, 0.32, 1.0), 8.0)

	var ratio := clampf(speed_kmh / 140.0, 0.0, 1.0)
	var needle_deg := start_deg + (sweep_deg * ratio)
	var needle_rad := deg_to_rad(needle_deg)
	var tip := center + Vector2(cos(needle_rad), sin(needle_rad)) * (radius * 0.85)
	draw_line(center, tip, Color(0.95, 0.32, 0.15, 1.0), 4.0)
	draw_circle(center, 6.0, Color(0.9, 0.92, 0.95, 1.0))

	var font := ThemeDB.fallback_font
	var speed_str := "%d KM/H" % int(round(speed_kmh))
	draw_string(font, Vector2(18.0, 32.0), speed_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.96, 0.98, 1.0))

	var mode_str := "G:%s  AWD:%s  DIFF:%s" % [gear_text, "ON" if awd_on else "OFF", "ON" if diff_on else "OFF"]
	draw_string(font, Vector2(16.0, size.y - 10.0), mode_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.82, 0.86, 0.9, 1.0))
