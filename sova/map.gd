extends Control
# Лисья тропа: листается пальцем
const Kit = preload("res://kit.gd")
const Store = preload("res://store.gd")
const Fox = preload("res://owl.gd")
var k := 1.0
var count := 30
var passed := 0
var flow := 0.0
var path := Control.new()

func _ready() -> void:
	Store.load_once()
	var view := get_viewport_rect().size
	k = view.x / 1024.0
	passed = int(Store.data.passed)
	var bg := ColorRect.new()
	bg.color = Color("2c1109")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := 20.0
	if OS.has_feature("mobile"):
		top += DisplayServer.get_display_safe_area().position.y * view.y / DisplayServer.screen_get_size().y
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(0, top + 220 * k)
	scroll.size = Vector2(view.x, view.y - scroll.position.y)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 24
	add_child(scroll)
	var height := (count * 170 + 500) * k
	path.custom_minimum_size = Vector2(view.x, height)
	path.mouse_filter = MOUSE_FILTER_PASS
	path.draw.connect(_trail)
	scroll.add_child(path)
	for i in int(height / (1300 * k)) + 1:
		_pic("left", Vector2(0, i * 1110), path)
		_pic("right", Vector2(835, i * 1300), path)
	var decor := ["shrooms", "rock", "stone"]
	for i in range(2, count, 3):
		var p := _spot(i) / k
		_pic(decor[(i / 3) % 3], Vector2(180 if p.x > 512 else 590, p.y - 50), path)
	for i in count:
		var kind := "done" if i < passed else ("cur" if i == passed else "lock")
		var center: Vector2 = {"done": Vector2(73, 90), "cur": Vector2(78, 66), "lock": Vector2(69, 58)}[kind]
		var b := TextureButton.new()
		b.texture_normal = load("res://ui/%s.png" % kind)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_SCALE
		b.size = b.texture_normal.get_size() * k
		b.position = _spot(i) - center * k
		b.pivot_offset = center * k
		b.mouse_filter = MOUSE_FILTER_PASS
		path.add_child(b)
		var number := Kit.label(str(i + 1), 56, Color("5a2a12") if kind == "lock" else Color("fff4df"))
		number.add_theme_font_size_override("font_size", int(56 * k))
		number.size = Vector2(120, 80) * k
		number.position = (center - Vector2(60, 40)) * k
		b.add_child(number)
		if i <= passed:
			b.pressed.connect(func():
				Store.data.play = i
				get_tree().change_scene_to_file("res://game.tscn"))
		if kind == "cur":
			var pulse := b.create_tween().set_loops()
			pulse.tween_property(b, "scale", Vector2.ONE * 1.12, 0.6).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(b, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
		if i % 5 == 0:
			var p := _spot(i) / k
			var board := _pic("sign", Vector2(120 if p.x > 512 else 660, p.y - 40), path)
			_caption(board, "Глава %d" % (i / 5 + 1), 34)
	if passed < count:
		var fox := Fox.new()
		var p := _spot(passed) / k
		fox.position = Vector2(p.x + (-260 if p.x > 512 else 80), p.y - 100) * k
		fox.size = Vector2(190, 190) * k
		path.add_child(fox)
	var sleeper := _pic("sleep", Vector2(20, count * 170 + 180), path)
	sleeper.pivot_offset = Vector2(sleeper.size.x / 2, sleeper.size.y)
	var breath := sleeper.create_tween().set_loops()
	breath.tween_property(sleeper, "scale", Vector2(1.01, 1.05), 1.6).set_trans(Tween.TRANS_SINE)
	breath.tween_property(sleeper, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_SINE)
	var header := _pic("header", Vector2(188, top / k + 90), self)
	_caption(header, "Лисья тропа · %d из %d" % [passed, count], 40)
	var back := Kit.button("‹ Меню", 36, Color("f59a0b"))
	back.position = Vector2(20 * k, top)
	back.size = Vector2(200, 80) * k
	back.pressed.connect(_menu)
	add_child(back)
	Kit.leaves(self, 9)
	scroll.set_deferred("scroll_vertical", maxi(int((passed * 170 - 350) * k), 0))

func _pic(file: String, at: Vector2, host: Control) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://ui/%s.png" % file)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = r.texture.get_size() * k
	r.position = at * k
	r.mouse_filter = MOUSE_FILTER_IGNORE
	host.add_child(r)
	return r

func _caption(host: Control, text: String, font_size: int) -> void:
	var l := Kit.label(text, font_size, Color("ffe9cf"))
	l.add_theme_font_size_override("font_size", int(font_size * k))
	l.size = host.size
	host.add_child(l)

func _spot(i: float) -> Vector2:
	return Vector2(512 + sin(i * 0.95) * 240, 150 + i * 170) * k

func _process(delta: float) -> void:
	flow = fmod(flow + delta * 0.6, 1.0)
	path.queue_redraw()

func _trail() -> void:
	for i in count - 1:
		var lit := i < passed
		for n in 9:
			var p := _spot(i + (n + flow) / 9.0)
			var color := Color("ffc445") if lit else Color("9a5a2a")
			path.draw_circle(p, 16 * k, Color(color, 0.22))
			path.draw_circle(p, 7 * k, color)
		var paw := _spot(i + 0.5) + Vector2(34, 0) * k
		var tint := Color("ffd27a") if lit else Color("b06a30")
		path.draw_circle(paw + Vector2(0, 8) * k, 13 * k, tint)
		for offset in [Vector2(-16, -10), Vector2(0, -16), Vector2(16, -10)]:
			path.draw_circle(paw + offset * k, 7 * k, tint)

func _menu() -> void:
	get_tree().change_scene_to_file("res://main.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_menu()
