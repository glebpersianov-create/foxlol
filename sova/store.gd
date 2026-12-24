extends RefCounted
# Сохранение, настройки и цвета темы
static var data := {"sound": true, "vibro": true, "dark": false, "coins": 0, "hints": 1,
	"gift_day": 0, "spin_at": 0, "streak": 0, "known": [], "lives": 3, "done": false, "passed": 0, "play": 0, "known_level": 0,
	"scale": 1.0, "seen_menu": false, "seen_game": false}
static var loaded := false

static func load_once() -> void:
	if loaded:
		return
	loaded = true
	if FileAccess.file_exists("user://save.json"):
		var saved = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
		if saved is Dictionary:
			data.merge(saved, true)
			if data.done and int(data.passed) == 0:
				data.passed = 1
				data.known = []

static func save() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

static func col(n: String) -> Color:
	var c: Array = {"bg": ["fff3e4", "241109"], "text": ["3b1f12", "fff1e6"], "muted": ["8a5a44", "d3ab94"],
		"cell": ["ffffff", "3f2417"], "key": ["fffaf4", "543020"], "card": ["fff8f1", "34190d"]}[n]
	return Color(c[1] if data.dark else c[0])

static func today() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system()) / 86400)
