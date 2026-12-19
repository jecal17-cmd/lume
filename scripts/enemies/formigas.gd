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

func _draw() -> void:
	var n := int(largura * N_POR_PX)
	var tex := _textura("andando_%d" % (1 + int(_t * 8.0) % 2))
	for i in n:
		var x := fmod(i * largura / n + _t * vel, largura)
		if _aberta > 0.0:
			# a fila se abre do meio: o vao cresce ate cobrir tudo e as formigas se juntam nas pontas
			var meio := largura / 2.0
			var k := minf(clampf(_aberta / ABRE * 3.0, 0.0, 1.0), clampf((ABRE - _aberta) * 4.0, 0.0, 1.0))
			var g := k * (meio + 24.0)
			var d := x - meio
			if absf(d) < g:
				x = meio + signf(d) * (g + (1.0 - absf(d) / g) * 28.0)
		var pos := Vector2(x, 2.0)
		if tex != null:
			var esc := 16.0 / tex.get_height()
			draw_set_transform(pos, 0.0, Vector2(esc, esc))
			draw_texture(tex, -tex.get_size() / 2.0)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(pos, 4.0, cor)
			draw_circle(pos + Vector2(5, -1), 3.0, cor)
