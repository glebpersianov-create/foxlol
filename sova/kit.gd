extends RefCounted
const Store = preload("res://store.gd")
const Icon = preload("res://icon.gd")
# Стили, синтезированные звуки и частицы

static func box(color: Color, radius := 22, depth := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_width_bottom = depth
	s.border_color = color.darkened(0.14 if color.get_luminance() > 0.8 else 0.28)
	return s

static func label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * Store.data.scale))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, size: int, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(size * Store.data.scale))
	var ink := Color("26324a") if color.get_luminance() > 0.5 else Color.WHITE
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(n, ink)
	for state in ["normal", "hover"]:
		b.add_theme_stylebox_override(state, box(color))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.15), 22, 2))
	b.button_down.connect(func():
		tone(b.get_tree().root, [392.0], 0.03, -18, 28.0, 60.0)
		b.pivot_offset = b.size / 2
		b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.9, 0.06))
	b.button_up.connect(func():
		b.create_tween().set_trans(Tween.TRANS_BACK).tween_property(b, "scale", Vector2.ONE, 0.18))
	return b

static func tone(host: Node, notes: Array, step := 0.08, volume := -14.0, decay := 14.0, attack := 50.0) -> void:
	if not Store.data.sound:
		return
	var rate := 22050
	var count := int(rate * (step * notes.size() + maxf(0.2, 5.0 / decay)))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var v := 0.0
		for n in notes.size():
			var local: float = t - n * step
			if local >= 0.0:
				v += sin(TAU * notes[n] * local) * exp(-local * decay) * minf(local * attack, 1.0)
		v *= clampf((count - i) / (count * 0.4), 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v * 0.4, -1.0, 1.0) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	var p := AudioStreamPlayer.new()
	p.stream = wav
	p.volume_db = minf(volume, -18.0)
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

static func sparks(host: Node, pos: Vector2, color := Color("ffd75e"), amount := 24) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.8
	p.spread = 180.0
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 520.0
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 14.0
	p.color = color
	host.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

static func jingle(host: Node) -> void:
	if Time.get_ticks_msec() - int(host.get_meta("jingle", -2000)) < 1200:
		return
	host.set_meta("jingle", Time.get_ticks_msec())
	tone(host, [392.0, 494.0, 587.0, 784.0], 0.12, -20, 6.0, 30.0)

static func background(host: Control) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("241109"), Color("4a1f0c")] if Store.data.dark else [Color("fff6ea"), Color("ffd3a1")])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bg)

static func safe(host: Control, root: Control) -> void:
	var top := 30.0
	var bottom := 20.0
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.screen_get_size())
		var area := DisplayServer.get_display_safe_area()
		var scale_y := host.get_viewport_rect().size.y / screen.y
		top += area.position.y * scale_y
		bottom += (screen.y - area.end.y) * scale_y
	root.offset_top = top
	root.offset_bottom = -bottom
	root.offset_left = 24
	root.offset_right = -24

static func sheet(host: Control, title: String) -> VBoxContainer:
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.6)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(veil)
	var panel := PanelContainer.new()
	var style := box(Store.col("card"), 50, 0)
	style.set_content_margin_all(60)
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	veil.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 30)
	panel.add_child(list)
	list.add_child(label(title, 60, Store.col("text")))
	var close := button("Закрыть", 40, Store.col("key"))
	close.custom_minimum_size.y = 110
	close.pressed.connect(veil.queue_free)
	list.add_child(close)
	list.move_child.call_deferred(close, -1)
	veil.modulate.a = 0
	veil.create_tween().tween_property(veil, "modulate:a", 1.0, 0.25)
	return list

static func settings(host: Control, with_theme: bool) -> void:
	var list := sheet(host, "Настройки")
	var names := {"sound": "Звук", "vibro": "Вибрация"}
	if with_theme:
		names["dark"] = "Тёмная тема"
	var sizes := {1.0: "обычный", 1.15: "крупный", 1.3: "очень крупный"}
	var zoom := button("Размер: " + sizes.get(float(Store.data.scale), "обычный"), 46, Color("c2410c"))
	zoom.custom_minimum_size.y = 130
	zoom.pressed.connect(func():
		var order: Array = sizes.keys()
		Store.data.scale = order[(order.find(float(Store.data.scale)) + 1) % order.size()]
		Store.save()
		host.get_tree().reload_current_scene())
	list.add_child(zoom)
	var again := button("Показать обучение", 46, Store.col("key"))
	again.custom_minimum_size.y = 130
	again.pressed.connect(func():
		Store.data.seen_menu = false
		Store.data.seen_game = false
		Store.save()
		host.get_tree().reload_current_scene())
	list.add_child(again)
	for key in names:
		var b := button("", 46, Color("f26a1b"))
		b.custom_minimum_size.y = 130
		var show_state := func(): b.text = names[key] + (": вкл" if Store.data[key] else ": выкл")
		show_state.call()
		b.pressed.connect(func():
			Store.data[key] = not Store.data[key]
			Store.save()
			show_state.call()
			if key == "dark":
				host.get_tree().reload_current_scene())
		list.add_child(b)

static func coin_pill(amount: Label) -> PanelContainer:
	var pill := PanelContainer.new()
	var style := box(Store.col("card"), 60, 6)
	style.content_margin_left = 16
	style.content_margin_right = 34
	style.content_margin_top = 10
	style.content_margin_bottom = 14
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	pill.add_child(row)
	row.add_child(Icon.new("coin", 70))
	row.add_child(amount)
	return pill

static func card(icon: String, title: String, sub: String, color: Color, height: int, tile := false) -> Button:
	var b: Button = load("res://fancy.gd").new()
	b.build(icon, title, sub, color, height, tile)
	return b

static func tour(host: Control, flag: String, steps: Array) -> void:
	if Store.data[flag]:
		return
	Store.data[flag] = true
	Store.save()
	var guide: Control = load("res://tour.gd").new()
	guide.steps = steps
	host.add_child(guide)

static func leaves(host: Control, count := 12) -> void:
	var view := host.get_viewport_rect().size
	for i in count:
		var leaf := Polygon2D.new()
		leaf.polygon = PackedVector2Array([Vector2(0, -18), Vector2(11, -5), Vector2(8, 10), Vector2(0, 18), Vector2(-8, 10), Vector2(-11, -5)])
		leaf.color = [Color("e8641c"), Color("f2a11c"), Color("c2410c")][i % 3]
		leaf.modulate.a = 0.75
		var x := randf() * view.x
		leaf.position = Vector2(x, -60)
		host.add_child(leaf)
		var time := randf_range(7.0, 12.0)
		var t := leaf.create_tween().set_loops()
		t.tween_interval(randf() * 6.0)
		t.tween_property(leaf, "position", Vector2(x + randf_range(-200, 200), view.y + 60), time).from(Vector2(x, -60))
		t.parallel().tween_property(leaf, "rotation", randf_range(-9, 9), time).from(0.0)
