extends "res://scripts/objects/luta_chefe.gd"
## O Guardiao de Brasa (docs/15). Ele guarda a ultima chama e nao ouve a Lume. Curar, nao destruir.
## 0. Ela ergue a lamparina e assobia. Ele ruge: a luta comeca.
## 1. Sopro de fogo rente ao chao (aviso de 0,8 s) e brasas em arco; depois baixa a cabeca: bicar. Tres.
## 2. Some na terra e risca a arena em fogo, baixo (pular) ou alto (ficar no chao), tres vezes; volta cansado.
##    Cada bicada faz a lamparina responder: ela ganha 1 de luz perto do fogo dele. Tres.
## 3. Aneis de fogo saem dele com uma falha. Bicada e canto nao servem. A Brasa acesa perto dele o faz
##    parar: e o mesmo fogo. Tres vezes.
## 4. Ele baixa a cabeca. Uma ave grande de luz aparece acima da lamparina, desce e entra nela: a Lume se descobre
##    na ave branca dos ecos (pedido do Jean, 22/12: so depois da luta; ate la ela e a Lume pequena e preta).
##    As bolhas sobem.
## Valores para afinar jogando.

const ACERTOS := [3, 3, 3]
const AVISO_SOPRO := 0.8
const SOPRO := 1.5
const SOPRO_ALC := 900.0
const SOPRO_VEL := 1100.0
const SOPRO_H := 74.0
const CANSADO := [2.4, 2.2]
const RISCO_AVISO := 0.75
const RISCO_VEL := 1500.0
const RISCOS := 3
const ANEL_VEL := 300.0
const FALHA := 0.62              # meia abertura do anel, em radianos
const BRASA_PERTO := 300.0

var _b: Node2D
var _t := 0.0
var _sopro := 0.0                # alcance do jato agora
var _sopro_aviso := false
var _risco := {}                 # {"y", "d", "x", "t"}
var _aneis: Array = []           # [{"r", "a", "ja"}]
var _recuou := false
var _ave := 0.0                  # a ave de luz acima da lamparina (0..1)
var _lugar := Vector2.ZERO
var _calmo := false

func _preparar() -> void:
	flag = "coracao_curado"
	dicas = ["Bique quando ele baixar a cabeça", "Pule o fogo baixo, fique no chão no alto", "Ele conhece a Brasa"]
	arte_muro = "res://assets/art/coracao_muro_placeholder.png"
	ilustra = "res://assets/art/cena_final_coracao_placeholder.png"
	pergunta = "De quem é a luz que você carrega?"
	entrada = 420.0
	_lugar = Vector2(dados["lugar"], piso_y)
	_b = preload("res://scripts/enemies/chefe_corpo.gd").new()
	_b.nome = "boitata"
	_b.tam = Vector2(230, 300)
	_b.altura_arte = 430.0
	_b.passo_quadros = 6
	_b.fps = 8.0
	_b.cor = Color(0.8, 0.4, 0.15)
	_b.position = _lugar
	add_child(_b)
	_b.bicado.connect(_bicado)

func _mostrar_curado() -> void:
	_calmo = true
	_b.pose = "parado"

func _limpar() -> void:
	_sopro = 0.0
	_sopro_aviso = false
	_risco = {}
	_aneis.clear()
	_b.presente(true)
	_b.ferindo(false)
	_b.vulneravel = false
	_b.position = _lugar
	_b.pose = "parado"
	get_tree().call_group("brasas_cuspidas", "queue_free")

func _quadro_luta(delta: float) -> void:
	_t += delta
	if _player == null:
		return
	var p := _player.global_position
	if lutando() and _risco.is_empty() and _sopro <= 0.0 and absf(p.x - _b.position.x) > 30.0:
		_b.olhando = signf(p.x - _b.position.x)
	if _sopro > 0.0:
		var d: float = (p.x - _b.position.x) * _b.olhando
		if d > 60.0 and d < _sopro and p.y > piso_y - SOPRO_H - 22.0:
			_player.levar_dano(1, _b.global_position)
	if not _risco.is_empty():
		_risco["t"] += delta
		if _risco["t"] >= RISCO_AVISO:
			_risco["x"] += _risco["d"] * RISCO_VEL * delta
			if absf(_risco["x"] - p.x) < 110.0 and absf(_risco["y"] - p.y) < 56.0:
				_player.levar_dano(1, Vector2(_risco["x"], _risco["y"]))
	var centro := _b.position + Vector2(0, -150)
	for a in _aneis.duplicate():
		a["r"] += ANEL_VEL * delta
		if not a["ja"] and absf(p.distance_to(centro) - a["r"]) < 24.0:
			if absf(angle_difference((p - centro).angle(), a["a"])) > FALHA:
				_player.levar_dano(1, centro)
			a["ja"] = true
		if a["r"] > 1700.0:
			_aneis.erase(a)
	# fase 3: a Brasa perto dele
	if estado == "fase3" and not _recuou and _player.brasa.acesa() and p.distance_to(centro) < BRASA_PERTO:
		_recuou = true

func _luta(g: int) -> void:
	# ela tenta: ergue a lamparina e assobia. Ele nao ouve.
	_cena(true)
	_player.cena_textura = _player.TEX_ASSOBIO
	if not await _esperar(1.1, g):
		return
	_b.pose = "bravo"
	Impacto.tremer(get_viewport(), 8.0, 0.6)
	if not await _esperar(1.0, g):
		return
	_player.cena_textura = null
	_cena(false)
	_b.ferindo(true)
	while lutando():
		match estado:
			"fase1":
				if not await _ciclo_sopro(g):
					return
			"fase2":
				if not await _ciclo_riscos(g):
					return
			"fase3":
				if not await _ciclo_aneis(g):
					return
	if estado == "final":
		_final(g)

func _ciclo_sopro(g: int) -> bool:
	_b.pose = "bravo"
	_sopro_aviso = true
	if not await _esperar(AVISO_SOPRO, g):
		return false
	_sopro_aviso = false
	var t := 0.0
	while t < SOPRO:
		t += get_physics_process_delta_time()
		_sopro = minf(_sopro + SOPRO_VEL * get_physics_process_delta_time(), SOPRO_ALC)
		if not await _quadro(g):
			return false
	_sopro = 0.0
	for i in 3:
		_cuspir(_player.global_position.x + (i - 1) * 190.0)
		if not await _esperar(0.35, g):
			return false
	if not await _esperar(0.7, g):
		return false
	return await _cansar(CANSADO[0], g)

func _cuspir(x: float) -> void:
	var b := Area2D.new()
	b.set_script(preload("res://scripts/objects/brasa_cuspida.gd"))
	b.position = _b.position + Vector2(90.0 * _b.olhando, -330)
	var tempo := 1.15
	b.vel = Vector2((x - b.position.x) / tempo, -(b.grav * tempo) / 2.0 + 320.0 / tempo)
	b.raio = 16.0
	add_child(b)

## Cabeca baixa: a hora de bicar. Uma bicada por vez; acabou a espera, ele volta a se erguer.
func _cansar(s: float, g: int) -> bool:
	_b.pose = "parado"
	_b.ferindo(false)
	_b.vulneravel = true
	var fase := estado
	var feitos := acertos
	var t := 0.0
	while t < s and estado == fase and acertos == feitos:
		t += get_physics_process_delta_time()
		if not await _quadro(g):
			return false
	_b.vulneravel = false
	if not await _esperar(0.45, g):
		return false
	_b.ferindo(lutando())
	return true

func _bicado() -> void:
	if estado == "fase2":      # a lamparina responde ao fogo dele
		_player.light = mini(_player.max_light, _player.light + 1)
		_player.light_changed.emit(_player.light, _player.max_light)
		Impacto.faiscas(get_parent(), _player.global_position, Color(1.0, 0.8, 0.4), 14, 160.0)
	if lutando():
		_contar(ACERTOS[int(estado.trim_prefix("fase")) - 1], 3)

func _outro_lado() -> float:
	return arena_dir - 420.0 if _player.global_position.x < (arena_esq + arena_dir) / 2.0 else arena_esq + 420.0

func _fogo_no_chao() -> void:
	Impacto.faiscas(get_parent(), _b.global_position + Vector2(0, -60), Color(1.0, 0.55, 0.2), 24, 260.0)

func _ciclo_riscos(g: int) -> bool:
	_b.pose = "bravo"
	if not await _esperar(0.5, g):
		return false
	_fogo_no_chao()
	_b.presente(false)
	var primeiro := -1.0 if _player.global_position.x > (arena_esq + arena_dir) / 2.0 else 1.0
	for i in RISCOS:
		var d := primeiro if i % 2 == 0 else -primeiro
		var alto := (i + acertos) % 2 == 1
		_risco = {"y": piso_y - (170.0 if alto else 44.0), "d": d, "x": arena_esq - 150.0 if d > 0.0 else arena_dir + 150.0, "t": 0.0}
		while _risco["x"] < arena_dir + 200.0 and _risco["x"] > arena_esq - 200.0:
			if not await _quadro(g):
				return false
		_risco = {}
		if not await _esperar(0.25, g):
			return false
	_b.position.x = _outro_lado()
	_b.presente(true)
	_fogo_no_chao()
	return await _cansar(CANSADO[1], g)

func _ciclo_aneis(g: int) -> bool:
	_b.pose = "roubando"
	_b.ferindo(false)
	_recuou = false
	var t := 0.0
	var prox := 0.9
	while not _recuou:
		t += get_physics_process_delta_time()
		if t >= prox:
			prox = t + 2.1
			var a := (_player.global_position - _b.position - Vector2(0, -150)).angle()
			_aneis.append({"r": 90.0, "a": a + randf_range(-0.9, 0.9), "ja": false})
		if not await _quadro(g):
			return false
	_aneis.clear()
	_b.pose = "parado"
	Impacto.faiscas(get_parent(), _player.global_position, Color(0.6, 1.0, 0.85), 20, 220.0)
	_contar(ACERTOS[2], 3)
	if not await _esperar(1.6, g):
		return false
	if lutando() and acertos == 1:      # recua para o outro lado, em volta do que guarda
		_b.presente(false)
		if not await _esperar(0.5, g):
			return false
		_b.position.x = _outro_lado()
		_b.presente(true)
	return true

## A Lume se descobre: a ave de luz que desceu sobre a lamparina entra nela, um clarao e ela e a ave branca.
func _evoluir() -> void:
	Impacto.faiscas(get_parent(), _player.global_position + Vector2(0, -80), Color(0.85, 1.0, 0.95), 40, 320.0)
	Impacto.tremer(get_viewport(), 6.0, 0.5)
	_player.evoluir()

# ---------- final ----------
func _final(g: int) -> void:
	_sopro = 0.0
	_aneis.clear()
	_b.ferindo(false)
	_b.vulneravel = false
	_b.pose = "parado"
	get_tree().call_group("brasas_cuspidas", "queue_free")
	_b.olhando = signf(_player.global_position.x - _b.position.x)
	_cena(true)
	_player.brasa.apagar()
	_player.restaurar_luz()
	_player.cena_textura = _player.TEX_ASSOBIO
	if not await _esperar(0.8, g):
		return
	create_tween().tween_property(self, "_ave", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	if not await _esperar(2.6, g):
		return
	_evoluir()
	create_tween().tween_property(self, "_ave", 0.0, 0.6)
	if not await _esperar(2.0, g):
		return
	_calmo = true
	for n in get_tree().get_nodes_in_group("bolhas_banidas"):
		n.ouvir_assobio()
		n.create_tween().tween_property(n, "position:y", n.position.y - 2600.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if not await _esperar(1.8, g):
		return
	_player.cena_textura = null
	_encerrar()

func _draw() -> void:
	var m: Vector2 = _b.position
	if _calmo:
		draw_circle(m + Vector2(0, -60), 210.0 + 10.0 * sin(_t * 2.0), Color(1.0, 0.6, 0.25, 0.07))
	if _sopro_aviso:
		for i in 6:
			draw_circle(m + Vector2(_b.olhando * (110.0 + i * 9.0), -300.0 + sin(_t * 20.0 + i) * 8.0), 6.0, Color(1.0, 0.8, 0.35, 0.9))
		draw_line(Vector2(m.x + 60.0 * _b.olhando, piso_y - 4.0), Vector2(m.x + SOPRO_ALC * _b.olhando, piso_y - 4.0), Color(1.0, 0.5, 0.2, 0.35 + 0.2 * sin(_t * 18.0)), 5.0)
	if _sopro > 0.0:
		for i in int(_sopro / 34.0):
			var x: float = m.x + _b.olhando * (50.0 + i * 34.0)
			var h := SOPRO_H * (0.55 + 0.45 * sin(_t * 17.0 + i * 1.9))
			draw_circle(Vector2(x, piso_y - h * 0.45), h * 0.55, Color(1.0, 0.42, 0.1, 0.5))
			draw_circle(Vector2(x, piso_y - h * 0.3), h * 0.32, Color(1.0, 0.85, 0.4, 0.8))
	if not _risco.is_empty():
		if _risco["t"] < RISCO_AVISO:
			draw_rect(Rect2(arena_esq, _risco["y"] - 5.0, arena_dir - arena_esq, 10.0), Color(1.0, 0.5, 0.2, 0.25 + 0.2 * sin(_t * 22.0)))
		else:
			for i in 16:
				var q := Vector2(_risco["x"] - _risco["d"] * i * 26.0, _risco["y"] + sin(_t * 12.0 + i * 0.7) * 10.0)
				draw_circle(q, 52.0 - i * 3.0, Color(1.0, 0.42, 0.1, 0.4))
				draw_circle(q, 28.0 - i * 1.6, Color(1.0, 0.85, 0.45, 0.85))
	for a in _aneis:
		var c := m + Vector2(0, -150)
		draw_arc(c, a["r"], a["a"] + FALHA, a["a"] + TAU - FALHA, 72, Color(1.0, 0.45, 0.12, 0.45), 30.0)
		draw_arc(c, a["r"], a["a"] + FALHA, a["a"] + TAU - FALHA, 72, Color(1.0, 0.88, 0.45, 0.9), 9.0)
	if _ave > 0.0 and _player != null:
		AveDeLuz.desenhar(self, _player.global_position + Vector2(0, -150.0 - 30.0 * _ave), 1.0, _ave, _t)
