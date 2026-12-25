extends "res://scripts/enemies/bicho.gd"
## Lacraia: anda em volta de um bloco de raiz (em cima, pelo lado, por baixo).
## So pode ser bicada quando esta em cima (no chao). 2 de vida.
## Assobio: se esta no teto ou na parede, solta e cai de costas, atordoada 2,5 s;
## depois anda no chao onde caiu.

const VEL := 80.0
const FATIAS := 24               # o corpo e feito de fatias; cada uma vira no seu proprio momento
const RAIO := 28.0               # curva do contorno (a quina e arredondada, o corpo dobra sem quebrar)

@export var bloco := Rect2(0, 0, 400, 70)   # o retangulo que ela contorna
## true: nao da a volta completa (o bloco e a ponta de uma laje, o resto e parede). Ela vai pelo
## topo, contorna a ponta, volta por baixo e retorna pelo mesmo caminho.
@export var aberto := false
## Contorno pintado (pontos do mundo, na superficie, em sentido horario: topo, ponta, baixo). Quando ha,
## ela anda colada no desenho em vez do retangulo do bloco (docs/06: a fisica segue a pintura).
@export var trilho: Array = []
var _trilho_pts := PackedVector2Array()
var _trilho_acum := PackedFloat32Array()

var _s := 0.0                    # distancia andada no contorno
var _estado := "contorno"        # contorno | caindo | atordoada | chao
var _t := 0.0
var _dir := 1.0
var _x0 := 0.0
var _sentido := 1.0              # contorno: +1 anda no sentido do trilho, -1 volta (so no modo aberto)
var _fatias: Array[Sprite2D] = []
var _tex_fatias: Texture2D
var _sentido_fatias := 0.0
# trilho (calculado uma vez): quatro retas e quatro arcos, em ordem
var _x0t := 0.0
var _y0t := 0.0
var _x1t := 0.0
var _y1t := 0.0
var _comp: PackedFloat32Array = PackedFloat32Array()   # comprimento de cada trecho
var _total := 0.0
# saida de _pose_em (sem alocar no quadro)
var _pp := Vector2.ZERO
var _pa := 0.0

func _init() -> void:
	vida_corpo = false      # tem movimento proprio por cima das poses
	nome = "lacraia"
	pose_ref = "andando_1"
	largura_arte = 150.0
	tamanho = Vector2(120, 20)
	cor = Color(0.6, 0.25, 0.12)
	hp = 2

func _iniciar() -> void:
	suave = false      # as fatias do corpo ficam presas a pontos do trilho, no mundo
	_preparar_trilho()
	_s = RAIO + clampf(global_position.x - bloco.position.x, 0.0, maxf(bloco.size.x - 2.0 * RAIO, 0.0))
	if aberto:
		_s = clampf(_s, _meio_corpo(), _total - _meio_corpo())
	pose = "andando_1"
	for i in FATIAS:
		var f := Sprite2D.new()
		f.visible = false
		f.region_enabled = true
		add_child(f)
		_fatias.append(f)

func _meio_corpo() -> float:
	return largura_arte / 2.0

## Trilho do centro do corpo: o retangulo do bloco afastado meia altura, com quinas arredondadas.
func _preparar_trilho() -> void:
	if not trilho.is_empty():
		_trilho_pts = PackedVector2Array()
		for p in trilho:
			_trilho_pts.append(Vector2(p[0], p[1]))
		_trilho_acum = PackedFloat32Array([0.0])
		for i in range(1, _trilho_pts.size()):
			_trilho_acum.append(_trilho_acum[i - 1] + _trilho_pts[i].distance_to(_trilho_pts[i - 1]))
		_total = _trilho_acum[_trilho_acum.size() - 1]
		return
	var a := tamanho.y / 2.0
	_x0t = bloco.position.x - a
	_y0t = bloco.position.y - a
	_x1t = bloco.end.x + a
	_y1t = bloco.end.y + a
	var w := maxf(_x1t - _x0t - 2.0 * RAIO, 0.0)
	var h := maxf(_y1t - _y0t - 2.0 * RAIO, 0.0)
	var arco := PI * RAIO / 2.0
	_comp = PackedFloat32Array([w, arco, h, arco, w, arco, h, arco])
	_total = 0.0
	for c in _comp:
		_total += c
	if aberto:       # termina no fim da reta de baixo: o resto do bloco e laje
		_total -= _comp[5] + _comp[6] + _comp[7]

## Ponto (_pp) e angulo (_pa) do trilho em s. Angulo: topo 0, direita PI/2, base PI, esquerda -PI/2.
func _ponto_trilho(s: float) -> Vector2:
	s = clampf(s, 0.0, _total)
	var i := 1
	while i < _trilho_acum.size() - 1 and _trilho_acum[i] < s:
		i += 1
	var seg := maxf(_trilho_acum[i] - _trilho_acum[i - 1], 0.001)
	return _trilho_pts[i - 1].lerp(_trilho_pts[i], (s - _trilho_acum[i - 1]) / seg)

## No contorno pintado: ponto na superficie afastado meia altura para fora; o angulo e a media
## de um trecho de 30 px, para o corpo dobrar suave nas quinas (sem crescer nem descolar).
func _pose_trilho(s: float) -> void:
	var a := _ponto_trilho(s - 15.0)
	var b := _ponto_trilho(s + 15.0)
	var t := (b - a).normalized() if a.distance_to(b) > 0.01 else Vector2.RIGHT
	_pa = t.angle()
	_pp = _ponto_trilho(s) + Vector2(t.y, -t.x) * (tamanho.y / 2.0)

func _pose_em(s: float) -> void:
	if not _trilho_pts.is_empty():
		_pose_trilho(s)
		return
	if not aberto:
		s = fposmod(s, _total)
	else:
		s = clampf(s, 0.0, _total)
	var k := 0
	while k < 7 and s > _comp[k]:
		s -= _comp[k]
		k += 1
	var f := s / maxf(_comp[k], 0.001)
	match k:
		0:
			_pp = Vector2(_x0t + RAIO + s, _y0t)
			_pa = 0.0
		1:
			_arco(Vector2(_x1t - RAIO, _y0t + RAIO), -PI / 2.0, f)
		2:
			_pp = Vector2(_x1t, _y0t + RAIO + s)
			_pa = PI / 2.0
		3:
			_arco(Vector2(_x1t - RAIO, _y1t - RAIO), 0.0, f)
		4:
			_pp = Vector2(_x1t - RAIO - s, _y1t)
			_pa = PI
		5:
			_arco(Vector2(_x0t + RAIO, _y1t - RAIO), PI / 2.0, f)
		6:
			_pp = Vector2(_x0t, _y1t - RAIO - s)
			_pa = -PI / 2.0
		_:
			_arco(Vector2(_x0t + RAIO, _y0t + RAIO), PI, f)

func _arco(c: Vector2, ang0: float, f: float) -> void:
	var t := ang0 + f * PI / 2.0
	_pp = c + Vector2(cos(t), sin(t)) * RAIO
	_pa = t + PI / 2.0

## Lado do trilho em s (topo, dir, base, esq), pelo angulo do corpo.
static func _lado_do_angulo(a: float) -> String:
	a = wrapf(a, -PI, PI)
	if absf(a) < PI / 4.0:
		return "topo"
	if a >= PI / 4.0 and a < 3.0 * PI / 4.0:
		return "dir"
	if a <= -PI / 4.0 and a > -3.0 * PI / 4.0:
		return "esq"
	return "base"

## Ponto e lado do contorno (usado por quem so quer saber onde ela esta).
func _no_contorno(s: float) -> Array:
	_pose_em(s)
	return [_pp, _lado_do_angulo(_pa)]

func _mostrar_fatias(sim: bool) -> void:
	if _fatias.is_empty() or _fatias[0].visible == sim:
		return
	for f in _fatias:
		f.visible = sim
	sprite.visible = not sim

## Cada fatia da arte anda no trilho a sua distancia do centro e gira com o trecho em que esta:
## na quina, uma vira antes da outra e o bicho dobra sem se partir.
func _posicionar_fatias() -> void:
	var tex := _textura(pose)
	if tex == null:
		return
	var sw := float(tex.get_width()) / FATIAS
	var ov := sw * 0.35
	var esc := _escala()
	var passo := largura_arte / FATIAS
	var inverso := _sentido < 0.0
	var h := float(tex.get_height())
	var cor_atual := sprite.modulate
	for i in FATIAS:
		var f := _fatias[i]
		var idx := (FATIAS - 1 - i) if inverso else i
		var x0 := maxf(idx * sw - ov, 0.0)
		var x1 := minf((idx + 1) * sw + ov, float(tex.get_width()))
		f.texture = tex
		f.region_rect = Rect2(x0, 0.0, x1 - x0, h)
		f.flip_h = inverso
		f.scale = Vector2(esc, esc)
		f.modulate = cor_atual
		_pose_em(_s + (i - (FATIAS - 1) * 0.5) * passo)
		f.position = (_pp - global_position).rotated(-rotation)
		f.rotation = wrapf(_pa - rotation, -PI, PI)
		Pes.alinhar(f, tamanho.y / 2.0)
		# Pes.alinhar desconta a posicao do sprite (feito para o sprite unico, no centro); a fatia ja
		# esta no trilho, entao o pe fica so meia altura abaixo dela, no proprio giro da fatia
		f.offset.y += f.position.y / absf(f.scale.y)

func lado() -> String:
	return _no_contorno(_s)[1] if _estado == "contorno" else "chao"

func _mover(delta: float) -> void:
	_t += delta
	pose = "andando_%d" % (_quadro(_t, 8, 11.0) if variante != "" else _quadro(_t, 2, 6.0))
	_mostrar_fatias(_estado == "contorno")
	match _estado:
		"contorno":
			_s += _sentido * VEL * delta
			if aberto:
				var lo := _meio_corpo()
				var hi := _total - _meio_corpo()
				if _s >= hi:
					_s = hi
					_sentido = -1.0
				elif _s <= lo:
					_s = lo
					_sentido = 1.0
			_pose_em(_s)
			global_position = _pp
			rotation = _pa
			_posicionar_fatias()
		"caindo":
			rotation = PI
			velocity.y += GRAVIDADE * delta
			velocity.x = 0.0
			move_and_slide()
			if is_on_floor():
				_mudar("atordoada")
		"atordoada":
			pose = "costas"
			velocity.x = 0.0
			velocity.y += GRAVIDADE * delta
			move_and_slide()
			if _t >= 2.5:
				rotation = 0.0
				_x0 = global_position.x
				_mudar("chao")
		"chao":
			velocity.y += GRAVIDADE * delta
			velocity.x = _dir * VEL
			if absf(global_position.x - _x0) > 160.0:
				_dir = -signf(global_position.x - _x0)
			move_and_slide()
			if is_on_wall():
				_dir = -_dir
			sprite.flip_h = _dir < 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func pode_levar_bicada() -> bool:
	return lado() in ["topo", "chao"] or _estado == "atordoada"

func pode_ferir() -> bool:
	return _estado != "atordoada"

func _ao_levar_dano(de: Vector2) -> void:
	if _estado == "contorno":
		_s -= signf(de.x - global_position.x) * 30.0
	else:
		velocity.x = signf(global_position.x - de.x) * 200.0

func _ao_assobio(_s2: float) -> void:
	if _estado == "contorno" and lado() != "topo":
		velocity = Vector2.ZERO
		_mudar("caindo")
	elif _estado == "chao":
		_mudar("atordoada")

func _ao_morrer() -> void:
	rotation = 0.0
	for f in _fatias:
		f.visible = false

func _tinta() -> Color:
	return Color(0.7, 0.9, 1.0) if _estado == "atordoada" else Color.WHITE

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	for i in 6:
		var x := -24.0 + i * 9.6
		draw_circle(Vector2(x, 0), 6.0, c)
		draw_line(Vector2(x, 0), Vector2(x - 3, 9), c, 2.0)
