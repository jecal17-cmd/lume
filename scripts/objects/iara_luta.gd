extends "res://scripts/objects/luta_chefe.gd"
## Luta da Iara das mares (docs/13): ela canta com a voz de alguem que nao e ela. O canto atrai, e o
## Assobio e o contra-canto. Ninguem bica ninguem: cada resposta certa solta uma bolha do canto preso
## na garganta dela.
## 1. O canto puxa a Lume para a agua e jatos sobem onde ela esta (aviso de bolhas). Depois a Iara canta
##    N notas em alturas diferentes e a Lume responde N assobios no mesmo ritmo. Tres respostas.
## 2. A mare sobe e cobre a arena: a Lume nada. A Iara atravessa a agua duas vezes; depois, o contra-canto
##    de novo, mais longo. Tres respostas. Errar nao fere: a corrente volta e a rodada recomeca.
## 3. Final: a ultima bolha sai da boca dela e nao estoura. O canto esta inteiro la dentro.
## Valores para afinar jogando.

const ALTO := 290.0              # sentada; mais de 3 vezes a Lume (docs/16)
const NADA_CAIXA := Vector2(190, 90)
const RESPOSTAS := 3
const NOTAS := {"fase1": [2, 3, 3], "fase2": [3, 4, 4]}
const BATIDA := 0.9
const TOLERANCIA := 0.32
const ESPERA := 5.0
const PUXAO := 120.0
const JATOS := 3
const JATO_AVISO := 0.8
const MARE_T := 2.5
const NADA_VEL := 640.0
const TONS := [1.0, 1.25, 1.5, 1.12]

var _iara: Node2D
var _agua: Area2D
var _baixa := 0.0
var _alta := 0.0
var _pedra := Vector2.ZERO
var _vez := false
var _puxa := false
var _cantadas := 0
var _resp: Array[float] = []
var _alvo := 0
var _relogio := 0.0
var _jatos: Array = []            # [{"x", "t"}]
var _bolhas: Array = []           # [{"pos", "t"}] do canto que saiu da garganta
var _ultima := Vector2.INF
var _som: AudioStreamPlayer

func _preparar() -> void:
	flag = "mares_curada"
	dicas = ["Responda o canto no ritmo com o Assobio", "Nade, e responda o canto no ritmo"]
	arte_muro = "res://assets/art/mares_muro_placeholder.png"
	ilustra = "res://assets/art/cena_final_mares_placeholder.png"
	pergunta = "Para onde levaram os cantos?"
	_pedra = Vector2(dados["pedra"][0], dados["pedra"][1])
	_baixa = dados["mare"][0]
	_alta = dados["mare"][1]
	_iara = preload("res://scripts/enemies/chefe_corpo.gd").new()
	_iara.nome = "iara"
	_iara.tam = Vector2(150, 250)
	_iara.altura_arte = ALTO
	_iara.ritmo = {"parado": 1.2, "canta": 2.4, "nada": 9.0, "solta": 2.5, "calma": 0.8}
	_iara.uma_vez = ["solta"]
	_iara.cor = Color(0.25, 0.4, 0.42)
	_iara.position = _pedra
	add_child(_iara)
	_agua = Area2D.new()
	_agua.set_script(preload("res://scripts/objects/agua_funda.gd"))
	_agua.position = Vector2(arena_esq, _baixa)
	_agua.tamanho = Vector2(arena_dir - arena_esq, 1200.0)
	_agua.base_fixa = piso_y + 420.0
	add_child(_agua)
	_som = AudioStreamPlayer.new()
	_som.stream = preload("res://assets/audio/assobio_placeholder.wav")
	_som.bus = "Efeitos"
	_som.volume_db = -5.0
	add_child(_som)

func _mostrar_curado() -> void:
	_iara.pose = "calma"

func _limpar() -> void:
	_vez = false
	_puxa = false
	_jatos.clear()
	_bolhas.clear()
	_iara.ferindo(false)
	_iara.flutua = false
	_iara.position = _pedra
	_iara.pose = "parado"
	create_tween().tween_property(_agua, "position:y", _baixa, 1.0)

func _quadro_luta(delta: float) -> void:
	_relogio += delta
	if _player == null:
		return
	if estado != "final" and estado != "curado":
		_iara.olhando = signf(_player.global_position.x - _iara.position.x)
	if _puxa:      # o canto chama: ela anda sozinha para perto da Iara se ninguem segurar
		_player.move_and_collide(Vector2(signf(_iara.position.x - _player.global_position.x) * PUXAO * delta, 0))
	for j in _jatos.duplicate():
		j["t"] += delta
		if j["t"] > JATO_AVISO and j["t"] < JATO_AVISO + 0.45 and absf(_player.global_position.x - j["x"]) < 44.0 \
				and _player.global_position.y > piso_y - 330.0:
			_player.levar_dano(1, Vector2(j["x"], _player.global_position.y))
		if j["t"] > JATO_AVISO + 0.7:
			_jatos.erase(j)
	for b in _bolhas.duplicate():
		b["t"] += delta
		b["pos"] += Vector2(sin(b["t"] * 2.0 + b["pos"].x) * 14.0, -46.0) * delta
		if b["t"] > 5.0:
			_bolhas.erase(b)

func _luta(g: int) -> void:
	_iara.pose = "parado"
	if not await _esperar(0.8, g):
		return
	while lutando():
		var fase := estado
		if fase == "fase2" and _agua.position.y > _alta + 1.0:
			if not await _mare(_alta, g):
				return
		if not await _atrair(g, fase):
			return
		if not await _contracanto(g, fase):
			return
	if estado == "final":
		_final(g)

func _mare(y: float, g: int) -> bool:
	_iara.pose = "ergue"      # e ela quem chama a agua
	Impacto.tremer(get_viewport(), 4.0, 0.4)
	create_tween().tween_property(_agua, "position:y", y, MARE_T).set_trans(Tween.TRANS_SINE)
	return await _esperar(MARE_T + 0.2, g)

## O canto chama. Fase 1: puxao e jatos. Fase 2: ela atravessa a agua de um lado ao outro, duas vezes.
func _atrair(g: int, fase: String) -> bool:
	_iara.pose = "canta"
	_nota(0, 0.8)
	if fase == "fase1":
		_puxa = true
		for i in JATOS:
			_iara.pose = "ergue"
			_jatos.append({"x": _player.global_position.x, "t": 0.0})
			if not await _esperar(JATO_AVISO, g):
				return false
			_iara.pose = "manda"
			if not await _esperar(0.25, g):
				return false
		_puxa = false
		return await _esperar(0.7, g)
	var lado := 1.0 if _iara.position.x > (arena_esq + arena_dir) / 2.0 else -1.0
	_iara.flutua = true
	for i in 2:
		var y: float = clampf(_player.global_position.y + 85.0, _alta + 130.0, piso_y + 20.0)
		_iara.pose = "parado"
		_iara.position.y = y
		if not await _esperar(0.65, g):      # bolhas no lugar de onde ela sai
			return false
		_iara.pose = "nada"
		_iara.medir(NADA_CAIXA)
		_iara.ferindo(true)
		var ate := arena_esq + 110.0 if lado > 0.0 else arena_dir - 110.0
		while absf(_iara.position.x - ate) > 2.0:
			if not await _quadro(g):
				return false
			_iara.position.x = move_toward(_iara.position.x, ate, NADA_VEL * get_physics_process_delta_time())
			_iara.olhando = signf(ate - _iara.position.x)
		_iara.ferindo(false)
		lado = -lado
	return await _esperar(0.4, g)

func _contracanto(g: int, fase: String) -> bool:
	var n: int = NOTAS[fase][acertos]
	if fase == "fase2":
		_iara.position.y = clampf(_iara.position.y, _alta + 170.0, piso_y)
	_iara.pose = "canta"
	_cantadas = 0
	_resp.clear()
	_alvo = n
	for i in n:
		_nota(i, 1.0)
		_cantadas = i + 1
		if not await _esperar(BATIDA, g):
			return false
	_iara.pose = "ouve"
	_vez = true
	_player.afinar(TONS[0])
	var inicio := _relogio
	while _vez:
		if not await _quadro(g):
			return false
		if _resp.is_empty() and _relogio - inicio > ESPERA:
			_vez = false
		elif not _resp.is_empty() and _relogio - _resp[-1] > BATIDA + TOLERANCIA:
			_vez = false
	_player.afinar()
	if _resp.size() >= n:
		_iara.pose = "surpresa"      # nao era para sair: uma bolha do canto escapa da garganta
		_bolhas.append({"pos": _iara.position + _boca(), "t": 0.0})
		Impacto.faiscas(get_parent(), _iara.global_position + _boca(), Color(0.6, 1.0, 0.9), 14, 160.0)
		_contar(RESPOSTAS, 2)
		_cantadas = 0
		return await _esperar(1.0, g)
	_cantadas = 0
	return await _esperar(0.6, g)

func _ao_assobiar() -> void:
	if estado == "final" and _ultima != Vector2.INF:
		_respondeu = true
	if not _vez:
		return
	if not _resp.is_empty() and absf(_relogio - _resp[-1] - BATIDA) > TOLERANCIA:
		_resp.clear()
		_vez = false
		return
	_resp.append(_relogio)
	if _resp.size() >= _alvo:
		_vez = false
	else:
		_player.afinar(TONS[_resp.size()])

## A boca dela, de onde sai o canto (relativa aos pes).
func _boca() -> Vector2:
	return Vector2(_iara.olhando * 50.0, -ALTO * 0.74)

func _nota(i: int, vol: float) -> void:
	_som.pitch_scale = TONS[i % TONS.size()] * 0.8
	_som.volume_db = linear_to_db(vol) - 5.0
	_som.play()

var _respondeu := false

# ---------- final ----------
func _final(g: int) -> void:
	_iara.ferindo(false)
	if not await _mare(_baixa, g):
		return
	_iara.flutua = false
	_iara.position = _pedra
	_iara.pose = "solta"
	# a ultima bolha nao estoura: o canto continua inteiro la dentro
	_ultima = _pedra + _boca() + Vector2(_iara.olhando * 40.0, -20)
	create_tween().tween_property(self, "_ultima", _pedra + Vector2(-230, -ALTO - 40.0), 2.0).set_trans(Tween.TRANS_SINE)
	if not await _esperar(2.1, g):
		return
	_player.afinar(0.8)
	_respondeu = false
	get_tree().call_group("hud", "mostrar_mensagem", "Tem um canto dentro da bolha. {whistle} para ouvir.")
	while not _respondeu:
		if not await _quadro(g):
			return
	_cena(true)
	for i in 3:
		_nota(i, 0.6)
		if not await _esperar(0.7, g):
			return
	_iara.pose = "calma"
	create_tween().tween_property(self, "_ultima", _ultima + Vector2(-120, -900), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _esperar(2.6, g):
		return
	_ultima = Vector2.INF
	_encerrar()

func _draw() -> void:
	for j in _jatos:
		var x: float = j["x"]
		if j["t"] < JATO_AVISO:
			for i in 5:
				draw_circle(Vector2(x + sin(_relogio * 9.0 + i * 2.0) * 26.0, piso_y - 8.0 - fmod(_relogio * 60.0 + i * 13.0, 46.0)), 5.0, Color(0.75, 0.95, 1.0, 0.75))
		else:
			var k := 1.0 - clampf((j["t"] - JATO_AVISO - 0.4) / 0.3, 0.0, 1.0)
			draw_rect(Rect2(x - 34, piso_y - 330.0, 68, 330.0), Color(0.6, 0.85, 0.95, 0.55 * k))
			draw_rect(Rect2(x - 16, piso_y - 350.0, 32, 350.0), Color(0.9, 1.0, 1.0, 0.6 * k))
	# as notas que ela cantou, por altura; acendem quando a Lume responde
	for i in _cantadas:
		var p := _iara.position + Vector2((i - (_alvo - 1) / 2.0) * 52.0, -ALTO - 45.0 - (TONS[i % TONS.size()] - 1.0) * 90.0)
		var acesa := i < _resp.size()
		draw_circle(p, 15.0, Color(0.55, 1.0, 0.85, 0.95) if acesa else Color(0.95, 0.75, 0.9, 0.8))
		draw_arc(p, 20.0, 0, TAU, 20, Color(1, 1, 1, 0.35), 2.0)
	for b in _bolhas:
		_bolha(b["pos"], 18.0, clampf(5.0 - b["t"], 0.0, 1.0))
	if _ultima != Vector2.INF:
		_bolha(_ultima, 40.0, 1.0)

func _bolha(p: Vector2, r: float, a: float) -> void:
	draw_circle(p, r, Color(0.95, 0.75, 0.9, 0.2 * a))
	draw_arc(p, r, 0, TAU, 28, Color(1.0, 0.9, 0.97, 0.8 * a), 2.5)
	draw_circle(p + Vector2(0, sin(_relogio * 3.0) * 3.0), r * 0.3, Color(1.0, 0.85, 0.6, 0.85 * a))
