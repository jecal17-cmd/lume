extends Area2D
## Nota do canto estrangeiro: anda em linha reta e apaga 1 de luz da Lume.
## Passa por cima (pular a nota baixa), por baixo (ficar no chao na nota alta)
## ou atravessa com a esquiva.

const TEX := preload("res://assets/art/nota_canto_placeholder.png")

var direcao := -1.0
var velocidade := 380.0
var limite_esq := 0.0
var limite_dir := 100000.0
var _t := 0.0
var _sprite: Sprite2D

func _ready() -> void:
	add_to_group("notas_canto")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 18.0
	cs.shape = c
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.scale = Vector2(0.6, 0.6)
	_sprite.flip_h = direcao > 0.0
	add_child(_sprite)
	body_entered.connect(_tocou)

func _physics_process(delta: float) -> void:
	_t += delta
	position.x += direcao * velocidade * delta
	_sprite.position.y = sin(_t * 9.0) * 5.0
	if global_position.x < limite_esq or global_position.x > limite_dir:
		queue_free()

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position)
		queue_free()
