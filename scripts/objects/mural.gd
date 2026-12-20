extends Area2D
## Mural: pintura antiga na pedra (docs/11). Chegar perto e apertar Cima mostra a pintura inteira, sem
## explicar. O texto do Registro muda quando a Lume ja sabe mais ("depois" em data/murais.json).

const Dados = preload("res://scripts/systems/dados.gd")

@export var mural_id := "mural_1"
@export var tamanho := Vector2(260, 180)

var _player: Node2D = null
var _cd := 0.0

func _ready() -> void:
	add_to_group("murais")
	add_to_group("pistas")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	cs.shape = r
	cs.position = Vector2(0, -tamanho.y / 2.0)
	add_child(cs)
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)

## A lamparina pulsa perto do que ainda nao foi visto.
func pista_ativa() -> bool:
	return not GameState.data["murais"].has(mural_id)

func _process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	if _player != null and _cd <= 0.0 and Input.is_action_just_pressed("move_up"):
		_cd = 1.0
		abrir()

func abrir() -> void:
	GameState.add_mural(mural_id)
	Sons.tocar(self, "eco", -8.0)
	var dados: Dictionary = Dados.carregar("res://data/murais.json").get(mural_id, {})
	var tex: Texture2D = null
	var c := "res://assets/art/murais/%s_placeholder.jpg" % mural_id
	if ResourceLoader.exists(c):
		tex = load(c)
	get_tree().call_group("hud", "mostrar_lembranca", [] if tex != null else [texto(dados)], tex)

static func texto(dados: Dictionary) -> String:
	var flag: String = dados.get("flag", "")
	if flag != "" and GameState.data.get(flag, false):
		return dados.get("depois", dados.get("texto", ""))
	return dados.get("texto", "")

func _entrou(body: Node) -> void:
	if body.is_in_group("player"):
		_player = body
		get_tree().call_group("hud", "botao_porta", true)
		get_tree().call_group("hud", "mostrar_mensagem", "Uma pintura antiga na pedra. Cima para olhar.")

func _saiu(body: Node) -> void:
	if body == _player:
		_player = null
		get_tree().call_group("hud", "botao_porta", false)
