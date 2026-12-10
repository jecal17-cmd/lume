extends StaticBody2D
## O semelhante: rouxinol adulto que chega para a luta da Fenda.
## Nao morre e nao causa dano por contato. So o bico conta, e so quando
## a luta deixa (vulneravel = true). Quem decide as fases e scripts/objects/fenda_luta.gd.

signal golpeado

const POSES := {
	"idle": preload("res://assets/art/rouxinol_chefe_idle_placeholder.png"),
	"canto": preload("res://assets/art/rouxinol_chefe_canto_placeholder.png"),
	"cansado": preload("res://assets/art/rouxinol_chefe_cansado_placeholder.png"),
	"ouvindo": preload("res://assets/art/rouxinol_chefe_ouvindo_placeholder.png"),
}

var vulneravel := false
var _sprite: Sprite2D
var _respira := 0.0
var _pose := "idle"

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 0
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(150, 200)
	cs.shape = r
	cs.position = Vector2(0, -110)
	add_child(cs)
	pose("idle")

func _process(delta: float) -> void:
	# respiracao leve; cansado respira mais fundo
	var amp := 0.035 if _pose == "cansado" else 0.015
	_respira += delta * (2.0 if _pose == "cansado" else 3.0)
	_sprite.scale.y = 1.0 + sin(_respira) * amp

func pose(nome: String) -> void:
	_pose = nome
	var tex: Texture2D = POSES[nome]
	_sprite.texture = tex
	# ancora: pes no chao (base central da textura)
	_sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())

func olhar_para(x: float) -> void:
	# a arte olha para a esquerda
	_sprite.flip_h = x > global_position.x

func boca() -> Vector2:
	var lado := 1.0 if _sprite.flip_h else -1.0
	return global_position + Vector2(lado * 105.0, -200.0)

func levar_dano(_qtd: int, _de: Vector2) -> void:
	var t := create_tween()
	if not vulneravel:
		# o bico bate e nao entra: so um tremor curto
		t.tween_property(_sprite, "position:x", 6.0, 0.04)
		t.tween_property(_sprite, "position:x", 0.0, 0.06)
		return
	_sprite.modulate = Color(1.6, 1.3, 1.3)
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
	golpeado.emit()

func atordoar(_segundos: float) -> void:
	pass # o Assobio nao atordoa o semelhante; na fase 2 ele vira contracanto
