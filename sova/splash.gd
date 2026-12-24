extends Control
# Спокойная заставка: картинка студии мягко проявляется на тёмном фоне
var leaving := false

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.0, 0.03)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var art := TextureRect.new()
	art.texture = load("res://splash.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	art.set_anchors_preset(PRESET_FULL_RECT)
	art.modulate.a = 0
	add_child(art)
	art.pivot_offset = get_viewport_rect().size / 2
	art.scale = Vector2.ONE * 1.06
	var t := create_tween()
	t.tween_property(art, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(art, "scale", Vector2.ONE, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(_leave)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_leave()

func _leave() -> void:
	if leaving:
		return
	leaving = true
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(get_tree().change_scene_to_file.bind("res://main.tscn"))
