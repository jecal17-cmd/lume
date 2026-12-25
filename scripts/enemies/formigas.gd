extends "res://scripts/enemies/bicho.gd"
## Formigas de correicao: uma fila que atravessa o chao, de x ate x + largura.
## O bico nao resolve: tira uma formiga e a fila fecha de novo, e o contato sempre fere.
## Pular por cima (fila curta) ou Assobio: a fila se abre por 2 s e da para passar.

const ABRE := 2.0
const N_POR_PX := 1.0 / 14.0

@export var largura := 160.0
@export var vel := 60.0

var _aberta := 0.0
var _t := 0.0

func _init() -> void:
	vida_corpo = false      # tem movimento proprio por cima das poses
	nome = "formiga"
	cor = Color(0.55, 0.2, 0.1)
	hp = 999
	fere_sempre = true

func _iniciar() -> void:
	tamanho = Vector2(largura, 14)
	(get_child(0).shape as RectangleShape2D).size = tamanho
	get_child(0).position.x = largura / 2.0
	(_forma_hit.shape as RectangleShape2D).size = tamanho + Vector2(0, 6)
	_forma_hit.position.x = largura / 2.0
	pose = "andando_1"
	z_index = -1       # a Lume passa entre as formigas, nao por cima delas

func _mover(delta: float) -> void:
	_t += delta
	if _aberta > 0.0:
		_aberta -= delta
		if _aberta <= 0.0:
			_volta = DE_VOLTA
	elif _volta > 0.0:
		_volta -= delta
		if _volta <= 0.0:
			_forma_hit.set_deferred("disabled", false)
	_andar_fila(delta)
	queue_redraw()

func levar_dano(_qtd: int, _de: Vector2) -> void:
	_hit_t = 0.15        # uma formiga pula fora; a fila fecha

func _ao_assobio(_s: float) -> void:
	_aberta = ABRE
	_forma_hit.set_deferred("disabled", true)

func aberta() -> bool:
	return _aberta > 0.0

func _mostrar(_p: String) -> void:
	sprite.visible = false     # as formigas sao desenhadas uma a uma em _draw
	queue_redraw()

## Faixa de pedra do caminho, em px a partir do no (o no fica no chao de colisao): a fila atravessa
## o caminho de tras (fundo da pintura) para a frente, como uma correicao cruzando a trilha.
## Assobio: as que estao no fundo param ali (atras da Lume); as do meio e da frente seguem e saem pela
## frente; o caminho fica livre. Depois, as do fundo voltam a andar, sempre de tras para a frente.
const FUNDO_Y := -50.0
const FRENTE_Y := 22.0
const POR_FAIXA := 2
const ESPERA := 0.1          # fase onde as do fundo param enquanto a fila esta aberta
const INCLINA := 46.0        # cada formiga desce em diagonal (vista de lado e um pouco de cima)
const DE_VOLTA := 0.55       # s depois de fechar ate a fila chegar na linha da Lume e voltar a ferir

var _xb := PackedFloat32Array()   # x de cada formiga
var _f := PackedFloat32Array()    # fase: 0 = fundo do caminho, 1 = beira da frente
var _vf := PackedFloat32Array()   # passo de cada uma
var _volta := 0.0
var _frente: Node2D               # desenha as que ja passaram do meio na frente da Lume

func _preparar_fila() -> void:
	var n := int(largura * N_POR_PX)
	for i in n:
		for j in POR_FAIXA:
			var h1 := fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
			var h2 := fposmod(sin(i * 39.346 + j * 11.135) * 24634.6345, 1.0)
			_xb.append((i + h1) * largura / n)
			_f.append(fmod(j / float(POR_FAIXA) + h2 * 0.6, 1.0))
			_vf.append(0.85 + 0.3 * h1)
	_frente = Node2D.new()
	_frente.z_index = 2           # relativo ao no (-1): fica na frente da Lume
	_frente.draw.connect(_desenhar.bind(true))
	add_child(_frente)

func _andar_fila(delta: float) -> void:
	if _xb.is_empty():
		_preparar_fila()
	var comp := Vector2(INCLINA, FRENTE_Y - FUNDO_Y).length()
	for k in _f.size():
		var f := _f[k] + delta * vel * _vf[k] / comp
		if _aberta > 0.0 and _f[k] <= ESPERA + 0.02:
			f = minf(f, ESPERA + fposmod(k * 0.013, 0.02))   # espera no fundo
		if f >= 1.0:      # saiu pela frente e entra de novo pelo fundo (aberta: fica esperando la)
			f = fposmod(f, 1.0) if _aberta <= 0.0 else ESPERA * fposmod(k * 0.37, 1.0)
		_f[k] = f

func _draw() -> void:
	_desenhar(false)
	if _frente != null:
		_frente.queue_redraw()

func _desenhar(da_frente: bool) -> void:
	if _xb.is_empty():
		return
	var alvo: CanvasItem = _frente if da_frente else self
	var tex := _textura("andando_%d" % (1 + int(_t * 8.0) % 2))
	var ang := Vector2(INCLINA, FRENTE_Y - FUNDO_Y).angle()
	for k in _f.size():
		var f := _f[k]
		if (f >= 0.5) != da_frente:
			continue
		var x := _xb[k] + (f - 0.5) * INCLINA + sin(_t * 3.0 + k) * 2.0
		var pos := Vector2(x, lerpf(FUNDO_Y, FRENTE_Y, f))
		var esc_p := lerpf(0.72, 1.05, f)  # longe menor, perto maior
		var tom := Color(1, 1, 1, lerpf(0.75, 1.0, f)).darkened(lerpf(0.35, 0.0, f))
		if tex != null:
			var esc := 13.0 / tex.get_height() * esc_p
			alvo.draw_set_transform(pos, ang, Vector2(esc, esc))
			alvo.draw_texture(tex, -tex.get_size() / 2.0, tom)
			alvo.draw_set_transform(Vector2.ZERO)
		else:
			alvo.draw_circle(pos, 4.0 * esc_p, cor * tom)
