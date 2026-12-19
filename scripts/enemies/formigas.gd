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
			_forma_hit.set_deferred("disabled", false)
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
const FUNDO_Y := -50.0
const FRENTE_Y := 22.0
const POR_FAIXA := 2

func _draw() -> void:
	var n := int(largura * N_POR_PX)
	var tex := _textura("andando_%d" % (1 + int(_t * 8.0) % 2))
	var meio := largura / 2.0
	var k := 0.0
	if _aberta > 0.0:
		k = minf(clampf(_aberta / ABRE * 3.0, 0.0, 1.0), clampf((ABRE - _aberta) * 4.0, 0.0, 1.0))
	var vao := k * (meio - 26.0)          # meia largura do caminho aberto no meio da fila
	var inclina := 46.0                    # cada formiga desce em diagonal (vista de lado e um pouco de cima)
	var comp := Vector2(inclina, FRENTE_Y - FUNDO_Y).length()
	var ang := Vector2(inclina, FRENTE_Y - FUNDO_Y).angle()
	for i in n:
		for j in POR_FAIXA:
			# sorteio fixo por formiga: a fila nao fica em grade
			var h1 := fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5453, 1.0)
			var h2 := fposmod(sin(i * 39.346 + j * 11.135) * 24634.6345, 1.0)
			var x_base := (i + h1) * largura / n
			var f := fmod(j / float(POR_FAIXA) + h2 * 0.6 + _t * vel * (0.85 + 0.3 * h1) / comp, 1.0)
			var x := x_base + (f - 0.5) * inclina + sin(_t * 3.0 + i + j) * 2.0
			var y := lerpf(FUNDO_Y, FRENTE_Y, f)
			if vao > 0.0:
				# assobio: as formigas se espremem para os dois lados e o meio do caminho fica livre
				var d := x - meio
				if absf(d) < vao + 12.0:
					x = meio + signf(d if d != 0.0 else 1.0) * (vao + 12.0 + fposmod(i * 7.3 + j * 3.1, 10.0))
			var esc_p := lerpf(0.72, 1.05, f)  # longe menor, perto maior
			var pos := Vector2(x, y)
			var tom := Color(1, 1, 1, lerpf(0.75, 1.0, f)).darkened(lerpf(0.35, 0.0, f))
			if tex != null:
				var esc := 13.0 / tex.get_height() * esc_p
				draw_set_transform(pos, ang, Vector2(esc, esc))
				draw_texture(tex, -tex.get_size() / 2.0, tom)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(pos, 4.0 * esc_p, cor * tom)
