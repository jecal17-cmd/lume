extends StaticBody2D
## Corpo que o bico da Lume acerta, para chefes que nao sao CharacterBody2D: repassa a bicada e o
## Assobio para o dono (pode_levar_bicada, levar_dano, atordoar).

var dono: Node2D
var tamanho := Vector2(64, 100)

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	cs.shape = r
	add_child(cs)

func pode_levar_bicada() -> bool:
	return dono.pode_levar_bicada()

func levar_dano(qtd: int, de: Vector2) -> void:
	dono.levar_dano(qtd, de)

func atordoar(s: float) -> void:
	if dono.has_method("atordoar"):
		dono.atordoar(s)
