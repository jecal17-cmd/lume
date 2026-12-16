extends CharacterBody2D
## Morcego das raizes: dorme pendurado; quando a Lume chega perto solta-se e cai,
## voa irregular, avisa e mergulha em arco, recua e volta a rondar.
## Da 1 de dano de luz no contato. 2 de vida. O Assobio atordoa e ele cai.

const SPEED := 150.0
const RANGE := 340.0
const TEMPO_SOLTA := 0.3
const TEMPO_AVISO := 0.4
const TEMPO_MERGULHO := 0.7
const TEMPO_RECUA := 0.5
const ENTRE_MERGULHOS := 1.4
const BATIDAS := 11.0            # quadros de asa por segundo
const GRAVIDADE := 1200.0
const RECUO := 0.35              # depois da bicada nao fere por esse tempo

const TEX_FLY: Array[Texture2D] = [
	preload("res://assets/art/bat_voo_1_placeholder.png"),
	preload("res://assets/art/bat_voo_2_placeholder.png"),
	preload("res://assets/art/bat_voo_3_placeholder.png"),
	preload("res://assets/art/bat_voo_4_placeholder.png"),
	preload("res://assets/art/bat_voo_5_placeholder.png"),
	preload("res://assets/art/bat_voo_6_placeholder.png"),
	preload("res://assets/art/bat_voo_7_placeholder.png"),
	preload("res://assets/art/bat_voo_8_placeholder.png"),
]
const TEX_PENDURADO: Texture2D = preload("res://assets/art/bat_pendurado_placeholder.png")
const TEX_SOLTA: Texture2D = preload("res://assets/art/bat_solta_placeholder.png")
const TEX_AVISO: Texture2D = preload("res://assets/art/bat_aviso_placeholder.png")
const TEX_MERGULHO: Texture2D = preload("res://assets/art/bat_mergulho_placeholder.png")
const TEX_ATORDOADO: Texture2D = preload("res://assets/art/bat_atordoado_placeholder.png")
const TEX_CHAO: Texture2D = preload("res://assets/art/bat_chao_placeholder.png")
const BASE_CORPO := 13.0   # metade da altura da colisao: onde ficam os pes
const TEX_HIT: Texture2D = preload("res://assets/art/bat_hit.png")
const TEX_DEATH_1: Texture2D = preload("res://assets/art/bat_death_1.png")
const TEX_DEATH_2: Texture2D = preload("res://assets/art/bat_death_2.png")
const BASE_SCALE := Vector2(1.4, 1.4)

var estado := "pendurado"   # pendurado | solta | voo | aviso | mergulho | recua | atordoado
var _t := 0.0                # tempo no estado
var _asa := 0.0
var _stun := 0.0
var _hit_t := 0.0
var _dying := false
var _player: Node2D
var _casa := Vector2.ZERO    # onde dorme
var _p0 := Vector2.ZERO
var _p1 := Vector2.ZERO
var _p2 := Vector2.ZERO
var _raiz: Line2D
var _recuo := 0.0

@export var hp := 2

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("inimigos")
	sprite.scale = BASE_SCALE
	sprite.texture = TEX_PENDURADO
	_casa = global_position
	# raiz que desce do teto, para ele ter onde se pendurar
	_raiz = Line2D.new()
	_raiz.width = 6.0
	_raiz.default_color = Color(0.13, 0.12, 0.1)
	_raiz.top_level = true
	_raiz.z_index = -1
	_raiz.points = PackedVector2Array([Vector2(_casa.x + 6, 0), Vector2(_casa.x - 5, _casa.y * 0.55), _casa + Vector2(0, -70)])
	add_child(_raiz)

func _mudar(novo: String) -> void:
	estado = novo
	_t = 0.0

func _physics_process(delta: float) -> void:
	if _dying:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	_t += delta
	_hit_t = maxf(0.0, _hit_t - delta)
	if _recuo > 0.0:
		_recuo -= delta
		if _recuo <= 0.0:
			$Hitbox.monitoring = true
	var alvo := _player.global_position
	match estado:
		"pendurado":
			velocity = Vector2.ZERO
			if global_position.distance_to(alvo) < RANGE:
				_mudar("solta")
		"solta":
			velocity.y += GRAVIDADE * delta
			if _t >= TEMPO_SOLTA:
				_mudar("voo")
		"voo":
			var longe := _casa.distance_to(alvo) > RANGE * 1.7
			var lado := 1.0 if global_position.x > alvo.x else -1.0
			var destino := _casa if longe else alvo + Vector2(lado * 150.0, -170.0)
			# voo irregular: duas ondas de frequencias diferentes
			var torto := Vector2(sin(_asa * 0.9) * 70.0, sin(_asa * 1.7) * 90.0)
			velocity = (destino - global_position).limit_length(1.0) * SPEED + (Vector2.ZERO if longe else torto)
			if longe and global_position.distance_to(_casa) < 8.0:
				global_position = _casa
				_mudar("pendurado")
			elif not longe and _t >= ENTRE_MERGULHOS and global_position.distance_to(alvo) < RANGE:
				_mudar("aviso")
		"aviso":
			velocity = Vector2.ZERO
			if _t >= TEMPO_AVISO:
				# arco que passa por onde a Lume esta agora e sobe do outro lado
				_p0 = global_position
				_p2 = Vector2(2.0 * alvo.x - _p0.x, _p0.y)
				_p1 = 2.0 * alvo - (_p0 + _p2) / 2.0
				_mudar("mergulho")
		"mergulho":
			var k := minf(_t / TEMPO_MERGULHO, 1.0)
			var ponto := _p0.lerp(_p1, k).lerp(_p1.lerp(_p2, k), k)
			velocity = (ponto - global_position) / delta
			if k >= 1.0:
				_mudar("recua")
		"recua":
			velocity = velocity.move_toward(Vector2(0, -90), 500.0 * delta)
			if _t >= TEMPO_RECUA:
				_mudar("voo")
		"atordoado":
			_stun -= delta
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			velocity.y += GRAVIDADE * delta
			if _stun <= 0.0:
				_mudar("voo")
	move_and_slide()
	_contato()
	_desenhar(delta)

func _desenhar(delta: float) -> void:
	_raiz.visible = _casa.distance_to(global_position) < 500.0 or estado == "pendurado"
	_asa += delta * BATIDAS
	if absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0   # a arte olha para a direita
	elif estado == "aviso":
		sprite.flip_h = _player.global_position.x < global_position.x
	match estado:
		"pendurado":
			sprite.texture = TEX_PENDURADO
		"solta":
			sprite.texture = TEX_SOLTA
		"aviso":
			sprite.texture = TEX_AVISO
		"mergulho":
			sprite.texture = TEX_MERGULHO
		"atordoado":
			sprite.texture = TEX_CHAO if is_on_floor() else TEX_ATORDOADO
		_:
			sprite.texture = TEX_FLY[int(_asa) % TEX_FLY.size()]
	# caido: deitado sobre o chao, com a base da arte na base do corpo (nao afunda)
	if sprite.texture == TEX_CHAO:
		sprite.offset.y = BASE_CORPO / sprite.scale.y - TEX_CHAO.get_height() / 2.0 + 3.0
	else:
		sprite.offset.y = 0.0
	if _hit_t > 0.0:
		sprite.texture = TEX_HIT
	if _hit_t > 0.16:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	else:
		sprite.modulate = Color(1.0, 0.6, 0.5) if _hit_t > 0.0 else Color.WHITE

func levar_dano(qtd: int, de: Vector2) -> void:
	if _dying:
		return
	hp -= qtd
	# empurrao que tira o morcego de cima da Lume: com 200 px/s e freio forte ele ficava
	# encostado e voltava a ferir quando a protecao de 0,4 s acabava
	velocity = (global_position - de).normalized() * 340.0 + Vector2(0, -80)
	_recuo = RECUO
	$Hitbox.set_deferred("monitoring", false)
	if hp <= 0:
		_morrer(de)
		return
	_hit_t = 0.22
	if estado != "atordoado":
		_mudar("recua")

## Derrubado: cai rodando (asas fechadas), deita no chao com as estrelinhas e se apaga.
func _morrer(de: Vector2) -> void:
	_dying = true
	$Hitbox.set_deferred("monitoring", false)
	sprite.flip_v = false
	Desfecho.comecar(self, sprite, BASE_CORPO, de, TEX_CHAO, TEX_DEATH_1)

func atordoar(segundos: float) -> void:
	if _dying:
		return
	_stun = segundos
	velocity = Vector2.ZERO
	_mudar("atordoado")

## Confere o contato a cada quadro, nao so na entrada: a Lume atravessa os
## inimigos, entao parada dentro de um deles ela tem que continuar levando dano
## quando a invulnerabilidade acabar.
func _contato() -> void:
	for b in $Hitbox.get_overlapping_bodies():
		_tocou(b)

func _tocou(body: Node) -> void:
	# dormindo ou caido nao machuca
	if estado == "pendurado" or estado == "atordoado":
		return
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position, self)
