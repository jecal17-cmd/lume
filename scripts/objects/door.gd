extends Area2D
## Porta/atalho: uma passagem visivel entre as raizes. Nao teleporta no
## toque — a Lume entra quando o jogador aperta Cima (loop metroidvania).

@export var target := Vector2.ZERO
@export var mensagem := "Um atalho de volta ao começo."
## So a porta do lado de la tem raizes que cedem as bicadas; abrir uma abre as duas.
@export var quebravel := false
## Porta de area (fase 2): leva ao layout de outra area (id em data/areas.json); target e a posicao la.
## Nao depende do atalho das Raizes.
@export var area := ""
const TEX_RAIZES := preload("res://assets/art/raizes_porta_placeholder.png")
const RAIZES := preload("res://scripts/objects/raizes_atalho.gd")
var _player: Node2D = null
var _cd := 0.0
var _raizes: Node2D = null

func _ready() -> void:
	add_to_group("portas")
	z_index = -1   # a Lume passa na frente da porta e das raizes
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)
	if area == "" and not GameState.data["atalho_aberto"]:
		_fechar()

func _fechar() -> void:
	var arte := Sprite2D.new()
	arte.texture = TEX_RAIZES
	arte.scale = Vector2.ONE * 0.75
	if quebravel:
		var r: StaticBody2D = RAIZES.new()
		r.position = Vector2(32, -75)
		r.add_child(arte)
		r.cederam.connect(_ceder)
		_raizes = r
	else:
		arte.position = Vector2(32, -75)
		_raizes = arte
	add_child(_raizes)

func _ceder() -> void:
	GameState.data["atalho_aberto"] = true
	GameState.save_game()
	get_tree().call_group("portas", "abrir")
	get_tree().call_group("hud", "mostrar_mensagem", "As raízes cederam. O atalho está aberto.")

func abrir() -> void:
	if _raizes == null:
		return
	var r := _raizes
	_raizes = null
	var t := create_tween()
	t.tween_property(r, "modulate:a", 0.0, 0.6)
	t.parallel().tween_property(r, "position:y", r.position.y + 30.0, 0.6)
	t.tween_callback(r.queue_free)
	if _player != null:
		get_tree().call_group("hud", "botao_porta", true)

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if _player != null and _raizes == null and _cd <= 0.0 and Input.is_action_just_pressed("move_up"):
		_cd = 1.5
		if area != "" and area != GameState.area():
			get_tree().call_group("hud", "botao_porta", false)
			get_tree().call_group("jogo", "trocar_area", area, target)
			return
		_player.global_position = target
		_player.velocity = Vector2.ZERO
		get_tree().call_group("hud", "mostrar_mensagem", mensagem)

func _entrou(body: Node) -> void:
	if body.is_in_group("player"):
		_player = body
		if _raizes != null:
			var aviso := "Raízes fecham a passagem. Bique {attack}." if quebravel else "Raízes fecham a passagem. Elas cedem do outro lado."
			get_tree().call_group("hud", "mostrar_mensagem", aviso)
			return
		get_tree().call_group("hud", "botao_porta", true)
		get_tree().call_group("hud", "mostrar_mensagem", "Uma passagem entre as raízes. Cima para entrar.")

func _saiu(body: Node) -> void:
	if body == _player:
		_player = null
		get_tree().call_group("hud", "botao_porta", false)
