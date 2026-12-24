extends Control
const Store = preload("res://store.gd")
const Icon = preload("res://icon.gd")
const Kit = preload("res://kit.gd")
const Cell = preload("res://cell.gd")
const Owl = preload("res://owl.gd")
const Ads = preload("res://ads.gd")

var cells: Array = []
var groups: Array = []  # слова: ответы и слова фразы
var phrase: Array = []
var numbers := {}
var known := {}
var active: Control
var locked := false
var scroll: ScrollContainer
var coin_label: Label
var hint_button: Button
var owl: Control

func _ready() -> void:
	Store.load_once()
	var idx := int(Store.data.play)
	var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://levels.json")).levels[idx]
	if int(Store.data.known_level) != idx:
		Store.data.merge({"known_level": idx, "known": []}, true)
	Store.load_once()
	Kit.background(self)
	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 18)
	add_child(root)
	Kit.safe(self, root)
	var nav := HBoxContainer.new()
	root.add_child(nav)
	var home := Kit.button("‹ Меню", 40, Store.col("key"))
	home.pressed.connect(_leave)
	nav.add_child(home)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	nav.add_child(gap)
	var gear := Kit.button("Настройки", 40, Store.col("key"))
	gear.pressed.connect(func(): Kit.settings(self, false))
	nav.add_child(gear)

	var top := HBoxContainer.new()
	root.add_child(top)
	owl = Owl.new()
	top.add_child(owl)
	var title := Kit.label("Уровень %d" % (idx + 1), 48, Store.col("text"))
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	coin_label = Kit.label("%d" % Store.data.coins, 40, Store.col("text"))
	top.add_child(Kit.coin_pill(coin_label))
	var hint := Kit.button("", 30, Color("c2410c"))
	hint_button = hint
	_update_hint()
	hint.pressed.connect(_hint)
	top.add_child(hint)

	var head := HFlowContainer.new()
	head.alignment = FlowContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("h_separation", 40)
	root.add_child(head)
	for word in level.phrase.split(" "):
		var row := _row(word)
		head.add_child(row)
		phrase.append_array(row.get_children())
		_group(row)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 28)
	scroll.add_child(list)
	for item in level.questions:
		var q := Kit.label(item.q, 40, Store.col("text"))
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(q)
		var row := _row(item.a)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		list.add_child(row)
		_group(row)

	_keyboard(root)
	root.add_child(Ads.banner())
	for c in cells:
		if c.letter in Store.data.known or c.letter in level.get("open", []):
			known[c.letter] = true
			c.reveal(0.0)
	for g in groups:
		g.done = g.cells.all(func(c): return known.has(c.letter))
	_start.call_deferred()
	Kit.tour.call_deferred(self, "seen_game", [
		[phrase[0], "Здесь спрятана фраза. Одинаковые числа означают одну и ту же букву."],
		[scroll, "Напишите слово целиком. Если оно верное, буквы откроются везде. Если нет, попробуйте ещё."],
		[hint, "Подсказка открывает букву в выбранной клетке. Её можно купить или получить за рекламу."],
		[home, "Выход в меню. Открытые буквы сохранятся."],
		[gear, "Звук, вибрация и размер интерфейса."]])

func _group(row: Control) -> void:
	var g := {"cells": row.get_children(), "done": false}
	groups.append(g)
	for c in g.cells:
		c.set_meta("group", g)

func _start() -> void:
	_next(phrase.back())

func _leave() -> void:
	var box := Kit.sheet(self, "Выйти в меню?\nПрогресс сохранён")
	var b := Kit.button("Да, выйти", 48, Color("f26a1b"))
	b.custom_minimum_size.y = 140
	b.pressed.connect(get_tree().change_scene_to_file.bind("res://main.tscn"))
	box.add_child(b)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()

func _row(word: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for l in word:
		if not numbers.has(l):
			numbers[l] = numbers.size() + 1
		var c := Cell.new()
		c.setup(l, numbers[l], minf(80.0 * Store.data.scale, 1000.0 / word.length() - 6))
		c.tapped.connect(_select)
		row.add_child(c)
		cells.append(c)
	return row

func _keyboard(root: Control) -> void:
	for keys in ["ЙЦУКЕНГШЩЗХЪ", "ФЫВАПРОЛДЖЭ", "ЯЧСМИТЬБЮЁ⌫"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 5)
		root.add_child(row)
		for k in keys:
			var b := Kit.button(k, 46, Store.col("key"))
			b.custom_minimum_size = Vector2(82, 126 * Store.data.scale)
			b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			b.pressed.connect(_type.bind(k, b))
			row.add_child(b)

func _select(c: Control) -> void:
	if locked or c.solved:
		return
	if active and not active.solved:
		active.set_active(false)
	active = c
	c.set_active(true)
	if c not in phrase:
		var y := scroll.scroll_vertical + c.global_position.y - scroll.global_position.y - scroll.size.y * 0.45
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(scroll, "scroll_vertical", int(maxf(y, 0)), 0.3)

func _put(c: Control, l: String) -> void:
	for other in cells:
		if other.number == c.number and not other.solved:
			other.draft = l
			other.text.text = l

func _type(k: String, key: Control) -> void:
	if locked or active == null or active.solved:
		return
	var word: Array = active.get_meta("group").cells
	if k == "⌫":
		if active.draft == "":
			for i in range(word.find(active) - 1, -1, -1):
				if not word[i].solved:
					_select(word[i])
					break
		_put(active, "")
		return

	_put(active, k)
	var target := active
	var ghost := Kit.label(k, 70, Color("f26a1b"))
	ghost.position = key.global_position
	add_child(ghost)
	var t := ghost.create_tween()
	t.tween_property(ghost, "position", target.global_position, 0.22).set_trans(Tween.TRANS_SINE)
	t.tween_callback(ghost.queue_free)
	t.tween_callback(Callable(target, "bounce"))
	var start := word.find(active)
	for i in range(1, word.size()):
		var c = word[(start + i) % word.size()]
		if not c.solved and c.draft == "":
			_select(c)
			return
	if word.all(func(c): return c.solved or c.draft != ""):
		_check(active.get_meta("group"))

func _check(g: Dictionary) -> void:
	locked = true
	await get_tree().create_timer(0.35).timeout
	if g.cells.all(func(c): return c.solved or c.draft == c.letter):
		var letters: Array = []
		for c in g.cells:
			letters.append(c.letter)
		_open(letters, active, true)
		return
	Kit.tone(self, [220.0, 175.0], 0.1, -16)
	if Store.data.vibro:
		Input.vibrate_handheld(120)
	for c in g.cells:
		if not c.solved:
			c.wrong(c.draft)
	await get_tree().create_timer(0.7).timeout
	var first: Control = null
	for c in g.cells:
		if not c.solved:
			c.draft = ""
			c.text.text = ""
			c.set_active(false)
			if first == null:
				first = c
	locked = false
	_select(first)

func _open(letters: Array, origin: Control, typed := false) -> void:
	var from := origin.global_position
	for k in letters:
		known[k] = true
		if k not in Store.data.known:
			Store.data.known.append(k)
	Store.save()
	for c in cells:
		if not c.solved and known.has(c.letter):
			c.reveal(c.global_position.distance_to(from) / 3000.0)
	owl.cheer()
	locked = false
	var finished := false
	for g in groups:
		if not g.done and g.cells.all(func(c): return known.has(c.letter)):
			g.done = true
			finished = true
			_celebrate(g.cells)
	if not finished:
		Kit.tone(self, [440.0, 587.0], 0.09, -20, 10.0, 40.0)
	# Победа: отгаданы все вопросы или игрок сам дописал фразу
	var answers_done := groups.all(func(g): return g.cells[0] in phrase or g.done)
	if phrase.all(func(c): return known.has(c.letter)) and (answers_done or (typed and origin in phrase)):
		_win()
	else:
		_next(origin)

func _next(from: Control) -> void:
	var order: Array = []
	for g in groups:
		if g.cells[0] not in phrase:
			order.append_array(g.cells)
	order.append_array(phrase)
	var start := order.find(from)
	for i in range(1, order.size()):
		var c = order[(start + i) % order.size()]
		if not c.solved:
			_select(c)
			return

func _celebrate(word: Array) -> void:
	await get_tree().create_timer(0.5).timeout
	Kit.jingle(self)
	for c in word:
		c.bounce(1.35)
		Kit.sparks(self, c.global_position + Vector2(40, 44), Color("ffd75e"), 8)
		await get_tree().create_timer(0.06).timeout

func _update_hint() -> void:
	hint_button.text = "Подсказка\n(%d)" % Store.data.hints

func _hint() -> void:
	if locked or active == null or active.solved:
		return
	if Store.data.hints > 0:
		Store.data.hints -= 1
		Store.save()
		_update_hint()
		_open([active.letter], active)
		return
	var box := Kit.sheet(self, "Подсказки закончились")
	var buy := Kit.button("Купить за 50 монет", 46, Color("c2410c"))
	buy.disabled = Store.data.coins < 50
	if buy.disabled:
		buy.text = "Нужно 50 монет"
	var ad := Kit.button("Бесплатно за рекламу", 46, Color("43ad55"))
	for b in [buy, ad]:
		b.custom_minimum_size.y = 140
		box.add_child(b)
	var veil: Node = box.get_parent().get_parent()
	buy.pressed.connect(func():
		veil.queue_free()
		Store.data.coins -= 50
		Store.save()
		coin_label.text = "%d" % Store.data.coins
		_open([active.letter], active))
	ad.pressed.connect(func():
		veil.queue_free()
		Ads.rewarded(self, func(): _open([active.letter], active)))

func _win() -> void:
	locked = true
	var idx := int(Store.data.play)
	var first := idx >= int(Store.data.passed)
	if first:
		Store.data.passed = idx + 1
		Store.data.coins += 10
	Store.data.known = []
	Store.save()
	# показать все ответы
	for c in cells:
		if not c.solved:
			c.reveal(0.3)
	await get_tree().create_timer(2.0).timeout
	await get_tree().create_timer(1.2).timeout
	for i in phrase.size():
		phrase[i].paint(Color("ffd75e"))
		phrase[i].bounce(1.5)
		Kit.tone(self, [392.0 + i * 18.0], 0.08, -18)
		await get_tree().create_timer(0.07).timeout
	for i in 6:
		Kit.sparks(self, Vector2(randf_range(150, 930), randf_range(300, 1100)), Color.from_hsv(randf(), 0.6, 1), 50)
		await get_tree().create_timer(0.2).timeout
	coin_label.text = "%d" % Store.data.coins
	await get_tree().create_timer(0.8).timeout
	Ads.rewarded(self, _result.bind(idx, first))

func _result(idx: int, first: bool) -> void:
	var actions: Array = []
	if idx < 29:
		actions.append(["Следующий уровень", _next_level.bind(idx + 1)])
	actions.append(["Карта уровней", get_tree().change_scene_to_file.bind("res://map.tscn")])
	actions.append(["Посмотреть ответы", _show_answers.bind(idx, first)])
	_dialog("Фраза раскрыта!" + ("\nНаграда: 10 монет" if first else ""), actions)

func _show_answers(idx: int, first: bool) -> void:
	var b := Kit.button("Дальше", 48, Color("c2410c"))
	add_child(b)
	b.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	b.grow_horizontal = GROW_DIRECTION_BOTH
	b.grow_vertical = GROW_DIRECTION_BEGIN
	b.pressed.connect(func():
		b.queue_free()
		_result(idx, first))

func _next_level(i: int) -> void:
	Store.data.play = i
	get_tree().reload_current_scene()

func _dialog(title: String, actions: Array) -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.05, 0.02, 0.15, 0.8)
	veil.set_anchors_preset(PRESET_FULL_RECT)
	add_child(veil)
	var box := VBoxContainer.new()
	box.position = Vector2(140, get_viewport_rect().size.y * 0.35)
	box.size.x = 800
	box.add_theme_constant_override("separation", 36)
	veil.add_child(box)
	box.add_child(Kit.label(title, 64, Color("ffe7a3")))
	for action in actions:
		var b := Kit.button(action[0], 48, Color("c2410c"))
		b.custom_minimum_size.y = 150
		b.pressed.connect(func():
			veil.queue_free()
			action[1].call())
		box.add_child(b)
	veil.modulate.a = 0
	veil.create_tween().tween_property(veil, "modulate:a", 1.0, 0.3)
