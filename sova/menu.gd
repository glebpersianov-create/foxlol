extends Control
const Kit = preload("res://kit.gd")
const Store = preload("res://store.gd")
const Owl = preload("res://owl.gd")
const Ads = preload("res://ads.gd")
const Icon = preload("res://icon.gd")

var coins: Label
var gift_info: Label
var root := VBoxContainer.new()

var k := 1.0
var origin := Vector2.ZERO
var gap := 0.0

func _ready() -> void:
	Store.load_once()
	var bg := ColorRect.new()
	bg.color = Color("2c1109")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var view := get_viewport_rect().size
	var top := 20.0
	if OS.has_feature("mobile"):
		top += DisplayServer.get_display_safe_area().position.y * view.y / DisplayServer.screen_get_size().y
	k = minf(view.x / 1024.0, (view.y - top) / 1536.0)
	origin = Vector2((view.x - 1024 * k) / 2, top)
	gap = maxf(view.y - top - 1536 * k, 0) / 7.0

	var pill := Panel.new()
	pill.add_theme_stylebox_override("panel", Kit.box(Color("4a2313"), 40, 0))
	pill.position = _at(28, 17, 0)
	pill.size = Vector2(158, 70) * k
	add_child(pill)
	var coin := _art("coin", Rect2(24, 14, 168, 76), 0)
	coin.mouse_filter = MOUSE_FILTER_IGNORE
	coins = _text(coin, Rect2(70, 14, 90, 50), 36)
	var gear_back := Panel.new()
	gear_back.add_theme_stylebox_override("panel", Kit.box(Color("4a2313"), 24, 0))
	gear_back.position = _at(910, 17, 0)
	gear_back.size = Vector2(84, 72) * k
	add_child(gear_back)
	var gear := _art("gear", Rect2(904, 12, 96, 81), 0)
	gear.pressed.connect(func(): Kit.settings(self, true))
	var title := _art("title", Rect2(155, 115, 735, 85), 1)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	var fox := Owl.new()
	fox.position = _at(322, 178, 2)
	fox.size = Vector2(380, 380) * k
	add_child(fox)
	fox.mouse_filter = MOUSE_FILTER_STOP
	var daily := _art("daily", Rect2(45, 455, 935, 240), 3)
	daily.pressed.connect(fox.cheer)
	var levels := _art("map", Rect2(30, 700, 955, 195), 4)
	_text(levels, Rect2(304, 97, 400, 40), 30).text = "Пройдено %d из 30" % Store.data.passed
	levels.pressed.connect(get_tree().change_scene_to_file.bind("res://map.tscn"))
	var gift := _art("gift", Rect2(55, 925, 450, 303), 5)
	gift_info = _text(gift, Rect2(20, 217, 410, 36), 28)
	gift.pressed.connect(_gift)
	var shop := _art("shop", Rect2(535, 930, 425, 298), 5)
	shop.pressed.connect(_shop)
	var play := _art("play", Rect2(25, 1245, 965, 237), 6)
	var number := _text(play, Rect2(246, 130, 300, 40), 32)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	number.text = "Уровень %d" % (mini(int(Store.data.passed), 29) + 1)
	play.pressed.connect(_play)
	Kit.leaves(self)

	var order := 0
	var wheel := Kit.button("Рулетка", 36, Color("c2410c"))
	wheel.position = Vector2(view.x - 270, view.y * 0.16)
	wheel.size = Vector2(250, 100)
	wheel.pressed.connect(func():
		var r = load("res://roulette.gd").new()
		r.closed.connect(_refresh)
		add_child(r))
	add_child(wheel)
	for item in [title, daily, levels, gift, shop, play]:
		var y: float = item.position.y
		item.modulate.a = 0
		var t: Tween = item.create_tween().set_parallel()
		t.tween_property(item, "modulate:a", 1.0, 0.3).set_delay(order * 0.1)
		t.tween_property(item, "position:y", y, 0.5).from(y + 80).set_delay(order * 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		order += 1
	var pulse := play.create_tween().set_loops()
	pulse.tween_property(play, "scale", Vector2.ONE * 1.03, 0.8).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	var wiggle := gift.create_tween().set_loops()
	wiggle.tween_interval(2.5)
	for angle in [0.04, -0.035, 0.025, 0.0]:
		wiggle.tween_property(gift, "rotation", angle, 0.1)
	var sparks := Timer.new()
	sparks.autostart = true
	sparks.wait_time = 1.7
	sparks.timeout.connect(func():
		if _gift_ready():
			Kit.sparks(self, gift.position + Vector2(randf_range(0.2, 0.8), 0.2) * gift.size, Color("ffd75e"), 6))
	add_child(sparks)

	Kit.tour.call_deferred(self, "seen_menu", [
		[coins, "Ваши монеты. Их дают за пройденные уровни и подарки. На них покупают подсказки."],
		[gear, "Настройки: звук, вибрация, тема и размер интерфейса в уровне."],
		[daily, "Ежедневный уровень: особое задание на каждый день. Скоро откроется."],
		[levels, "Карта уровней: видно пройденные. Любой из них можно сыграть снова."],
		[gift, "Подарок дня: монеты раз в сутки. Заходите подряд, и подарок будет расти."],
		[shop, "Магазин: подсказки за монеты или за просмотр рекламы."],
		[play, "Начать или продолжить с текущего уровня."]])
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	_tick()
	_refresh()

func _at(x: float, y: float, row: int) -> Vector2:
	return origin + Vector2(x, y) * k + Vector2(0, gap * row)

func _art(file: String, r: Rect2, row: int) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = load("res://ui/%s.png" % file)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.position = _at(r.position.x, r.position.y, row)
	b.size = r.size * k
	b.pivot_offset = b.size / 2
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(func():
		Kit.tone(self, [392.0], 0.02, -24, 32.0, 70.0)
		b.self_modulate = Color(0.8, 0.8, 0.8))
	b.button_up.connect(func(): b.self_modulate = Color.WHITE)
	add_child(b)
	return b

func _text(parent: Control, r: Rect2, font_size: int) -> Label:
	var l := Kit.label("", font_size, Color("ffe9cf"))
	l.add_theme_font_size_override("font_size", int(font_size * k))
	l.position = r.position * k
	l.size = r.size * k
	parent.add_child(l)
	return l

func _refresh() -> void:
	coins.text = "%d" % Store.data.coins

func _gift_ready() -> bool:
	return Store.today() > int(Store.data.gift_day)

func _countdown() -> String:
	var d := Time.get_datetime_dict_from_system()
	var left: int = 86400 - (d.hour * 3600 + d.minute * 60 + d.second)
	return "%02d:%02d:%02d" % [left / 3600, left / 60 % 60, left % 60]

func _tick() -> void:
	gift_info.text = "Можно забрать!" if _gift_ready() else "Следующий через " + _countdown()

func _play() -> void:
	Store.data.play = mini(int(Store.data.passed), 29)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.2)
	t.tween_callback(get_tree().change_scene_to_file.bind("res://game.tscn"))

func _gift() -> void:
	var box := Kit.sheet(self, "Подарок дня")
	if _gift_ready():
		var day := Store.today()
		Store.data.streak = int(Store.data.streak) + 1 if day - int(Store.data.gift_day) == 1 else 1
		var prize := 20 + 10 * mini(int(Store.data.streak), 7)
		Store.data.gift_day = day
		Store.data.coins += prize
		Store.save()
		_refresh()
		_tick()
		box.add_child(Kit.label("+%d монет\nДней подряд: %d" % [prize, Store.data.streak], 64, Color("d98e04")))
		Kit.jingle(self)
		Kit.sparks(self, get_viewport_rect().size * Vector2(0.5, 0.65), Color("f5a623"), 60)
	var wait := Kit.label("", 48, Store.col("muted"))
	box.add_child(wait)
	var update := func():
		wait.text = "Подарок снова доступен!" if _gift_ready() else "Следующий подарок через\n" + _countdown()
	update.call()
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(update)
	wait.add_child(timer)

func _shop() -> void:
	var box := Kit.sheet(self, "Магазин подсказок")
	var have := Kit.label("У вас подсказок: %d" % Store.data.hints, 46, Store.col("muted"))
	box.add_child(have)
	var free := Kit.card("play", "+1 подсказка", "За одну рекламу", Color("43ad55"), 180)
	free.pressed.connect(func(): Ads.rewarded(self, _buy.bind(1, 0, have)))
	box.add_child(free)
	for offer in [[1, 50, "1 подсказка"], [3, 120, "3 подсказки"]]:
		var item := Kit.card("coin", offer[2], "%d монет" % offer[1], Color("c2410c"), 180)
		item.pressed.connect(_buy.bind(offer[0], offer[1], have))
		box.add_child(item)

func _buy(count: int, price: int, have: Label) -> void:
	if Store.data.coins < price:
		have.text = "Не хватает монет"
		return
	Store.data.coins -= price
	Store.data.hints += count
	Store.save()
	_refresh()
	have.text = "У вас подсказок: %d" % Store.data.hints

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var box := Kit.sheet(self, "Выйти из игры?")
		var quit := Kit.button("Да, выйти", 46, Color("f26a1b"))
		quit.custom_minimum_size.y = 140
		quit.pressed.connect(get_tree().quit)
		box.add_child(quit)
