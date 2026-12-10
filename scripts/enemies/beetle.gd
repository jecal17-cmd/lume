extends CharacterBody2D
## Besouro: inimigo comum do prototipo. Patrulha, dá 1 de dano de luz no contato.
## Vida 1. Fica atordoado pelo Assobio.

const SPEED := 60.0
const GRAVITY := 1800.0

const TEX_WALK: Array[Texture2D] = [
	preload("res://assets/art/beetle_walk_1.png"),
	preload("res://assets/art/beetle_walk_2.png"),
	preload("res://assets/art/beetle_walk_3.png"),
]
const BASE_SCALE := Vector2(1.4, 1.4)

@export var patrol_left := 0.0
@export var patrol_right := 200.0

var _dir := 1.0
var _stun := 0.0
var _start_x := 0.0
var _walk_t := 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("inimigos")
	_start_x = global_position.x
	sprite.scale = BASE_SCALE
	$Hitbox.body_entered.connect(_tocou)

func _physics_process(delta: float) -> void:
	_stun = maxf(0.0, _stun - delta)
	velocity.y += GRAVITY * delta
	if _stun <= 0.0:
		velocity.x = _dir * SPEED
		var x := global_position.x - _start_x
		if x < patrol_left:
			_dir = 1.0
		elif x > patrol_right:
			_dir = -1.0
	else:
		velocity.x = 0.0
	move_and_slide()
	sprite.flip_h = _dir < 0
	if _stun <= 0.0 and absf(velocity.x) > 5.0:
		_walk_t += delta * 7.0
		sprite.texture = TEX_WALK[int(_walk_t) % TEX_WALK.size()]
	else:
		_walk_t = 0.0
		sprite.texture = TEX_WALK[0]
	sprite.modulate = Color(0.7, 0.9, 1.0) if _stun > 0.0 else Color.WHITE

func levar_dano(_qtd: int, de: Vector2) -> void:
	# bichinho some com uma piscada (placeholder de morte)
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, 0.2)
	t.tween_callback(queue_free)
	velocity = (global_position - de).normalized() * 200.0

func atordoar(segundos: float) -> void:
	_stun = segundos

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position)
