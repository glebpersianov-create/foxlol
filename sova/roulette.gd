extends Control
const Kit = preload("res://kit.gd")
const Store = preload("res://store.gd")
signal closed
const WAIT := 3 * 3600
# [подпись, монеты, подсказки, шанс %]
const PRIZES := [["5", 5, 0, 28], ["10", 10, 0, 22], ["20", 20, 0, 16], ["50", 50, 0, 8], ["100", 100, 0, 6], ["1 П", 0, 1, 12], ["2 П", 0, 2, 6], ["3 П", 0, 3, 2]]
var wheel := Control.new()
var spin := Kit.button("Крутить", 48, Color("f26a1b"))
var info := Kit.label("", 40, Color("ffe9cf"))
var busy := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color(0.1, 0.04, 0.02, 0.96)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(veil)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 60)
	box.add_theme_constant_override("separation", 24)
	add_child(box)
	box.add_child(Kit.label("Лисья рулетка  ▼", 60, Color("ffe7a3")))
	var holder := CenterContainer.new()
	box.add_child(holder)
	wheel.custom_minimum_size = Vector2(700, 700)
	wheel.pivot_offset = Vector2(350, 350)
	wheel.draw.connect(_wheel)
	holder.add_child(wheel)
	box.add_child(info)
	var table := "Шансы: монеты 5 — 28%, 10 — 22%, 20 — 16%, 50 — 8%, 100 — 6%.\nПодсказки (П): 1 — 12%, 2 — 6%, 3 — 2%."
	var help := Kit.label(table, 30, Color("d3ab94"))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	spin.custom_minimum_size.y = 140
	spin.pressed.connect(_spin)
	box.add_child(spin)
	var close := Kit.button("Закрыть", 40, Color("543020"))
	close.pressed.connect(func():
		if not busy:
			closed.emit()
			queue_free())
	box.add_child(close)

func _left() -> int:
	return clampi(int(Store.data.spin_at) + WAIT - int(Time.get_unix_time_from_system()), 0, WAIT)

func _process(_d: float) -> void:
	var s := _left()
	spin.disabled = busy or s > 0
	if not busy and s > 0:
		spin.text = "Через %02d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]
	elif not busy:
		spin.text = "Крутить"

func _wheel() -> void:
	var c := Vector2(350, 350)
	var from := 0.0
	for i in PRIZES.size():
		var span: float = TAU * PRIZES[i][3] / 100.0
		var pts := PackedVector2Array([c])
		for n in 13:
			pts.append(c + Vector2.from_angle(from + span * n / 12.0 - PI / 2) * 340)
		wheel.draw_colored_polygon(pts, Color("e8641c") if i % 2 == 0 else Color("8a3b12"))
		wheel.draw_set_transform(c, from + span / 2 - PI / 2)
		wheel.draw_string(get_theme_default_font(), Vector2(230, 12), PRIZES[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
		wheel.draw_set_transform(Vector2.ZERO)
		from += span

func _spin() -> void:
	if busy or _left() > 0:
		return
	busy = true
	var roll := randi() % 100
	var sum := 0
	var prize: Array = PRIZES[0]
	for p in PRIZES:
		sum += p[3]
		if roll < sum:
			prize = p
			break
	# приз сохраняется сразу, чтобы не пропал при выходе
	Store.data.spin_at = int(Time.get_unix_time_from_system())
	Store.data.coins += prize[1]
	Store.data.hints += prize[2]
	Store.save()
	info.text = ""
	var angle: float = TAU * (sum - prize[3] / 2.0) / 100.0
	wheel.rotation = fmod(wheel.rotation, TAU)
	var t := create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(wheel, "rotation", TAU * 6 - angle, 4.0)
	await t.finished
	info.text = "Выпало: +%d %s" % [prize[1] + prize[2], "монет" if prize[1] else "подсказ."]
	Kit.jingle(get_tree().root)
	Kit.sparks(self, wheel.global_position + Vector2(350, 100), Color("ffd75e"), 50)
	busy = false
