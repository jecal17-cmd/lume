extends CanvasLayer
## O ar de cada area: o som de fundo (assets/audio/ambiente) e a nevoa que passa devagar na frente da sala.
## Cor e forca da nevoa em data/areas.json ("nevoa"); area sem isso fica sem nevoa.

const PASTA := "res://assets/audio/ambiente/%s_placeholder.ogg"
const TROCA := 2.5
const SHADER := "shader_type canvas_item;
uniform sampler2D ruido : repeat_enable, filter_linear;
uniform vec4 cor : source_color = vec4(0.6, 0.75, 0.8, 1.0);
uniform float forca = 0.0;
uniform vec2 camera = vec2(0.0);
void fragment() {
	vec2 p = UV * vec2(1.4, 0.8) + camera;
	float a = texture(ruido, p * 0.55 + vec2(TIME * 0.006, 0.0)).r;
	float b = texture(ruido, p * 1.1 - vec2(TIME * 0.011, TIME * 0.002)).r;
	float n = smoothstep(0.75, 1.35, a + b);
	COLOR = vec4(cor.rgb, n * forca * mix(0.35, 1.0, UV.y));
}"

var _som: AudioStreamPlayer
var _mat: ShaderMaterial
var _ret: ColorRect
var _area := ""
var _forca := 0.0

func _ready() -> void:
	layer = 1
	_som = AudioStreamPlayer.new()
	_som.bus = "Efeitos"
	add_child(_som)
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.012
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = ruido
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mat.set_shader_parameter("ruido", tex)
	_ret = ColorRect.new()
	_ret.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ret.material = _mat
	_ret.visible = false
	add_child(_ret)

func entrar_area() -> void:
	if _area == GameState.area():
		return
	_area = GameState.area()
	var nev: Dictionary = GameState.info_area().get("nevoa", {})
	_forca = nev.get("forca", 0.0)
	_ret.visible = _forca > 0.0
	_mat.set_shader_parameter("cor", Color(nev.get("cor", "a0b8c0")))
	_mat.set_shader_parameter("forca", _forca)
	var arq := PASTA % _area
	if not ResourceLoader.exists(arq):
		_som.stop()
		return
	var s: AudioStreamOggVorbis = load(arq)
	s.loop = true
	_som.stream = s
	_som.volume_db = -40.0
	_som.play()
	create_tween().tween_property(_som, "volume_db", 0.0, TROCA)

func _process(_delta: float) -> void:
	if not _ret.visible:
		return
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		_mat.set_shader_parameter("camera", cam.get_screen_center_position() / 2600.0)
