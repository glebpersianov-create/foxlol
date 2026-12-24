extends Button
# Объёмная кнопка: тень, «толщина», градиент, блик
const Kit = preload("res://kit.gd")
var top_color: Color
var tile := false
var shiny := false
var content: BoxContainer
var t := 0.0

func build(icon_name: String, title: String, sub: String, color: Color, height: int, as_tile: bool) -> void:
	top_color = color
	tile = as_tile
	custom_minimum_size.y = height
	focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	content = VBoxContainer.new() if tile else HBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 30
	content.offset_right = -30
	content.offset_bottom = -14
	content.alignment = BoxContainer.ALIGNMENT_CENTER if tile else BoxContainer.ALIGNMENT_BEGIN
	content.add_theme_constant_override("separation", 12 if tile else 34)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	var badge := PanelContainer.new()
	var circle := Kit.box(Color.WHITE, 70, 0)
	circle.set_content_margin_all(18)
	badge.add_theme_stylebox_override("panel", circle)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(Kit.Icon.new(icon_name, 96))
	content.add_child(badge)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(texts)
	for line in [[title, 50], [sub, 32]]:
		var l := Kit.label(line[0], line[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if tile else HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
		l.add_theme_constant_override("shadow_offset_y", 4)
		texts.add_child(l)
	set_meta("sub", texts.get_child(1))
	button_down.connect(func():
		Kit.tone(get_tree().root, [392.0], 0.02, -24, 32.0, 70.0)
		content.position.y += 10
		queue_redraw())
	button_up.connect(func():
		content.position.y -= 10
		queue_redraw())

func _process(delta: float) -> void:
	if shiny:
		t += delta
		queue_redraw()

func _round(r: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners := [r.position + Vector2(radius, radius), Vector2(r.end.x - radius, r.position.y + radius),
		r.end - Vector2(radius, radius), Vector2(r.position.x + radius, r.end.y - radius)]
	for c in 4:
		for i in 9:
			points.append(corners[c] + Vector2.from_angle(PI + c * PI / 2 + i * PI / 16) * radius)
	return points

func _draw() -> void:
	var down := 10.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0
	var base := Kit.box(top_color.darkened(0.42), 52, 0)
	base.shadow_color = Color(top_color.darkened(0.3), 0.35)
	base.shadow_size = 22
	base.shadow_offset = Vector2(0, 12)
	draw_style_box(base, Rect2(0, 14, size.x, size.y - 14))
	var face := Rect2(0, down, size.x, size.y - 14)
	var points := _round(face, 52)
	var colors := PackedColorArray()
	for p in points:
		var mix := clampf((p.y - face.position.y) / face.size.y * 0.7 + p.x / size.x * 0.3, 0, 1)
		colors.append(top_color.lightened(0.18).lerp(top_color.darkened(0.14), mix))
	draw_polygon(points, colors)
	draw_circle(Vector2(size.x - face.size.y * 0.42, down + face.size.y * 0.55), face.size.y * 0.36, Color(1, 1, 1, 0.09))
	draw_circle(Vector2(size.x - face.size.y * 0.8, down + face.size.y * 0.28), face.size.y * 0.16, Color(1, 1, 1, 0.09))
	draw_colored_polygon(_round(Rect2(14, down + 10, size.x - 28, face.size.y * 0.36), minf(34.0, face.size.y * 0.17)), Color(1, 1, 1, 0.14))
	if shiny:
		var x := fmod(t * 520, size.x * 2.6)
		if x < size.x - 220:
			x += 60
			draw_colored_polygon(PackedVector2Array([Vector2(x + 50, down), Vector2(x + 130, down),
				Vector2(x + 80, down + face.size.y), Vector2(x, down + face.size.y)]), Color(1, 1, 1, 0.22))
	points.append(points[0])
	draw_polyline(points, Color(1, 1, 1, 0.45), 3, true)
	if not tile and not disabled:
		var m := Vector2(size.x - 62, down + face.size.y / 2)
		draw_polyline(PackedVector2Array([m + Vector2(-10, -22), m + Vector2(14, 0), m + Vector2(-10, 22)]), Color.WHITE, 10, true)
