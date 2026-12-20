extends "res://scripts/objects/luta_chefe.gd"
## Luta do Saci-redemoinho, na Mata das Copas (docs/12). Ele gira como vento e some nas folhas.
## 1. O redemoinho atravessa a arena (o vento puxa a Lume para ele); depois ele some e tres montes de
##    folhas ficam no chao. So um respira. Bicar o monte certo o tira de la: uma batida. No errado, sai
##    um pe de vento que empurra.
## 2. Dois redemoinhos, um so de folhas (sem o gorro). Os montes trocam de lugar; o Assobio faz o
##    verdadeiro responder. Tres bicadas.
## 3. Final: o gorro cai longe dele. A Lume o leva de volta (chegar no gorro, chegar nele). Ele para de
##    girar, o vento baixa e as folhas descobrem o ninho que ele escondia. Valores para afinar jogando.

const ALTO := 280.0              # mais de 3 vezes a Lume (docs/16)
const RI := 0.7
const PULO := 260.0
const PULO_H := 95.0
const PULO_T := 0.36
const ACERTOS := 3
const AVISO := 0.6
const GIRA_1 := 520.0
const GIRA_2 := 600.0
const PUXA := 130.0              # px/s do vento na direcao do redemoinho
const PUXA_RAIO := 620.0
const MONTES := 3
const PROCURA := 4.5             # s para achar o monte antes de ele sair girando de novo
const TONTO := 1.4
const TROCA := 0.42

var _saci: Node2D
var _falso: Node2D
var montes: Array = []           # [{"x": float, "real": bool, "no": Node2D}]
var _revela := 0.0
var _relogio := 0.0
var _gorro := Vector2.INF        # onde o gorro caiu (final)
var _tem_gorro := false
var _ninho := Vector2.ZERO
var _ninho_luz := 0.0
var _rindo := 0.0                # s de fora das folhas, rindo
var _real := Vector2.ZERO        # onde esta o monte verdadeiro

func _preparar() -> void:
	flag = "mata_curada"
	dicas = ["Bique o monte de folhas que respira", "O Assobio faz o monte verdadeiro responder"]
	arte_muro = "res://assets/art/mata_muro_placeholder.png"
	ilustra = "res://assets/art/cena_final_mata_placeholder.png"
	pergunta = "Quem dormia no ninho menor?"
	_ninho = Vector2(dados["ninho"][0], dados["ninho"][1])
	_saci = _novo_corpo()
	_falso = _novo_corpo()
	_falso.modulate = Color(0.8, 0.95, 0.75, 0.85)
	_falso.presente(false)
	_repouso()

func _novo_corpo() -> Node2D:
	var c = preload("res://scripts/enemies/chefe_corpo.gd").new()
	c.nome = "saci"
	c.tam = Vector2(120, 240)
	c.altura_arte = ALTO
	c.ritmo = {"gira": 14.0, "espia": 5.0, "calmo": 0.7}
	c.cor = Color(0.3, 0.2, 0.16)
	add_child(c)
	c.medir(Vector2(90, 190))      # so o miolo do redemoinho fere
	c.bicado.connect(_ao_bicar)
	return c

func _repouso() -> void:
	_saci.presente(true)
	_saci.modulate.a = 1.0
	_saci.vulneravel = false
	_saci.pose = "parado"
	_saci.position = Vector2(arena_dir - 420.0, piso_y)
	_rindo = 0.0

func _mostrar_curado() -> void:
	_saci.pose = "calmo"
	_saci.position = Vector2(_ninho.x - 230.0, piso_y)
	_saci.olhando = 1.0
	_ninho_luz = 1.0

func _limpar() -> void:
	_tirar_montes()
	_falso.presente(false)
	_repouso()

func _quadro_luta(delta: float) -> void:
	_relogio += delta
	_revela = maxf(0.0, _revela - delta)
	if _rindo > 0.0:
		_rindo -= delta
		for m in montes:      # ele ri de dentro do monte, e vai com ele
			if is_instance_valid(m) and m.real:
				_saci.position.x = m.position.x
		if _rindo <= 0.0 and _saci.pose == "espia":
			_saci.presente(false)
	if not lutando() or _player == null:
		return
	# o vento puxa para o redemoinho
	for c in [_saci, _falso]:
		if c.visible and c.pose == "gira":
			var d: float = c.position.x - _player.global_position.x
			if absf(d) < PUXA_RAIO:
				_player.global_position.x += signf(d) * PUXA * (1.0 - absf(d) / PUXA_RAIO) * delta

func _luta(g: int) -> void:
	if not await _esperar(0.7, g):
		return
	while lutando():
		if not await _ciclo(g):
			return
	if estado == "final":
		_final(g)

func _ciclo(g: int) -> bool:
	var fase := estado
	var vel := GIRA_1 if fase == "fase1" else GIRA_2
	_rindo = 0.0
	# gira no lugar (aviso) e atravessa, duas vezes
	var de_dir: bool = _player.global_position.x < (arena_esq + arena_dir) / 2.0
	_saci.presente(true)
	if not await _pular_ate(_borda(1.0 if de_dir else -1.0), g):      # vai aos pulos ate a beira, sempre a vista
		return false
	for volta in 2:
		var lado := 1.0 if de_dir == (volta == 0) else -1.0
		_saci.presente(true)
		_saci.position = Vector2(_borda(lado), piso_y)
		_saci.pose = "gira"
		_saci.modulate.a = 1.0
		_folhas(_saci.position)
		if fase == "fase2":
			_falso.presente(true)
			_falso.position = Vector2(_borda(-lado), piso_y)
			_falso.pose = "gira"
		if not await _esperar(AVISO, g):
			return false
		_saci.ferindo(true)
		if fase == "fase2":
			_falso.ferindo(true)
		var ate := _borda(-lado)
		while absf(_saci.position.x - ate) > 2.0:
			if not await _quadro(g):
				return false
			var passo := vel * get_physics_process_delta_time()
			_saci.position.x = move_toward(_saci.position.x, ate, passo)
			if fase == "fase2":
				_falso.position.x = move_toward(_falso.position.x, _borda(lado), passo)
		_saci.ferindo(false)
		_falso.presente(false)
	# some nas folhas
	_folhas(_saci.position)
	_saci.presente(false)
	var n := acertos      # bicada na hora em que os montes caem ja vale
	_espalhar_montes()
	if not await _esperar(0.5, g):
		return false
	if fase == "fase2":
		for k in 3:
			if acertos == n and estado == fase and not await _trocar(g):
				return false
	var t := 0.0
	while t < PROCURA and acertos == n and estado == fase and not montes.is_empty():
		if not await _quadro(g):
			return false
		t += get_physics_process_delta_time()
	if acertos != n or estado != fase:      # achou: ele fica tonto um instante, fora das folhas
		_tirar_montes()
		if estado == "final":
			return false if not _viva(g) else true
		if not await _esperar(TONTO, g):
			return false
	else:      # nao achou: ele sai das folhas rindo
		_tirar_montes()
		_rindo = 0.0
		_saci.position = _real
		_saci.presente(true)
		_saci.pose = "espia"
		if not await _esperar(0.8, g):
			return false
	return true

func _borda(l: float) -> float:
	return arena_dir - 70.0 if l > 0.0 else arena_esq + 70.0

# ---------- montes de folhas ----------
func _espalhar_montes() -> void:
	_tirar_montes()
	var real := randi() % MONTES
	var larg := arena_dir - arena_esq
	for i in MONTES:
		var m := _Monte.new()
		m.luta = self
		m.real = i == real
		m.position = Vector2(arena_esq + larg * (0.22 + 0.28 * i), piso_y)
		add_child(m)
		montes.append(m)
		if m.real:
			_real = m.position

func _tirar_montes() -> void:
	for m in montes:
		if is_instance_valid(m):
			_folhas(m.position)
			m.queue_free()
	montes.clear()

func _trocar(g: int) -> bool:
	if montes.size() < 2:
		return true
	var a: int = randi() % montes.size()
	var b: int = (a + 1 + randi() % (montes.size() - 1)) % montes.size()
	var xa: float = montes[a].position.x
	var xb: float = montes[b].position.x
	var t := create_tween()
	t.tween_property(montes[a], "position:x", xb, TROCA).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(montes[b], "position:x", xa, TROCA).set_trans(Tween.TRANS_SINE)
	return await _esperar(TROCA + 0.12, g)

func _bicou_monte(m: Node2D) -> void:
	if not lutando() or not montes.has(m):
		return
	_folhas(m.position)
	if m.real:
		_saci.position = m.position
		_saci.presente(true)
		_saci.pose = "tonto"
		Impacto.tremer(get_viewport(), 4.0, 0.15)
		_contar(ACERTOS, 2)
	else:      # pe de vento: empurra, nao fere
		var d := signf(_player.global_position.x - m.position.x)
		_player.velocity = Vector2((d if d != 0.0 else 1.0) * 520.0, -260.0)
		montes.erase(m)
		m.queue_free()
		_rir()

## Ele nao aguenta: levanta das folhas do monte verdadeiro, ri e se esconde de novo.
func _rir() -> void:
	for m in montes:
		if is_instance_valid(m) and m.real:
			_rindo = RI
			_saci.position = m.position
			_saci.olhando = signf(_player.global_position.x - m.position.x)
			_saci.pose = "espia"
			_saci.presente(true)
			_folhas(m.position)

## Pulos num pe so: agacha, sobe, desce.
func _pular_ate(x: float, g: int) -> bool:
	var de: float = _saci.position.x
	var n := maxi(1, int(ceil(absf(x - de) / PULO)))
	if absf(x - de) < 8.0:
		return true
	_saci.olhando = signf(x - de)
	for i in n:
		_saci.pose = "pula_1"
		if not await _esperar(0.08, g):
			return false
		var t := 0.0
		while t < 1.0:
			t = minf(1.0, t + get_physics_process_delta_time() / PULO_T)
			_saci.pose = "pula_2" if t < 0.62 else "pula_3"
			_saci.position = Vector2(lerpf(de, x, (i + t) / n), piso_y - PULO_H * 4.0 * t * (1.0 - t))
			if not await _quadro(g):
				return false
	_saci.position = Vector2(x, piso_y)
	return true

func _ao_bicar() -> void:
	pass      # fora do monte ele nao leva bicada

func _ao_assobiar() -> void:
	if estado == "fase2" and not montes.is_empty():
		_revela = 1.2
		_rir()

# ---------- final ----------
func _final(g: int) -> void:
	_tirar_montes()
	_saci.ferindo(false)
	_saci.presente(true)
	_saci.pose = "sem_gorro"
	var meio := (arena_esq + arena_dir) / 2.0
	var longe := -1.0 if _saci.position.x > meio else 1.0
	_gorro = _saci.position + Vector2(0, -ALTO * 0.9)
	var t := create_tween()
	t.tween_property(self, "_gorro", Vector2(meio + longe * 480.0, piso_y - 14.0), 1.3).set_trans(Tween.TRANS_SINE)
	if not await _esperar(1.4, g):
		return
	get_tree().call_group("hud", "mostrar_mensagem", "O vento levou o gorro dele.")
	while not _tem_gorro:
		if not await _quadro(g):
			return
		_tem_gorro = absf(_player.global_position.x - _gorro.x) < 60.0 and absf(_player.global_position.y - piso_y) < 110.0
	while absf(_player.global_position.x - _saci.position.x) > 100.0:
		if not await _quadro(g):
			return
		_gorro = _player.global_position + Vector2(0, -52)
	_cena(true)
	_saci.olhando = signf(_player.global_position.x - _saci.position.x)
	t = create_tween()
	t.tween_property(self, "_gorro", _saci.position + Vector2(_saci.olhando * 20.0, -ALTO * 0.45), 0.6).set_trans(Tween.TRANS_SINE)
	if not await _esperar(0.65, g):
		return
	_gorro = Vector2.INF
	_saci.pose = "calmo"
	if not await _esperar(0.9, g):
		return
	# vai ate o ninho e sopra: as folhas saem devagar
	var perto := _ninho.x - 230.0
	_saci.pose = "gira"
	while absf(_saci.position.x - perto) > 3.0:
		if not await _quadro(g):
			return
		_saci.position.x = move_toward(_saci.position.x, perto, 260.0 * get_physics_process_delta_time())
	_saci.olhando = 1.0
	_saci.pose = "calmo"
	_folhas(_ninho)
	create_tween().tween_property(self, "_ninho_luz", 1.0, 1.8)
	if not await _esperar(2.6, g):
		return
	_encerrar()

func _folhas(pos: Vector2) -> void:
	Impacto.faiscas(get_parent(), pos + Vector2(0, -40), Color(0.42, 0.5, 0.26, 0.9), 16, 190.0)

func _draw() -> void:
	if _gorro != Vector2.INF:
		var tex: Texture2D = _saci.textura("gorro")
		if tex != null:
			draw_texture_rect(tex, Rect2(_gorro - Vector2(52, 44), Vector2(104, 104.0 * tex.get_height() / tex.get_width())), false)
		else:
			draw_colored_polygon(PackedVector2Array([_gorro + Vector2(-18, 8), _gorro + Vector2(0, -22), _gorro + Vector2(20, -12), _gorro + Vector2(18, 8)]), Color(0.72, 0.18, 0.14))
	if estado == "curado" or _ninho_luz > 0.0:
		for r in [70.0, 46.0, 24.0]:
			draw_circle(_ninho, r, Color(0.5, 1.0, 0.85, 0.09 * _ninho_luz))
	if _ninho_luz < 1.0 and not dados.get("ninho_pintado", false):
		for i in 14:      # as folhas que cobrem o ninho
			var p := _ninho + Vector2((i % 7 - 3) * 22.0, (i / 7) * 16.0 - 12.0 + sin(_relogio * 2.0 + i) * 2.0)
			p += Vector2(i * 9.0, -30.0) * _ninho_luz * 4.0
			draw_circle(p, 13.0, Color(0.34, 0.42, 0.22, 1.0 - _ninho_luz))

## Monte de folhas no chao: leva bicada; o verdadeiro respira e deixa ver a ponta do gorro.
class _Monte extends StaticBody2D:
	var luta
	var real := false
	var _t := randf() * 3.0
	const LARG_MONTE := 240.0

	func _ready() -> void:
		add_to_group("inimigos")
		collision_layer = 4
		collision_mask = 0
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(170, 90)
		cs.shape = r
		cs.position = Vector2(0, -45)
		add_child(cs)

	func pode_levar_bicada() -> bool:
		return true

	func levar_dano(_q: int, _de: Vector2) -> void:
		luta._bicou_monte(self)

	func atordoar(_s: float) -> void:
		pass

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var resp := 0.0
		if real:
			resp = 0.5 + 0.5 * sin(_t * 3.2)
			if luta._revela > 0.0:
				resp += absf(sin(_t * 26.0)) * 0.9
		var k := Vector2(1.0 + 0.05 * resp, 1.0 + 0.16 * resp)
		if real:
			var v := 3.0 + 7.0 * resp      # a pontinha vermelha
			draw_colored_polygon(PackedVector2Array([Vector2(14, -70 * k.y), Vector2(34, -70 * k.y - v * 1.6), Vector2(48, -64 * k.y)]), Color(0.72, 0.18, 0.14))
		var c := "res://assets/art/saci/monte_placeholder.png"
		if ResourceLoader.exists(c):
			var tex: Texture2D = load(c)
			var tam := Vector2(LARG_MONTE, LARG_MONTE * tex.get_height() / tex.get_width()) * k
			draw_texture_rect(tex, Rect2(-tam.x / 2.0, -tam.y + 6.0, tam.x, tam.y), false)
			return
		for i in 16:
			var a := PI * i / 15.0
			draw_circle(Vector2(cos(a) * 52.0 * k.x, -sin(a) * 40.0 * k.y * (0.5 + 0.5 * (i % 2))), 13.0, Color(0.32 + 0.03 * (i % 3), 0.4, 0.2))
		draw_rect(Rect2(-52, -14, 104, 14), Color(0.3, 0.37, 0.2))
