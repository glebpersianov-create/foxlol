extends Control
# Помощник — лис: моргает, водит глазами, шевелит ушами
var art := TextureRect.new()
var mat := ShaderMaterial.new()
var t := 0.0
var joy := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(170, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D eyes;
uniform float blink = 0.0;
uniform float look = 0.0;
uniform float ear_l = 0.0;
uniform float ear_r = 0.0;
vec2 ear(vec2 uv, vec2 base, vec2 tip, float a) {
	vec2 axis = tip - base;
	float w = smoothstep(0.0, 0.8, dot(uv - base, axis) / dot(axis, axis)) * (1.0 - smoothstep(0.2, 0.34, distance(uv, tip)));
	vec2 p = uv - base;
	float s = sin(a * w);
	float c = cos(a * w);
	return base + vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}
void fragment() {
	vec2 uv = ear(UV, vec2(0.22, 0.38), vec2(0.09, 0.02), ear_l);
	uv = ear(uv, vec2(0.79, 0.37), vec2(0.94, 0.01), ear_r);
	float iris = max(1.0 - smoothstep(0.02, 0.045, distance(uv, vec2(0.41, 0.565))), 1.0 - smoothstep(0.02, 0.045, distance(uv, vec2(0.65, 0.574))));
	float m = texture(eyes, uv).r;
	vec4 c = texture(TEXTURE, uv - vec2(look * iris * m, 0.0));
	float top = uv.x < 0.55 ? 0.48 : 0.51;
	float lid = top + blink * 0.12;
	if (m > 0.5 && texture(eyes, uv - vec2(0.0, 0.024)).r > 0.5 && blink > 0.01 && uv.y < lid) {
		c.rgb = uv.y > lid - 0.008 ? vec3(0.16, 0.04, 0.02) : vec3(0.80, 0.27, 0.05);
	}
	COLOR = c;
}"""
	mat.shader = shader
	mat.set_shader_parameter("eyes", load("res://eyes.png"))
	art.texture = load("res://fox.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.material = mat
	add_child(art)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		pivot_offset = size / 2
		match randi() % 3:
			0: cheer()
			1:
				for a in [0.18, -0.18, 0.1, 0.0]:
					tw.tween_property(self, "rotation", a, 0.12)
			2:
				tw.tween_property(self, "scale", Vector2(1.15, 0.85), 0.12)
				tw.tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC)
		if e.double_click:
			cheer()

func cheer() -> void:
	joy = 1.0

func _process(delta: float) -> void:
	t += delta
	joy = maxf(joy - delta, 0.0)
	art.size = size
	art.pivot_offset = size / 2
	art.position.y = -absf(sin(joy * 12.0)) * 26.0 * joy
	art.scale = Vector2.ONE * (1.0 + sin(t * 2.0) * 0.012)
	var b := clampf(1.0 - absf(fmod(t, 3.4) - 0.12) / 0.12, 0.0, 1.0)
	var twitch := sin(t * 30.0) * 0.13 if fmod(t, 4.7) < 0.35 else 0.0
	mat.set_shader_parameter("blink", maxf(b, joy * 0.8))
	mat.set_shader_parameter("look", sin(t * 0.9) * 0.009)
	mat.set_shader_parameter("ear_l", twitch + sin(joy * 25.0) * 0.15 * joy + sin(t * 1.6) * 0.02)
	mat.set_shader_parameter("ear_r", -(sin(t * 30.0) * 0.13 if fmod(t + 2.0, 5.9) < 0.35 else 0.0) - sin(joy * 25.0) * 0.15 * joy)
