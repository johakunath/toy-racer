class_name DoorWipe extends ColorRect
## Driving through a PictureDoor: the picture grows out of the middle over the whole screen, and in
## the other world it opens again like a ring. It covers the loading. Lies over both halves.

const SHUT_SECONDS := 0.5
const HOLD_SECONDS := 0.35
const OPEN_SECONDS := 0.65

const RING := "shader_type canvas_item;
uniform sampler2D picture : source_color, filter_linear;
uniform float r = 0.0;       // radius of the ring, 1 = the corners are covered
uniform bool opens = false;  // the picture is outside the ring, the world inside
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float corner = length(vec2(aspect, 1.0) * 0.5) * 1.08;
	float d = length(p) - r * corner;
	float inside = smoothstep(0.004, -0.004, d);
	vec2 wave = normalize(p + 0.0001) * sin(length(p) * 26.0 - TIME * 9.0) * 0.004;
	vec3 color = texture(picture, UV + wave).rgb * 1.04;
	float rim = smoothstep(0.035, 0.0, abs(d)) * step(0.001, r);
	COLOR = vec4(mix(color, vec3(1.0, 0.92, 0.58), rim), max(opens ? 1.0 - inside : inside, rim));
}"

var _ring := ShaderMaterial.new()

func _init(picture: Texture2D) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = RING
	_ring.shader = shader
	_ring.set_shader_parameter("picture", picture)
	material = _ring

func _process(_delta: float) -> void:
	_ring.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))

func close(then: Callable) -> void:
	var tween := create_tween()
	tween.tween_method(_set_ring, 0.0, 1.0, SHUT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(then)

func open() -> void:
	_ring.set_shader_parameter("opens", true)
	_set_ring(0.0)
	var tween := create_tween()
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_method(_set_ring, 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)

func _set_ring(r: float) -> void:
	_ring.set_shader_parameter("r", r)
