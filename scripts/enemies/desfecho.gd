class_name Desfecho
extends Node
## O bicho derrubado (docs/01, "Contato e impacto"). Curar, nao destruir: nada de sangue ou
## pedaco. A bicada que derruba joga o bicho para tras num arco, ele gira, cai no chao DE VERDADE
## (continua colidindo com o mundo, so deixa de ferir e de ser alvo), quica, fica de costas
## tremendo as pernas e entao se apaga em brasas que sobem.
##
## Uso (no _morrer do bicho): Desfecho.comecar(self, sprite, base_corpo, de)
## Enquanto isso, o _physics_process do bicho ja para (ele checa _dying).

const GRAV := 1800.0
const LANCE := Vector2(170.0, -330.0)   # para tras e para cima
const GIRO := 9.0                       # rad/s no ar
const CAIDO := 0.8                      # s de costas no chao antes de apagar
const APAGA := 0.7                      # s do sumico em brasas
const SEM_CHAO := 2.5                   # caiu num vao: apaga no ar mesmo

var corpo: CharacterBody2D
var sprite: Sprite2D
var base_corpo := 14.0                  # px do centro do corpo ate a base da colisao
var tex_caido: Texture2D                # pose deitada propria (morcego); sem ela, a atual de costas
var tex_voo: Texture2D                  # pose do arco no ar (opcional)
var largura := 40.0
var de_x := NAN                         # de onde veio o golpe

var _estado := "voo"                    # voo | caido | apagando
var _t := 0.0
var _dir := 1.0
var _quicou := false
var _esc0 := Vector2.ONE

static func comecar(c: CharacterBody2D, s: Sprite2D, base: float, de: Vector2,
		caido: Texture2D = null, voo: Texture2D = null) -> Node:
	var d := Desfecho.new()
	d.de_x = de.x
	d.corpo = c
	d.sprite = s
	d.base_corpo = base
	d.tex_caido = caido
	d.tex_voo = voo
	c.add_child(d)
	return d

func _ready() -> void:
	corpo.remove_from_group("inimigos")
	corpo.collision_layer = 0           # a Lume e o bico nao encostam mais
	corpo.collision_mask = 1            # mas o chao continua segurando: nada atravessa o piso
	corpo.rotation = 0.0                # lacraia no teto ou na parede cai na vertical
	_dir = signf(corpo.global_position.x - _de_ou_lume())
	if _dir == 0.0:
		_dir = 1.0
	corpo.velocity = Vector2(LANCE.x * _dir, LANCE.y)
	_esc0 = sprite.scale
	sprite.offset.y = 0.0
	if tex_voo != null:
		sprite.texture = tex_voo
	# clarao do golpe e volta a cor normal
	sprite.modulate = Color(2.4, 2.4, 2.4)
	var t := sprite.create_tween()
	t.tween_property(sprite, "modulate", Color.WHITE, 0.18)
	var forma := _forma()
	if forma != Vector2.ZERO:
		largura = forma.x

func _de_ou_lume() -> float:
	if not is_nan(de_x):
		return de_x
	var p := corpo.get_tree().get_first_node_in_group("player") as Node2D
	return p.global_position.x if p != null else corpo.global_position.x - 1.0

func _forma() -> Vector2:
	for c in corpo.get_children():
		if c is CollisionShape2D and c.shape is RectangleShape2D:
			return (c.shape as RectangleShape2D).size
	return Vector2.ZERO

func estado() -> String:
	return _estado

func _physics_process(delta: float) -> void:
	_t += delta
	match _estado:
		"voo":
			corpo.velocity.y += GRAV * delta
			corpo.velocity.x = move_toward(corpo.velocity.x, 0.0, 120.0 * delta)
			var vy := corpo.velocity.y
			corpo.move_and_slide()
			sprite.rotation += GIRO * _dir * delta
			if corpo.is_on_floor() and _t > 0.06:
				_pousar(vy)
			elif _t > SEM_CHAO:
				_apagar()
		"caido":
			corpo.velocity.y += GRAV * delta
			corpo.velocity.x = move_toward(corpo.velocity.x, 0.0, 900.0 * delta)
			corpo.move_and_slide()
			# as pernas tremem e param
			var k := clampf(1.0 - _t / CAIDO, 0.0, 1.0)
			sprite.rotation = sin(_t * 34.0) * 0.07 * k
			Pes.alinhar(sprite, base_corpo)
			if not _quicou and corpo.is_on_floor():
				_quicou = true
				corpo.velocity.y = -150.0
			if _t >= CAIDO:
				_apagar()
		"apagando":
			if corpo.is_on_floor() or _t < 0.05:
				corpo.velocity.y += GRAV * delta
				corpo.move_and_slide()

func _pousar(_vy: float) -> void:
	_estado = "caido"
	_t = 0.0
	sprite.rotation = 0.0
	if tex_caido != null:
		sprite.texture = tex_caido
		sprite.flip_v = false
	else:
		sprite.flip_v = true            # de costas
	Pes.alinhar(sprite, base_corpo)
	# amassa no impacto
	sprite.scale = _esc0 * Vector2(1.18, 0.82)
	var t := sprite.create_tween()
	t.tween_property(sprite, "scale", _esc0, 0.2).set_ease(Tween.EASE_OUT)
	Impacto.faiscas(corpo.get_parent(), corpo.global_position + Vector2(0, base_corpo), Color(0.8, 0.75, 0.6), 5, 120.0)

func _apagar() -> void:
	_estado = "apagando"
	_t = 0.0
	sprite.rotation = 0.0 if tex_caido != null or sprite.flip_v else sprite.rotation
	Impacto.brasas(corpo.get_parent(), corpo.global_position + Vector2(0, base_corpo * 0.3), largura)
	var t := sprite.create_tween()
	t.tween_property(sprite, "modulate", Color(1.0, 0.8, 0.5, 1.0), APAGA * 0.3)
	t.tween_property(sprite, "modulate:a", 0.0, APAGA * 0.7)
	t.parallel().tween_property(sprite, "position:y", sprite.position.y - 10.0, APAGA * 0.7)
	t.tween_callback(corpo.queue_free)
