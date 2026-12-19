extends Area2D
## No de raiz brilhante (docs/07): ponto onde o Raiz-gancho pega.
## Antes da Raiz-mestra fica apagado (visivel e fechado, pilar 2). Escondido: so aparece depois
## de um Assobio (e fica revelado). Desenho provisorio ate a arte da cena (usar_arte_da_cena).

@export var escondido := false
@export var no_id := ""
## Laco pintado na cena (docs/06): o Godot nao desenha o bolo de raiz, so o brilho e a mira.
@export var pintado := false

const RAIO := 22.0
var _revelado := false
var _mirado := false
var _t := 0.0
var _arte: Sprite2D = null

func _ready() -> void:
	add_to_group("nos_raiz")
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RAIO + 10.0
	forma.shape = c
	add_child(forma)
	if escondido and no_id != "" and GameState.data.get("segredos", []).has(no_id):
		_revelado = true

## O no aparece e pega? (escondido e ainda nao revelado: nao)
func usavel() -> bool:
	return GameState.data.get("gancho", false) and visivel()

func visivel() -> bool:
	return not escondido or _revelado

func revelar() -> void:
	if not escondido or _revelado:
		return
	_revelado = true
	if no_id != "":
		GameState.add_segredo(no_id)
	modulate = Color(2.0, 2.0, 2.0, 0.0)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.5)
	queue_redraw()

func mirar(sim: bool) -> void:
	_mirado = sim
	queue_redraw()

func puxado() -> void:
	scale = Vector2(1.35, 1.35)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.2)

func usar_arte_da_cena(tex: Texture2D, pos: Vector2, escala: float) -> void:
	_arte = Sprite2D.new()
	_arte.texture = tex
	_arte.centered = false
	_arte.scale = Vector2(escala, escala)
	_arte.global_position = pos
	add_child(_arte)
	_arte.top_level = true
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if _arte != null:
		_arte.visible = visivel()
		_arte.modulate = Color(1.4, 1.4, 1.2) if _mirado else (Color.WHITE if GameState.data.get("gancho", false) else Color(0.55, 0.55, 0.6))
	queue_redraw()

func _draw() -> void:
	if not visivel():
		return
	var aceso: bool = GameState.data.get("gancho", false)
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	if _arte == null and not pintado:
		# no de raiz: um bolo de raiz marrom com um brilho verde-agua no meio
		draw_circle(Vector2.ZERO, RAIO, Color(0.32, 0.22, 0.14))
		draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 24, Color(0.18, 0.12, 0.08), 4.0)
		var brilho := Color(0.45, 1.0, 0.9, 0.55 + 0.4 * pulso) if aceso else Color(0.35, 0.45, 0.45, 0.5)
		draw_circle(Vector2.ZERO, RAIO * 0.45, brilho)
	if aceso:
		draw_arc(Vector2.ZERO, RAIO + 8.0 + 3.0 * pulso, 0.0, TAU, 32, Color(0.45, 1.0, 0.9, 0.25 + 0.2 * pulso), 3.0)
	if _mirado:
		draw_arc(Vector2.ZERO, RAIO + 18.0, 0.0, TAU, 32, Color(1.0, 1.0, 0.8, 0.9), 4.0)
