extends Control
## Direcional de toque (pedido do Jean, 20/12): um polegar so para andar, subir e descer (cipo, porta, nado).
## Nasce onde o polegar encosta na metade de baixo da esquerda da tela e solta as acoes move_* do InputMap
## (nada de ler o toque fora daqui: o resto do jogo so ve as acoes).

const RAIO := 130.0          # px: deslocamento do polegar para a direcao inteira
const PINO := 58.0           # raio da bolinha
const ZONA_X := 0.42         # fracao da largura da tela que e do direcional
const ZONA_Y := 0.38         # comeca abaixo desta fracao da altura
const MORTO := 0.32          # zona morta para os lados
const MORTO_V := 0.55        # para cima e para baixo pede mais: andar torto nao entra em porta
const REPOUSO := Vector2(250, -250)   # centro em repouso, a partir do canto inferior esquerdo

var vetor := Vector2.ZERO
var dica_cima := false       # porta ou cipo perto: uma seta sobre o direcional lembra o "para cima"
var dica_baixo := false
var _dedo := -1
var _origem := Vector2.ZERO
var _ponta := Vector2.ZERO
var margem := Vector2.ZERO   # area segura (x: esquerda, y: baixo)
var _minhas := {}            # acoes que o direcional apertou (so estas ele solta)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS   # soltar o dedo durante a pausa tambem solta as acoes

func _repouso() -> Vector2:
	var area := get_viewport_rect().size
	return Vector2(REPOUSO.x + margem.x, area.y + REPOUSO.y - margem.y)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var area := get_viewport_rect().size
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _dedo < 0 and t.position.x < area.x * ZONA_X and t.position.y > area.y * ZONA_Y:
			_dedo = t.index
			_origem = Vector2(maxf(t.position.x, RAIO * 0.6), minf(t.position.y, area.y - RAIO * 0.6))
			_mover(t.position)
		elif not t.pressed and t.index == _dedo:
			soltar()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _dedo:
			_mover(d.position)

func _mover(pos: Vector2) -> void:
	_ponta = pos
	vetor = ((pos - _origem) / RAIO).limit_length(1.0)
	_aplicar()
	queue_redraw()

func soltar() -> void:
	_dedo = -1
	vetor = Vector2.ZERO
	_aplicar()
	queue_redraw()

func _aplicar() -> void:
	_acao("move_left", vetor.x < -MORTO)
	_acao("move_right", vetor.x > MORTO)
	_acao("move_up", vetor.y < -MORTO_V)
	_acao("move_down", vetor.y > MORTO_V)

func _acao(nome: String, ligada: bool) -> void:
	if ligada and not _minhas.has(nome):
		_minhas[nome] = true
		Input.action_press(nome)
	elif not ligada and _minhas.has(nome):
		_minhas.erase(nome)
		Input.action_release(nome)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _dedo >= 0:
		soltar()

func mostrar_dicas(cima: bool, baixo: bool) -> void:
	dica_cima = cima
	dica_baixo = baixo
	queue_redraw()

func _draw() -> void:
	var c := _origem if _dedo >= 0 else _repouso()
	var a := 0.28 if _dedo >= 0 else 0.16
	draw_circle(c, RAIO + 22.0, Color(1, 1, 1, a * 0.55))
	draw_arc(c, RAIO + 22.0, 0.0, TAU, 48, Color(1, 1, 1, a + 0.1), 4.0)
	# quatro marcas: as direcoes que existem
	for v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var acesa: bool = (v == Vector2.UP and dica_cima) or (v == Vector2.DOWN and dica_baixo)
		var p: Vector2 = c + v * (RAIO - 4.0)
		var lado: Vector2 = v.orthogonal() * 16.0
		var cor := Color(1.0, 0.92, 0.55, 0.95) if acesa else Color(1, 1, 1, a + 0.15)
		draw_colored_polygon(PackedVector2Array([p + v * 18.0, p + lado, p - lado]), cor)
	var pino := c + vetor * RAIO if _dedo >= 0 else c
	draw_circle(pino, PINO, Color(1, 1, 1, a + 0.2))
