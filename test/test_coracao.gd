extends Node2D
## Area 7, Coracao do Eco Profundo (docs/15): bichos, cantos banidos, o Guardiao de Brasa e a bolha.
## Uso: godot --headless res://test/test_coracao.tscn

var fails := 0
var game
var p

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_coracao.json"
	GameState.new_game()
	for f in ["planar", "gancho", "mergulho", "brasa", "fenda_curada", "grota_curada", "mata_curada", "mares_curada", "sertao_curado"]:
		GameState.data[f] = true
	GameState.data["area"] = "sertao"
	await _abrir_jogo()
	await _chegada()
	await _bichos()
	await _cantos()
	await _boitata()
	await _bolha()
	print("coracao falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _abrir_jogo() -> void:
	get_tree().paused = false
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _quadros(20)
	p = game.player
	p._invuln = 999.0

func _por(pos: Vector2, espera := 14) -> void:
	p.gancho.soltar(false)
	p.kill_y = 1e9
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._last_safe = pos
	p.light = p.max_light
	await _quadros(espera)

func _bicho(nome: String, perto: Vector2):
	var melhor = null
	for b in get_tree().get_nodes_in_group("inimigos"):
		if b.get("nome") == nome and (melhor == null or b.global_position.distance_to(perto) < melhor.global_position.distance_to(perto)):
			melhor = b
	return melhor

func _entrar_porta(x: Vector2) -> void:
	await _por(x)
	Input.action_press("move_up")
	await _quadros(4)
	Input.action_release("move_up")
	await _quadros(90)

func _chegada() -> void:
	await _entrar_porta(Vector2(36300, 2010))
	ok(GameState.area() == "coracao", "a descida fria leva ao Coracao")
	ok(p.is_on_floor() and p.global_position.x < 600, "chega na Boca quente (%s)" % p.global_position)

func _bichos() -> void:
	var s = _bicho("salamandra", Vector2(2300, 950))
	await _por(Vector2(1800, 940), 2)
	var viu := false
	for i in 200:
		await _quadros(1)
		viu = viu or s.estado() == "incha"
		if not get_tree().get_nodes_in_group("brasas_cuspidas").is_empty():
			break
	ok(viu and s.estado() == "vazia", "a salamandra incha e cospe")
	p._invuln = 0.0
	p._protegida.clear()
	p.light = p.max_light
	await _quadros(80)
	ok(p.light == p.max_light - 1, "a brasa cai onde a Lume estava (luz %d)" % p.light)
	p._invuln = 999.0
	s.atordoar(2.0)
	ok(s.estado() == "soluco", "Assobio: ela engole a brasa")

	var f = _bicho("fagulha", Vector2(4650, 420))
	await _por(Vector2(4700, 640), 2)
	var est := {}
	for i in 150:
		p.global_position = Vector2(4700, 640)
		p.velocity = Vector2.ZERO
		await _quadros(1)
		est[f.estado()] = true
		if f.estado() == "volta":
			break
	ok(est.has("aviso") and est.has("risco") and f.estado() == "volta" and not f.pode_ferir(), "fagulha avisa, risca e volta fraca (%s)" % [est.keys()])
	f.atordoar(2.0)
	ok(f.estado() == "dorme", "Assobio: a fagulha dorme")

	var j = _bicho("jabuti", Vector2(7300, 940))
	await _por(Vector2(j.global_position.x - 150.0, 940), 3)
	j._dir = -1.0
	ok(j.pode_levar_bicada(), "jabuti: a cabeca leva bicada")
	j._dir = 1.0
	ok(not j.pode_levar_bicada(), "por tras o casco apara")
	j.atordoar(2.0)
	ok(not j.pode_ferir(), "Assobio: ele se recolhe e o casco apaga")
	await _por(j.global_position + Vector2(0, -110), 30)
	ok(p.is_on_floor() and p.global_position.y < j.global_position.y - 30.0, "o casco aguenta a Lume em cima")

func _cantos() -> void:
	await _por(Vector2(19650, -150), 20)
	p._assobiar()
	await _quadros(30)
	ok(get_tree().get_nodes_in_group("bolhas_banidas").any(func(b): return b.acesa()), "o Assobio acende um canto banido")
	ok(get_tree().get_nodes_in_group("bolhas_banidas").size() == 12, "doze cantos na sala")

func _boitata() -> void:
	GameState.set_checkpoint("pouso_k7", Vector2(24500, -150))
	var luta = game.nivel.get_node("BoitataLuta")
	await _por(Vector2(25600, -140))
	ok(luta.estado == "fase1" and p.cena, "ela tenta falar com ele antes")
	Engine.time_scale = 3.0
	var t := 0
	while luta._sopro <= 0.0 and t < 1200:
		await _quadros(1)
		t += 1
	ok(luta._sopro > 0.0, "ele sopra fogo rente ao chao")
	await _bicar(luta, 3)
	ok(luta.estado == "fase2", "tres bicadas: fase 2 (%s)" % luta.estado)
	var altos := {}
	t = 0
	while not luta._b.vulneravel and t < 3000:
		if not luta._risco.is_empty():
			altos[luta._risco["y"]] = true
		p.light = 5
		await _quadros(1)
		t += 1
	ok(altos.size() == 2, "riscos baixos e altos (%s)" % [altos.keys()])
	luta._b.levar_dano(1, p.global_position)
	ok(p.light == 6 or p.light == p.max_light, "a lamparina responde ao fogo dele (%d)" % p.light)
	await _bicar(luta, 2)
	ok(luta.estado == "fase3", "mais duas: fase 3 (%s)" % luta.estado)
	ok(not p.garca and p.forca_bicada() == 1, "na luta ela ainda e a Lume pequena e preta")
	var faltam := []
	for v in p.get_script().get_script_constant_map().values():
		for tex in (v if v is Array else [v]):
			if tex is Texture2D and tex.resource_path.contains("/lume_") and not tex.resource_path.contains("ondas") and not tex.resource_path.contains("pendurada"):   # pendurada no gancho ela usa os quadros do cipo
				if not p._garca_de(tex).resource_path.contains("/garca/"):
					faltam.append(tex.resource_path.get_file())
	ok(faltam.is_empty(), "todo quadro da Lume tem o da garca (faltam %s)" % [faltam])
	t = 0
	while luta._aneis.is_empty() and t < 600:
		await _quadros(1)
		t += 1
	ok(not luta._aneis.is_empty(), "aneis de fogo com uma falha")
	ok(not luta._b.vulneravel, "a bicada nao serve mais")
	for i in 3:
		t = 0
		while luta._b.pose != "roubando" and t < 900:
			await _quadros(1)
			t += 1
		p.light = p.max_light
		p.brasa.apagar()
		p.global_position = luta._b.global_position + Vector2(-190, -40)
		p.brasa.acender()
		await _quadros(6)
		p.brasa.apagar()
	ok(luta.estado == "final", "a Brasa o faz parar tres vezes (%s)" % luta.estado)
	t = 0
	while not GameState.data["coracao_curado"] and t < 1800:
		await _quadros(1)
		t += 1
	ok(GameState.data["coracao_curado"], "ele baixa a cabeca e os cantos sobem")
	ok(p.garca and GameState.data["garca"], "depois da luta ela se descobre na ave branca dos ecos")
	await _quadros(2)
	ok(p.sprite.texture.resource_path.contains("/garca/"), "os quadros sao da garca (%s)" % p.sprite.texture.resource_path)
	ok(p.forca_bicada() == 2, "a bicada da Lume evoluida vale 2")
	Engine.time_scale = 1.0
	get_tree().paused = false
	await _quadros(60)
	ok(luta._muros.is_empty() and not p.cena, "a passagem abre")

	GameState.data["coracao_curado"] = false
	game.queue_free()
	await _quadros(3)
	await _abrir_jogo()
	luta = game.nivel.get_node("BoitataLuta")
	await _por(Vector2(25600, -140))
	await _quadros(160)
	luta.acertos = 2
	p._morrer()
	await _quadros(10)
	ok(luta.estado == "espera" and luta._muros.size() == 1 and luta._aneis.is_empty(), "morrer zera a luta")
	await _quadros(130)
	ok(p.global_position.distance_to(Vector2(24500, -150)) < 140, "renasce no Pouso (%s)" % p.global_position)
	GameState.data["coracao_curado"] = true

func _bolha() -> void:
	ok(not GameState.data["bolha_canto"], "a bolha espera")
	await _por(Vector2(29200, -180), 6)
	ok(GameState.data["bolha_canto"], "a Lume leva a bolha que nao abre")
	await _por(Vector2(29500, -140), 60)
	var b = get_tree().get_nodes_in_group("bolha_canto")
	ok(b.size() == 1 and b[0].global_position.distance_to(p.global_position) < 160.0, "ela acompanha a Lume")
	await _entrar_porta(Vector2(29900, -130))
	ok(GameState.area() == "raizes" and p.global_position.distance_to(Vector2(30360, 1650)) < 200.0, "a saida da na Fenda (%s)" % p.global_position)
	await _quadros(30)
	ok(get_tree().get_first_node_in_group("bolha_canto").global_position.distance_to(p.global_position) < 200.0, "a bolha veio junto")

func _bicar(luta, n: int) -> void:
	var feitos := 0
	var t := 0
	while feitos < n and t < 9000:
		p.light = p.max_light
		if luta._b.vulneravel:
			luta._b.levar_dano(1, p.global_position)
			feitos += 1
		await _quadros(1)
		t += 1
	await _quadros(4)
