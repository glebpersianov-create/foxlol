extends Control
# Обучение: подсвечивает кнопку и объясняет её
const Kit = preload("res://kit.gd")
const Store = preload("res://store.gd")

var steps: Array
var index := 0
var hole := Rect2()
var panel := PanelContainer.new()
var info: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var style := Kit.box(Store.col("card"), 40, 0)
	style.set_content_margin_all(40)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 26)
	panel.add_child(list)
	info = Kit.label("", 44, Store.col("text"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.x = 920
	list.add_child(info)
	for item in [["Дальше", _next], ["Пропустить", queue_free]]:
		var b := Kit.button(item[0], 42, Color("f26a1b") if item[0] == "Дальше" else Store.col("key"))
		b.custom_minimum_size.y = 110
		b.pressed.connect(item[1])
		list.add_child(b)
	_show_step()

func _next() -> void:
	index += 1
	if index >= steps.size():
		queue_free()
	else:
		_show_step()

func _show_step() -> void:
	var target: Control = steps[index][0]
	info.text = steps[index][1]
	panel.modulate.a = 0
	await get_tree().process_frame
	await get_tree().process_frame
	hole = target.get_global_rect().grow(12)
	panel.reset_size()
	var below := hole.end.y + 30
	var y := below if below + panel.size.y < size.y else hole.position.y - panel.size.y - 30
	panel.position = Vector2((size.x - panel.size.x) / 2, clampf(y, 40, size.y - panel.size.y - 40))
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.25)
	queue_redraw()

func _draw() -> void:
	var dim := Color(0, 0, 0, 0.65)
	draw_rect(Rect2(0, 0, size.x, hole.position.y), dim)
	draw_rect(Rect2(0, hole.end.y, size.x, size.y - hole.end.y), dim)
	draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), dim)
	draw_rect(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y), dim)
	draw_rect(hole, Color("ffc445"), false, 8)
