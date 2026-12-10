extends CharacterBody2D
## Morcego das raizes: pendurado e quieto ate a Lume chegar perto;
## entao voa na direcao dela. Da 1 de dano de luz no contato.
## Vida 1. Fica atordoado pelo Assobio.

const SPEED := 150.0
const RANGE := 340.0

const TEX_FLY: Array[Texture2D] = [
	preload("res://assets/art/bat_1.png"),
	preload("res://assets/art/bat_2.png"),
]
const TEX_HIT: Texture2D = preload("res://assets/art/bat_hit.png")
const TEX_DEATH_1: Texture2D = preload("res://assets/art/bat_death_1.png")
const TEX_DEATH_2: Texture2D = preload("res://assets/art/bat_death_2.png")
const BASE_SCALE := Vector2(1.4, 1.4)

var _awake := false
var _stun := 0.0
var _fly_t := 0.0
var _hit_t := 0.0
var _dying := false
var _player: Node2D

@export var hp := 2

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("inimigos")
	sprite.scale = BASE_SCALE
	$Hitbox.body_entered.connect(_tocou)

func _physics_process(delta: float) -> void:
	_stun = maxf(0.0, _stun - delta)
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _stun > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	elif _player != null:
		var d := global_position.distance_to(_player.global_position)
		if not _awake and d < RANGE:
			_awake = true
		elif _awake and d > RANGE * 1.7:
			_awake = false
		if _awake:
			velocity = (_player.global_position - global_position).normalized() * SPEED
		else:
			velocity = Vector2.ZERO
	move_and_slide()
	if _dying:
		return
	if absf(velocity.x) > 5.0:
		sprite.flip_h = velocity.x < 0
	_hit_t = maxf(0.0, _hit_t - delta)
	if _hit_t > 0.0:
		sprite.texture = TEX_HIT
	elif _awake:
		_fly_t += delta * 9.0
		sprite.texture = TEX_FLY[int(_fly_t) % TEX_FLY.size()]
	else:
		_fly_t = 0.0
		sprite.texture = TEX_FLY[0]
	if _hit_t > 0.0:
		sprite.modulate = Color(1.0, 0.6, 0.5)
	else:
		sprite.modulate = Color(0.7, 0.9, 1.0) if _stun > 0.0 else Color.WHITE

func levar_dano(qtd: int, de: Vector2) -> void:
	if _dying:
		return
	hp -= qtd
	velocity = (global_position - de).normalized() * 200.0
	if hp <= 0:
		_morrer()
	else:
		_hit_t = 0.22
		sprite.modulate = Color(1.0, 0.6, 0.5)

func _morrer() -> void:
	_dying = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	$Hitbox.monitoring = false
	sprite.texture = TEX_DEATH_1
	sprite.modulate = Color.WHITE
	await get_tree().create_timer(0.28).timeout
	sprite.texture = TEX_DEATH_2
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, 0.45)
	t.tween_callback(queue_free)

func atordoar(segundos: float) -> void:
	_stun = segundos

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position)
