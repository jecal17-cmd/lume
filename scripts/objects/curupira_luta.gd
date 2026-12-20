extends Node2D
## Luta do Curupira, guardiao da Grota (docs/11). Ele some na poeira e deixa pegadas, e os pes dele sao
## virados para tras: quem segue os dedos olha para o lado errado. Ele vem do lado do calcanhar.
## 1. Uma trilha, e o vulto dele ainda se ve andando: aprende-se que os dedos apontam ao contrario. Sair da
##    corrida (esquiva ou no) e bicar enquanto ele esta tonto de bater na pedra. Tres bicadas, uma por ciclo.
## 2. Duas trilhas, uma falsa: o Assobio acende a verdadeira. Ele corre ida e volta e pedras caem do teto.
## 3. Final: ele assobia, a Lume responde, e ele reconhece a voz. Limpa o ultimo nicho: o nome nao foi
##    apagado. Morrer na luta volta ao Pouso e ela recomeca do zero. Valores para afinar jogando.

const CURUPIRA := preload("res://scripts/enemies/curupira.gd")

const ACERTOS := 3
const SOME := 0.5                # s da poeira
const TRILHA := 0.95             # s para a trilha aparecer inteira
const LER := 0.55                # s a mais para decidir
const AVISO := 0.75
const VULTO := 0.38              # na fase 1 ele nao some de todo
const FOLGA := 235.0             # longe do muro: ele nunca fica atras das pedras
const CORRE_1 := 560.0
const CORRE_2 := 700.0
const TONTO := 3.0
const BATE := 0.35
const PEGADAS := 7
const PASSO := 110.0
const TAM_PEGADA := 2.1
const PEDRAS := 3
const PEDRA_AVISO := 0.7
const ALTO_PEDRA := 620.0

var arena_esq := 0.0
var arena_dir := 1920.0
var piso_y := 980.0
var nicho := Vector2.ZERO

var estado := "espera"           # espera | fase1 | fase2 | final | curado
var acertos := 0
var lado := 1.0                  # de que lado ele vem agora (-1 esquerda, 1 direita)
var trilhas: Array = []          # [{"pos": Array, "dedos": float, "real": bool, "y": float}]
var _trilha_t := 0.0
var _revelada := false
var _respondeu := false
var _nicho_luz := 0.0
var _rearmar := 0.0
var _gen := 0
var _player: Node2D
var _cur: Node2D
var _muros: Array = []
var _tex_pegada: Texture2D

func _ready() -> void:
	_cur = CURUPIRA.new()
	_cur.position = Vector2((arena_esq + arena_dir) / 2.0 + 260.0, piso_y)
	add_child(_cur)
	_cur.bicado.connect(_ao_bicar)
	var c := "res://assets/art/curupira/pegada_placeholder.png"
	if ResourceLoader.exists(c):
		_tex_pegada = load(c)
	if GameState.data.get("grota_curada", false):
		estado = "curado"
		_nicho_luz = 1.0
		_cur.position = Vector2(nicho.x - 110.0, piso_y)
		_cur.pose = "calmo"
		_cur.olhando = 1.0
	else:
		_muro(arena_dir)

func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player.morreu.connect(_ao_morrer)
		_player.assobiou.connect(_ao_assobiar)
	_trilha_t += delta
	_rearmar = maxf(0.0, _rearmar - delta)
	if estado == "espera" and _rearmar <= 0.0 and _player.global_position.x > arena_esq + 240.0 \
			and _player.global_position.x < arena_dir and absf(_player.global_position.y - piso_y) < 600.0:
		_iniciar()
	queue_redraw()

func _agora_gen(g: int) -> bool:
	return g == _gen and is_inside_tree()

func _esperar(s: float, g: int) -> bool:
	await get_tree().create_timer(s, false).timeout
	return _agora_gen(g)

func _progresso(fase: int, feitos: int) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.luta_progresso(fase, feitos, "Saia da frente: ele bate na pedra e fica tonto" if fase == 1 else "O Assobio mostra a trilha verdadeira")

# ---------- inicio e reinicio ----------
func _iniciar() -> void:
	_gen += 1
	estado = "fase1"
	acertos = 0
	_muro(arena_esq)
	var nivel := get_parent()
	if nivel.has_method("travar_camera"):
		nivel.travar_camera(arena_esq)
	_progresso(1, 0)
	_luta(_gen)

func _ao_morrer() -> void:
	if estado != "fase1" and estado != "fase2":
		return
	_gen += 1
	estado = "espera"
	_rearmar = 2.0
	_progresso(0, 0)
	trilhas.clear()
	_abrir(arena_esq)
	_cur.modulate.a = 1.0
	_cur.vulneravel = false
	_cur.ferindo(false)
	_cur.pose = "parado"
	_cur.position = Vector2((arena_esq + arena_dir) / 2.0 + 260.0, piso_y)

## Pedras fecham a arena. Cada muro e um corpo solido com a arte das pedras.
func _muro(x: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 420)
	cs.shape = r
	cs.position = Vector2(0, -210)
	sb.add_child(cs)
	sb.position = Vector2(x, piso_y)
	var c := "res://assets/art/grota_muro_placeholder.png"
	if ResourceLoader.exists(c):
		var s := Sprite2D.new()
		s.texture = load(c)
		s.position = Vector2(0, -s.texture.get_height() / 2.0 + 10.0)
		sb.add_child(s)
	else:
		for i in 5:
			var p := Polygon2D.new()
			var w := 44.0 - i * 4.0
			p.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(-w + 8, -84), Vector2(w - 6, -80), Vector2(w, 0)])
			p.position = Vector2(sin(i * 2.1) * 8.0, -i * 80.0)
			p.color = Color(0.24, 0.27, 0.29).lightened(0.04 * (i % 3))
			sb.add_child(p)
	add_child(sb)
	move_child(sb, 0)        # atras do Curupira
	sb.set_meta("x", x)
	_muros.append(sb)

func _abrir(x: float) -> void:
	for m in _muros.duplicate():
		if is_equal_approx(m.get_meta("x"), x):
			_muros.erase(m)
			m.get_child(0).set_deferred("disabled", true)
			var t := create_tween()
			t.tween_property(m, "modulate:a", 0.0, 0.5)
			t.parallel().tween_property(m, "position:y", piso_y + 60.0, 0.5)
			t.tween_callback(m.queue_free)
	var nivel := get_parent()
	if x == arena_esq and nivel.has_method("soltar_camera"):
		nivel.soltar_camera()

# ---------- a luta ----------
func _luta(g: int) -> void:
	if not await _esperar(0.6, g):
		return
	while estado == "fase1" or estado == "fase2":
		if not await _ciclo(g):
			return

## Some, deixa a trilha, corre, bate na pedra e fica tonto. Devolve false se a luta foi cancelada.
func _ciclo(g: int) -> bool:
	var fase := estado
	_poeira(_cur.position)
	_cur.ferindo(false)
	_cur.create_tween().tween_property(_cur, "modulate:a", VULTO if fase == "fase1" else 0.0, SOME)
	if not await _esperar(SOME, g):
		return false
	lado = 1.0 if randf() < 0.5 else -1.0
	_deixar_trilhas(fase)
	var de := _borda(lado)
	if fase == "fase1":       # o vulto anda ate a beira: da para ver de que lado ele vem
		_cur.pose = "corre"
		_cur.olhando = signf(de - _cur.position.x) if absf(de - _cur.position.x) > 4.0 else -lado
		_cur.create_tween().tween_property(_cur, "position:x", de, TRILHA + LER * 0.6)
	if not await _esperar(TRILHA + LER + (0.45 if fase == "fase2" else 0.0), g):
		return false
	_cur.position = Vector2(de, piso_y)
	_cur.olhando = -lado
	_cur.pose = "aviso"       # abaixa o corpo: a hora de sair da frente
	_cur.create_tween().tween_property(_cur, "modulate:a", 1.0, AVISO * 0.6)
	_poeira(_cur.position)
	if not await _esperar(AVISO, g):
		return false
	_cur.ferindo(true)
	_cur.pose = "corre"
	var vel := CORRE_1 if fase == "fase1" else CORRE_2
	if not await _correr(-lado, vel, g):
		return false
	if fase == "fase2":     # vira e volta
		_cur.olhando = lado
		_poeira(_cur.position)
		if not await _esperar(0.25, g):
			return false
		if not await _correr(lado, vel, g):
			return false
	trilhas.clear()
	_cur.ferindo(false)
	_cur.pose = "bate"        # da de cara na pedra e cambaleia
	_cur.vulneravel = true
	Impacto.faiscas(get_parent(), _cur.global_position + Vector2(_cur.olhando * 30.0, -90), Color(0.8, 0.85, 0.8), 12, 220.0)
	Impacto.tremer(get_viewport(), 5.0, 0.2)
	if fase == "fase2":
		_pedras(g)
	var n := acertos
	var t := 0.0
	while t < TONTO and acertos == n and estado == fase:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return false
		t += get_physics_process_delta_time()
		if t > BATE:
			_cur.pose = "tonto"
	_cur.vulneravel = false
	_cur.pose = "parado"
	if estado == "final":
		_final(g)
		return false
	return true

func _borda(l: float) -> float:
	return arena_dir - FOLGA if l > 0.0 else arena_esq + FOLGA

func _correr(dir: float, vel: float, g: int) -> bool:
	var ate := _borda(dir)
	while absf(_cur.position.x - ate) > 2.0:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return false
		_cur.position.x = move_toward(_cur.position.x, ate, vel * get_physics_process_delta_time())
	return true

## Dedos apontam para o lado contrario ao de onde ele esta: os pes sao virados para tras.
func _deixar_trilhas(fase: String) -> void:
	trilhas.clear()
	_trilha_t = 0.0
	_revelada = false
	var meio: float = clampf(_player.global_position.x, arena_esq + 520.0, arena_dir - 520.0)
	trilhas.append(_trilha(meio, -lado, true, 0.0))
	if fase == "fase2":
		trilhas.append(_trilha(meio, lado, false, 26.0))
		if randf() < 0.5:     # a falsa ora na frente, ora atras
			trilhas[0]["y"] = 26.0
			trilhas[1]["y"] = 0.0

func _trilha(meio: float, dedos: float, real: bool, dy: float) -> Dictionary:
	var pos := []
	for i in PEGADAS:
		pos.append(meio + (i - (PEGADAS - 1) / 2.0) * PASSO * -dedos)   # ele anda para o lado do calcanhar
	return {"pos": pos, "dedos": dedos, "real": real, "y": dy}

## Pedras do teto: a sombra avisa, depois caem.
func _pedras(g: int) -> void:
	for i in PEDRAS:
		var x: float = clampf(_player.global_position.x + (i - 1) * 210.0, arena_esq + 80.0, arena_dir - 80.0)
		_pedra(x)
		if not await _esperar(0.28, g):
			return

func _pedra(x: float) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	cs.shape = c
	a.add_child(cs)
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-22, 6), Vector2(-14, -18), Vector2(8, -22), Vector2(23, -4), Vector2(15, 18), Vector2(-9, 21)])
	p.color = Color(0.32, 0.36, 0.38)
	a.add_child(p)
	a.position = Vector2(x, piso_y - ALTO_PEDRA)
	a.monitoring = false
	a.modulate.a = 0.0
	add_child(a)
	a.body_entered.connect(func(b: Node):
		if b.is_in_group("player"):
			b.levar_dano(1, a.global_position))
	var t := a.create_tween()
	t.tween_property(a, "modulate:a", 1.0, PEDRA_AVISO)
	t.parallel().tween_property(a, "rotation", 0.25, PEDRA_AVISO).set_trans(Tween.TRANS_BOUNCE)
	t.tween_callback(func(): a.monitoring = true)
	t.tween_property(a, "position:y", piso_y - 20.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		a.set_deferred("monitoring", false)
		Impacto.faiscas(get_parent(), a.global_position + Vector2(0, 18), Color(0.6, 0.65, 0.65), 8, 150.0))
	t.tween_property(a, "modulate:a", 0.0, 0.4)
	t.tween_callback(a.queue_free)

func _poeira(pos: Vector2) -> void:
	Impacto.faiscas(get_parent(), pos + Vector2(0, -30), Color(0.55, 0.6, 0.55, 0.8), 14, 130.0)

func _ao_bicar() -> void:
	acertos += 1
	_progresso(1 if estado == "fase1" else 2, acertos)
	if acertos < ACERTOS:
		return
	acertos = 0
	if estado == "fase1":
		estado = "fase2"
		_progresso(2, 0)
	else:
		estado = "final"

## O Assobio acende a trilha verdadeira (fase 2) e, no fim, e a resposta.
func _ao_assobiar() -> void:
	if estado == "fase2" and not trilhas.is_empty():
		_revelada = true
	elif estado == "final":
		_respondeu = true

# ---------- final ----------
func _final(g: int) -> void:
	_progresso(0, 0)
	_cur.ferindo(false)
	_cur.olhando = signf(_player.global_position.x - _cur.position.x)
	if not await _esperar(0.9, g):
		return
	_cur.pose = "assobia"
	_player.afinar(0.8)
	_respondeu = false
	get_tree().call_group("hud", "mostrar_mensagem", "Ele assobia. Responda {whistle}.")
	while not _respondeu:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return
	_player.cena = true
	_player.cena_x = _player.global_position.x
	if not await _esperar(0.7, g):
		return
	# ele conhece essa voz: vai ate o ultimo nicho e limpa a pedra
	_cur.pose = "calmo"
	if not await _esperar(0.8, g):
		return
	var perto := nicho.x - 110.0
	_cur.olhando = signf(perto - _cur.position.x)
	_cur.pose = "corre"
	while absf(_cur.position.x - perto) > 3.0:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return
		_cur.position.x = move_toward(_cur.position.x, perto, 240.0 * get_physics_process_delta_time())
	_cur.olhando = 1.0
	_cur.pose = "calmo"
	create_tween().tween_property(self, "_nicho_luz", 1.0, 1.6)
	if not await _esperar(2.4, g):
		return
	GameState.data["grota_curada"] = true
	GameState.save_game()
	_player.cena = false
	estado = "curado"
	_abrir(arena_esq)
	_abrir(arena_dir)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var ilustra := "res://assets/art/cena_final_grota_placeholder.png"
	if ResourceLoader.exists(ilustra):
		hud.mostrar_lembranca([], load(ilustra))
		await hud.lembranca_fechada
	hud.mostrar_final("De quem é o nome que ninguém apagou?")

# ---------- desenho ----------
func _draw() -> void:
	for tr in trilhas:
		for i in PEGADAS:
			var k := clampf((_trilha_t - i * TRILHA / PEGADAS) / 0.12, 0.0, 1.0)
			if k <= 0.0:
				continue
			var cor := Color(0.78, 0.82, 0.74, 0.85 * k)
			if _revelada:
				cor = Color(0.5, 1.0, 0.85, k) if tr["real"] else Color(0.5, 0.5, 0.5, 0.18 * k)
			_pegada(Vector2(tr["pos"][i], piso_y - 4.0 + tr["y"] + (8.0 if i % 2 == 0 else 0.0)), tr["dedos"], cor)
	if _nicho_luz > 0.0:
		for r in [64.0, 42.0, 22.0]:
			draw_circle(nicho, r, Color(0.5, 1.0, 0.85, 0.10 * _nicho_luz))

## Pegada descalca vista de lado no chao: calcanhar redondo e cinco dedos para o lado "dedos".
func _pegada(p: Vector2, dedos: float, cor: Color) -> void:
	if _tex_pegada != null:
		draw_set_transform(p, 0.0, Vector2(-dedos, 1.0) * TAM_PEGADA)      # a arte aponta para a esquerda
		draw_texture(_tex_pegada, -_tex_pegada.get_size() / 2.0, cor)
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2(-12 * dedos, 0), 9.0, cor)
	draw_circle(Vector2(2 * dedos, 0), 11.0, cor)
	for i in 5:
		draw_circle(Vector2((15.0 - absf(i - 1.0) * 1.5) * dedos, -12.0 + i * 6.0), 4.0 - i * 0.4, cor)
	draw_set_transform(Vector2.ZERO)
