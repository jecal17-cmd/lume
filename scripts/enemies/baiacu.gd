extends "res://scripts/enemies/bicho.gd"
## Baiacu (docs/07): vive na agua rasa. Incha quando a Lume chega perto e boia inchado por 3 s:
## pisar nele joga a Lume para cima. Nao fere e nao leva bicada: e peca do caminho.
## Assobio: incha na hora. Fica na superficie (y do layout), sem gravidade.

const PERTO := 260.0
const INCHADO := 3.0
const DESCANSO := 1.2         # s murcho antes de poder inchar de novo
const QUIQUE := 980.0         # ~260 px de altura

var _inchado := 0.0
var _descanso := 0.0
var _y0 := 0.0
var _t := 0.0
var topo: Area2D

func _init() -> void:
	nome = "baiacu"
	tamanho = Vector2(40, 26)
	cor = Color(0.62, 0.6, 0.4)
	hp = 999

func _iniciar() -> void:
	_y0 = global_position.y
	collision_layer = 4
	collision_mask = 0
	hitbox.monitoring = false
	# o topo do baiacu inchado: quem pisa ali (descendo) e jogado para cima
	topo = Area2D.new()
	topo.collision_layer = 0
	topo.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(92, 26)
	f.shape = r
	f.position = Vector2(0, -34)
	topo.add_child(f)
	add_child(topo)
	topo.body_entered.connect(_pisou)
	pose = "murcho"

func _mover(delta: float) -> void:
	_t += delta
	_descanso = maxf(0.0, _descanso - delta)
	if _inchado > 0.0:
		_inchado -= delta
		pose = "inchado"
		if _inchado <= 0.0:
			_descanso = DESCANSO
	else:
		pose = "murcho"
		var p := _jogador()
		if p != null and _descanso <= 0.0 and p.global_position.distance_to(global_position) < PERTO:
			inchar()
	# boia: inchado fica por cima da agua; murcho, quase todo embaixo
	var alvo_y := _y0 - (14.0 if _inchado > 0.0 else -10.0) + sin(_t * 2.2) * 3.0
	global_position.y = lerpf(global_position.y, alvo_y, 8.0 * delta)
	topo.monitoring = _inchado > 0.0

func inchar() -> void:
	if _inchado <= 0.0:
		_inchado = INCHADO
		scale = Vector2(1.3, 0.8)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.25)

func inchado() -> bool:
	return _inchado > 0.0

func _pisou(body: Node) -> void:
	if _inchado <= 0.0 or not body.is_in_group("player"):
		return
	if body.velocity.y >= -50.0 and body.has_method("quicar"):
		body.quicar(QUIQUE)
		scale = Vector2(1.25, 0.7)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.2)

func levar_dano(_qtd: int, _de: Vector2) -> void:
	pass

func pode_levar_bicada() -> bool:
	return false

func pode_ferir() -> bool:
	return false

func _ao_assobio(_s: float) -> void:
	_descanso = 0.0
	inchar()

func _desenho_provisorio(c: Color) -> void:
	if _inchado > 0.0:
		draw_circle(Vector2.ZERO, 30.0, c)
		for i in range(10):
			var a := TAU * i / 10.0
			draw_line(Vector2.from_angle(a) * 28.0, Vector2.from_angle(a) * 38.0, Color(0.85, 0.8, 0.6), 3.0)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(0, -10), Vector2(16, 0), Vector2(0, 10)]), c)
		draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(26, -8), Vector2(26, 8)]), c)
