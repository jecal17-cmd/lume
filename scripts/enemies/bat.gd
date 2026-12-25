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
## Comprimento da raiz em que ele se pendura; negativo: desce do teto. 0 = direto no galho pintado.
@export var fio := -1.0
@export var variante := ""      # "mangue": morcego-pescador (assets/art/bichos_mangue/morcego_pescador_*)

var _fly: Array[Texture2D] = TEX_FLY
var _t_pendurado: Texture2D = TEX_PENDURADO
var _t_solta: Texture2D = TEX_SOLTA
var _t_aviso: Texture2D = TEX_AVISO
var _t_mergulho: Texture2D = TEX_MERGULHO
var _t_atordoado: Texture2D = TEX_ATORDOADO
var _t_chao: Texture2D = TEX_CHAO
var _t_hit: Texture2D = TEX_HIT
var _t_morte: Texture2D = TEX_DEATH_1
var _escala := BASE_SCALE

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("inimigos")
	_arte_da_area()
	sprite.scale = _escala
	sprite.texture = _t_pendurado
	_casa = global_position
	# raiz que desce do teto, para ele ter onde se pendurar
	_raiz = Line2D.new()
	_raiz.width = 6.0
	_raiz.default_color = Color(0.13, 0.12, 0.1)
	_raiz.top_level = true
	_raiz.z_index = -1
	_raiz.points = PackedVector2Array([Vector2(_casa.x + 6, 0), Vector2(_casa.x - 5, _casa.y * 0.55), _casa + Vector2(0, -70)])
	if fio >= 0.0:
		_raiz.points = PackedVector2Array([_casa + Vector2(2, -70 - fio), _casa + Vector2(0, -70)])
	add_child(_raiz)
	Suave.corpo(self)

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
			sprite.texture = _t_pendurado
		"solta":
			sprite.texture = _t_solta
		"aviso":
			sprite.texture = _t_aviso
		"mergulho":
			sprite.texture = _t_mergulho
		"atordoado":
			sprite.texture = _t_chao if is_on_floor() else _t_atordoado
		_:
			sprite.texture = _fly[int(_asa) % _fly.size()]
	# caido: deitado sobre o chao, com a base da arte na base do corpo (nao afunda)
	if sprite.texture == _t_chao:
		sprite.offset.y = BASE_CORPO / sprite.scale.y - _t_chao.get_height() / 2.0 + 3.0
	else:
		sprite.offset.y = 0.0
	# movimento continuo por cima das poses (docs/01): o corpo sobe e desce uma vez por ciclo de asa e
	# se inclina para onde voa; pendurado, balanca de leve
	var voando := sprite.texture != _t_pendurado and sprite.texture != _t_chao and sprite.texture != _t_atordoado
	var alvo_pos := sin(_asa / float(_fly.size()) * TAU) * 3.0 if voando and estado == "voo" else 0.0
	var alvo_rot := clampf(velocity.x / 400.0, -0.2, 0.2) if voando else (sin(_asa * 0.35) * 0.025 if sprite.texture == _t_pendurado else 0.0)
	sprite.position.y = lerpf(sprite.position.y, alvo_pos, minf(1.0, delta * 14.0))
	sprite.rotation = lerpf(sprite.rotation, alvo_rot, minf(1.0, delta * 10.0))
	if _hit_t > 0.0:
		sprite.texture = _t_hit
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
	Desfecho.comecar(self, sprite, BASE_CORPO, de, _t_chao, _t_morte)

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

## Arte de outra area (morcego-pescador do Mangue); sem o arquivo, fica a arte das Raizes.
func _arte_da_area() -> void:
	if variante == "":
		return
	var base := "res://assets/art/bichos_%s/morcego_pescador_" % variante
	var voo: Array[Texture2D] = []
	for i in range(1, 9):
		var t := _ler(base + "voo_%d_placeholder.png" % i)
		if t != null:
			voo.append(t)
	if voo.size() == 8:
		_fly = voo
	_t_pendurado = _ler(base + "pendurado_placeholder.png", _t_pendurado)
	_t_solta = _ler(base + "solta_1_placeholder.png", _t_solta)
	_t_aviso = _ler(base + "aviso_placeholder.png", _t_aviso)
	_t_mergulho = _ler(base + "mergulho_2_placeholder.png", _t_mergulho)
	_t_atordoado = _ler(base + "dano_placeholder.png", _t_atordoado)
	_t_chao = _ler(base + "chao_placeholder.png", _t_chao)
	_t_hit = _ler(base + "dano_placeholder.png", _t_hit)
	_t_morte = _ler(base + "caido_placeholder.png", _t_morte)
	_escala = Vector2(1.7, 1.7)

func _ler(caminho: String, padrao: Texture2D = null) -> Texture2D:
	return load(caminho) if ResourceLoader.exists(caminho) else padrao
