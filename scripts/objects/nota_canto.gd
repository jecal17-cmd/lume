extends Area2D
## Nota do canto estrangeiro: anda em linha reta e apaga 1 de luz da Lume por 4 s.
## Nota baixa: pular por cima. Nota alta: vem na altura da cabeca (esquivar ou pular na hora).
## A esquiva atravessa as duas.

# grave: grande e rente ao chao; aguda: pequena e no alto
const TEX_BAIXA := preload("res://assets/art/nota_baixa_placeholder.png")
const TEX_ALTA := preload("res://assets/art/nota_alta_placeholder.png")

const LUZ_VOLTA_EM := 4.0   # segundos ate a luz apagada pelo canto voltar

var direcao := -1.0
var alta := false
var velocidade := 380.0
var altura := 0.0        # y da faixa em que ela voa
const DESCIDA := 900.0   # px/s do bico ate a faixa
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
	_sprite.texture = TEX_ALTA if alta else TEX_BAIXA
	_sprite.scale = Vector2.ONE * (0.8 if alta else 1.0)
	_sprite.modulate = Color(1.35, 1.35, 1.35)   # destaca do fundo escuro
	_sprite.flip_h = direcao > 0.0
	add_child(_sprite)
	body_entered.connect(_tocou)
	Suave.corpo(self)

func _physics_process(delta: float) -> void:
	_t += delta
	position.x += direcao * velocidade * delta
	position.y = move_toward(position.y, altura, DESCIDA * delta)
	_sprite.position.y = sin(_t * 9.0) * 5.0
	if global_position.x < limite_esq or global_position.x > limite_dir:
		queue_free()

func _tocou(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("apagar_luz"):
		body.apagar_luz(1, global_position, LUZ_VOLTA_EM)
		queue_free()
