extends CharacterBody2D
## Besouro: inimigo comum do prototipo. Patrulha, dá 1 de dano de luz no contato.
## Vida 1. Fica atordoado pelo Assobio.

const SPEED := 60.0
const GRAVITY := 1800.0
const RECUO := 0.35              # depois da bicada: recua de verdade e nao fere

const TEX_WALK: Array[Texture2D] = [
	preload("res://assets/art/beetle_walk_1.png"),
	preload("res://assets/art/beetle_walk_2.png"),
	preload("res://assets/art/beetle_walk_3.png"),
]
const TEX_HIT: Texture2D = preload("res://assets/art/beetle_hit.png")
const TEX_DEATH_1: Texture2D = preload("res://assets/art/beetle_death_1.png")
const TEX_DEATH_2: Texture2D = preload("res://assets/art/beetle_death_2.png")
const BASE_SCALE := Vector2(1.4, 1.4)
const BASE_CORPO := 14.0   # metade da altura da colisao (52x28): onde ficam os pes

@export var patrol_left := 0.0
@export var patrol_right := 200.0
@export var hp := 2

var _dir := 1.0
var _stun := 0.0
var _start_x := 0.0
var _walk_t := 0.0
var _hit_t := 0.0
var _dying := false
var _recuo := 0.0
var _vida_t := 0.0
var _no_chao := true
var _amassa := Vector2.ONE

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("inimigos")
	_start_x = global_position.x
	sprite.scale = BASE_SCALE
	Suave.corpo(self)

func _physics_process(delta: float) -> void:
	# morrendo ele nao colide com mais nada: com gravidade, afundava no chao
	if _dying:
		return
	_stun = maxf(0.0, _stun - delta)
	velocity.y += GRAVITY * delta
	if _recuo > 0.0:
		# o empurrao da bicada vale: a patrulha espera o recuo acabar
		_recuo -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		if _recuo <= 0.0 and not _dying:
			$Hitbox.monitoring = true
	elif _stun <= 0.0:
		velocity.x = _dir * SPEED
		var x := global_position.x - _start_x
		if x < patrol_left:
			_dir = 1.0
		elif x > patrol_right:
			_dir = -1.0
	else:
		velocity.x = 0.0
	move_and_slide()
	_contato()
	sprite.flip_h = _dir < 0
	_hit_t = maxf(0.0, _hit_t - delta)
	if _hit_t > 0.0:
		sprite.texture = TEX_HIT
	elif _stun <= 0.0 and absf(velocity.x) > 5.0:
		_walk_t += absf(velocity.x) * delta / 8.0     # o passo acompanha a velocidade: o pe nao patina
		sprite.texture = TEX_WALK[int(_walk_t) % TEX_WALK.size()]
	else:
		_walk_t = 0.0
		sprite.texture = TEX_WALK[0]
	# movimento continuo por cima das poses (docs/01): respira parado, balanca no passo, amassa ao pousar
	var chao := is_on_floor()
	if chao and not _no_chao:
		_amassa = Vector2(1.12, 0.88)
	_no_chao = chao
	_amassa = _amassa.move_toward(Vector2.ONE, delta * 2.0)
	_vida_t += delta
	var k := 1.0 + 0.03 * absf(sin(_walk_t * PI * 0.5)) if absf(velocity.x) > 5.0 else 1.0 + 0.025 * sin(_vida_t * 4.4)
	sprite.scale = BASE_SCALE * Vector2(2.0 - k, k) * _amassa
	# a pintura tem margem embaixo: sem isso o besouro andava 29 px dentro do chao
	Pes.alinhar(sprite, BASE_CORPO)
	if _hit_t > 0.16:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	elif _hit_t > 0.0:
		sprite.modulate = Color(1.0, 0.6, 0.5)
	else:
		sprite.modulate = Color(0.7, 0.9, 1.0) if _stun > 0.0 else Color.WHITE

func levar_dano(qtd: int, de: Vector2) -> void:
	if _dying:
		return
	hp -= qtd
	velocity.x = signf(global_position.x - de.x) * 260.0
	_recuo = RECUO
	$Hitbox.set_deferred("monitoring", false)
	if hp <= 0:
		_morrer(de)
	else:
		_hit_t = 0.22
		sprite.modulate = Color(1.0, 0.6, 0.5)

func _morrer(de: Vector2) -> void:
	_dying = true
	$Hitbox.set_deferred("monitoring", false)
	sprite.texture = TEX_HIT
	Desfecho.comecar(self, sprite, BASE_CORPO, de, null, TEX_HIT)

func atordoar(segundos: float) -> void:
	if not _dying:
		_stun = segundos

## Confere o contato a cada quadro, nao so na entrada: a Lume atravessa os
## inimigos, entao parada dentro de um deles ela tem que continuar levando dano
## quando a invulnerabilidade acabar.
func _contato() -> void:
	for b in $Hitbox.get_overlapping_bodies():
		_tocou(b)

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position, self)
