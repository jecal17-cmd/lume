extends Node2D
## A volta a Fenda (docs/15, "O final, na ordem"): a Lume devolve o canto a presa. Ela canta, e cada nota
## apaga a lamparina: e aqui que se entende o que apagou as chamas. A Lume pede, por gestos, que nao cantem
## nesta floresta; os dois vao para casa. O Boitata reacende a lamparina, e a floresta acorda.
## Com os 12 ecos, a ave grande de luz se despede antes de a luz subir.
## Quem cria este no e a fenda_luta.gd (curada), com a bolha ja encontrada.

const PERTO := 620.0
const ECOS_TODOS := 12
const CHEFE := preload("res://scripts/enemies/chefe_corpo.gd")

var luta: Node2D                 # fenda_luta.gd
var _player: Node2D
var _comecou := false
var _boi: Node2D
var _notas: Array = []           # [{"p", "v", "t"}]
var _faisca := Vector2.INF
var _ave := 0.0
var _ave_sobe := 0.0
var _coluna := 0.0
var _t := 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	for n in _notas.duplicate():
		n["t"] += delta
		n["p"] += n["v"] * delta + Vector2(0, sin(n["t"] * 6.0) * 0.8)
		if n["t"] > 1.5:
			_notas.erase(n)
	queue_redraw()
	if _comecou or not _player.is_on_floor():
		return
	var chao: Vector2 = luta.poleiros["chao"]
	if absf(_player.global_position.x - chao.x) < PERTO and absf(_player.global_position.y - chao.y) < 200.0:
		_comecou = true
		_encenar()

func _esperar(s: float) -> void:
	await get_tree().create_timer(s, false).timeout

func _luz(n: int) -> void:
	_player.light = clampi(n, 1, _player.max_light)
	_player.light_changed.emit(_player.light, _player.max_light)

func _encenar() -> void:
	var chao: Vector2 = luta.poleiros["chao"]
	var galho: Vector2 = luta.poleiros["galho"]
	var chefe = luta._chefe
	var presa: Sprite2D = luta._presa
	var bolha = get_tree().get_first_node_in_group("bolha_canto")
	_player.cena = true
	_player.cena_x = chao.x - 280.0
	_player.restaurar_luz()
	await _esperar(1.3)
	# os dois acordam e descem do galho
	luta._dormindo.visible = false
	chefe.position = galho
	chefe.visible = true
	chefe.saltar(chao, "ouvindo")
	presa.position = galho
	presa.visible = true
	luta._presa_presa = false
	luta._textura_pes(presa, luta.TEX_SOLTO)
	luta._voar_presa(galho, chao + Vector2(170.0, 0.0))
	await _esperar(2.2)
	chefe.olhar_para(_player.global_position.x)
	# a bolha vai sozinha ate a presa e se abre
	_player.cena_textura = _player.TEX_ASSOBIO
	if bolha != null:
		var t := create_tween()
		t.tween_property(bolha, "global_position", presa.global_position + Vector2(0, -150), 1.8).set_trans(Tween.TRANS_SINE)
		await t.finished
		Impacto.faiscas(get_parent(), bolha.global_position, Color(0.8, 0.75, 1.0), 26, 240.0)
		bolha.queue_free()
	_player.cena_textura = null
	chefe.olhar_para(presa.global_position.x)
	await _esperar(0.9)
	# o canto volta, inteiro. Cada nota apaga a lamparina
	var passo := ceili((_player.max_light - 1) / 3.0)
	for i in 3:
		_cantar(i, presa.global_position + Vector2(0, -90))
		await _esperar(0.85)
		_luz(_player.light - passo)
		_player._anel_apagando()
	await _esperar(1.2)
	# a presa se cala. A Lume ergue a lamparina quase apagada
	_player.cena_textura = _player.TEX_ASSOBIO
	await _esperar(1.6)
	chefe.olhar_para(_player.global_position.x)
	chefe.inclinar()
	create_tween().tween_property(presa, "rotation", deg_to_rad(-12.0), 0.3)
	await _esperar(1.4)
	_player.cena_textura = null
	# vao para casa
	presa.rotation = 0.0
	luta._asa_presa.visible = true
	luta._bate_asa = true
	var longe := Vector2(luta.arena_esq - 900.0, luta.piso_y - 1100.0)
	chefe.saltar(longe, "salto", 2.6, 120.0)
	create_tween().tween_method(luta._quadro_voo_presa.bind(presa.position, longe + Vector2(220, 60), 1.0), 0.0, 1.0, 2.9)
	await _esperar(2.9)
	chefe.visible = false
	presa.visible = false
	luta._bate_asa = false
	await _esperar(0.6)
	# o guardiao veio atras da luz que conhece
	_boi = CHEFE.new()
	_boi.nome = "boitata"
	_boi.tam = Vector2(10, 10)
	_boi.altura_arte = 380.0
	_boi.passo_quadros = 6
	_boi.fps = 8.0
	_boi.position = Vector2(chao.x + 260.0, chao.y)
	_boi.modulate.a = 0.0
	_boi.olhando = -1.0
	add_child(_boi)
	create_tween().tween_property(_boi, "modulate:a", 1.0, 1.4)
	Impacto.faiscas(get_parent(), _boi.global_position + Vector2(0, -60), Color(1.0, 0.55, 0.2), 24, 200.0)
	await _esperar(2.2)
	_faisca = _boi.position + Vector2(-140, -300)
	var tf := create_tween()
	tf.tween_property(self, "_faisca", _player.global_position + Vector2(10, -10), 1.5).set_trans(Tween.TRANS_SINE)
	await tf.finished
	_faisca = Vector2.INF
	Impacto.faiscas(get_parent(), _player.global_position, Color(1.0, 0.8, 0.4), 20, 180.0)
	for i in range(_player.light, _player.max_light + 1):
		_luz(i)
		await _esperar(0.16)
	await _esperar(0.8)
	if GameState.data["echoes"].size() >= ECOS_TODOS:
		await _despedida()
	create_tween().tween_property(self, "_coluna", 1.0, 1.6)
	get_tree().call_group("jogo", "amanhecer", 3.0)
	for i in 9:
		luta._som_nota.pitch_scale = [1.0, 1.25, 1.5, 1.12, 1.68, 2.0, 1.33, 1.5, 1.88][i]
		luta._som_nota.volume_db = -10.0
		luta._som_nota.play()
		await _esperar(0.34)
	GameState.data["final_feito"] = true
	GameState.save_game()
	create_tween().tween_property(self, "_coluna", 0.0, 1.2)
	_player.cena = false
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var arte := "res://assets/art/cena_final_floresta_placeholder.png"
	if ResourceLoader.exists(arte):
		hud.mostrar_lembranca([], load(arte))
		await hud.lembranca_fechada
	hud.mostrar_creditos()
	await hud.creditos_fechados
	hud.mostrar_final("Os cantos voltaram para casa.")

## A mae da Lume sai da lamparina, abre as asas em volta dela e sobe com a luz.
func _despedida() -> void:
	_player.cena_textura = _player.TEX_ASSOBIO
	var t := create_tween()
	t.tween_property(self, "_ave", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	await _esperar(5.0)
	var s := create_tween()
	s.tween_property(self, "_ave_sobe", 1.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	s.parallel().tween_property(self, "_ave", 0.0, 1.2).set_delay(1.4)
	await s.finished
	_player.cena_textura = null

func _cantar(i: int, de: Vector2) -> void:
	luta._som_nota.pitch_scale = luta.TONS[i] * 1.2
	luta._som_nota.volume_db = -3.0
	luta._som_nota.play()
	var d := (_player.global_position + Vector2(0, -20) - de)
	for k in 3:
		_notas.append({"p": to_local(de) + Vector2(k * 16, -k * 14), "v": d / 0.85 * (1.0 - k * 0.1), "t": 0.0})

func _draw() -> void:
	for n in _notas:
		var a := clampf(1.5 - n["t"], 0.0, 1.0)
		draw_circle(n["p"], 11.0, Color(0.8, 0.75, 1.0, 0.9 * a))
		draw_line(n["p"] + Vector2(9, 0), n["p"] + Vector2(9, -34), Color(0.8, 0.75, 1.0, 0.9 * a), 4.0)
	if _faisca != Vector2.INF:
		draw_circle(_faisca, 30.0, Color(1.0, 0.5, 0.15, 0.3))
		draw_circle(_faisca, 14.0, Color(1.0, 0.85, 0.45))
	if _player == null:
		return
	var p := to_local(_player.global_position)
	if _ave > 0.0:
		AveDeLuz.desenhar(self, p + Vector2(0, -150.0 - 700.0 * _ave_sobe), 1.25, _ave, _t)
	if _coluna > 0.0:
		for i in 4:
			var w := 26.0 + i * 34.0
			draw_rect(Rect2(p.x - w, p.y - 1400.0, w * 2.0, 1400.0), Color(1.0, 0.9, 0.6, 0.12 * _coluna))
