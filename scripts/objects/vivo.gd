extends RefCounted
## Da movimento aos itens: shader sobre o desenho, flutuacao e faiscas.

const SHADER := preload("res://assets/art/itens_vivos_placeholder.gdshader")
const ECO := 0
const PENA := 1
const CHAMA := 2

static func dar_vida(sprite: Sprite2D, modo: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("modo", modo)
	m.set_shader_parameter("fase", randf() * 10.0)
	sprite.material = m

## Sobe e desce devagar, inclinando (para o que esta solto no ar).
static func flutuar(no: Node2D, altura := 6.0, giro := 0.12) -> void:
	var y := no.position.y
	var t := no.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(no, "position:y", y - altura, 1.1)
	t.parallel().tween_property(no, "rotation", giro, 1.1)
	t.tween_property(no, "position:y", y, 1.1)
	t.parallel().tween_property(no, "rotation", -giro, 1.1)

static func faiscas(pai: Node2D, cor: Color, pos := Vector2.ZERO, quantas := 8) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = quantas
	p.lifetime = 1.6
	p.preprocess = 1.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 22.0
	p.direction = Vector2.UP
	p.spread = 25.0
	p.gravity = Vector2(0, -12)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 24.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = cor
	var some := Gradient.new()
	some.set_color(0, Color(1, 1, 1, 0))
	some.add_point(0.3, Color.WHITE)
	some.set_color(2, Color(1, 1, 1, 0))
	p.color_ramp = some
	pai.add_child(p)
