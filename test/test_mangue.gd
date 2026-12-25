extends Node
## Area 2, Mangue Calado (docs/07): layout em blocos crus, entrada pela Fenda, trechos de travessia
## com o gancho e o atalho das escoras de volta ao Lodo baixo.
## Uso: godot --headless res://test/test_mangue.tscn

const Dados = preload("res://scripts/systems/dados.gd")

var fails := 0
var game
var p

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _apertar(acao: String, segurar := 0.08) -> void:
	await get_tree().physics_frame
	Input.action_press(acao)
	await _esperar(segurar)
	Input.action_release(acao)

func _por(pos: Vector2) -> void:
	p.gancho.soltar(false)
	p.kill_y = 1e9        # a sala nova ajusta; o teleporte nao conta como queda
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._last_safe = pos
	p.light = p.max_light
	p._invuln = 60.0      # aqui se testa o caminho, nao os bichos
	await _esperar(0.4)

func _no(id: String) -> Node:
	for n in get_tree().get_nodes_in_group("nos_raiz"):
		if n.no_id == id:
			return n
	return null

## Pendura de no em no, na ordem; devolve quantos pegou.
func _corrente(ids: Array) -> int:
	var feitos := 0
	for id in ids:
		var alvo = _no(id)
		p.facing = signi(int(alvo.global_position.x - p.global_position.x)) if absf(alvo.global_position.x - p.global_position.x) > 1.0 else p.facing
		# segura o botao: solta o no anterior e ja lanca ao proximo no ar
		Input.action_release("gancho")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_press("gancho")
		await _esperar(0.7)
		if p.gancho.fase != "pendurada" or p.gancho.alvo != alvo:
			print("  corrente parou em ", id, " fase=", p.gancho.fase, " alvo=", p.gancho.alvo.no_id if p.gancho.alvo else "nenhum", " pos=", p.global_position)
			return feitos
		feitos += 1
	return feitos

## Solta com impulso para a direita, segurando o pulo (planar), ate pousar.
func _soltar_planando(dir := "move_right", segundos := 4.0) -> void:
	Input.action_press(dir)
	Input.action_press("jump")
	var t := 0.0
	await _esperar(0.3)
	Input.action_release("gancho")
	while t < segundos and not p.is_on_floor():
		await _esperar(0.1)
		t += 0.1
	Input.action_release("jump")
	Input.action_release(dir)
	await _esperar(0.2)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	_estrutura()
	GameState.save_path = "user://lume_save_teste_mangue.json"
	GameState.new_game()
	GameState.data["planar"] = true
	GameState.data["fenda_curada"] = true
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.4)
	p = game.player

	# a rachada da Fenda leva ao Mangue (so depois da luta)
	await _por(Vector2(31410, 1670))
	await get_tree().process_frame
	Input.action_press("move_up")
	await _esperar(0.1)
	Input.action_release("move_up")
	await _esperar(1.4)
	ok(GameState.area() == "mangue", "a Fenda leva ao Mangue Calado")
	ok(p.global_position.distance_to(Vector2(330, 1355)) < 80, "chega no alto da Boca da Fenda (%s)" % p.global_position)
	ok(not game.get_node("Musica").playing, "no mangue a musica some")
	await _esperar(0.5)
	ok(p.is_on_floor(), "pisa no chao da chegada")

	# M1 (docs/16): da rachadura ate a lama da M2 so andando, sem pulo e sem cair
	var desce := 0.0
	var no_ar := 0.0
	Input.action_press("move_right")
	while p.global_position.x < 4000.0 and desce < 24.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		desce += dt
		no_ar = 0.0 if p.is_on_floor() else no_ar + dt
		if no_ar > 0.25:
			break
	Input.action_release("move_right")
	ok(p.global_position.x >= 4000.0 and no_ar <= 0.25, "M1: desce andando ate a M2, sem sair do chao (%.1f s, %s)" % [desce, p.global_position])
	ok(absf(p.global_position.y - 1968.0) < 12.0, "M1: chega na altura do chao da M2 (%s)" % p.global_position)
	Input.action_press("move_left")
	desce = 0.0
	while p.global_position.x > 400.0 and desce < 20.0:
		await get_tree().physics_frame
		desce += get_physics_process_delta_time()
	Input.action_release("move_left")
	ok(p.global_position.x <= 400.0, "M1: volta andando ate a rachadura (%.1f s)" % desce)

	# o gancho ainda nao existe: os nos do Lodo baixo ficam fechados
	ok(not _no("no_m2_a").usavel(), "nos do Lodo baixo fechados antes da Raiz-mestra")

	# Raiz-mestra no Ninhal calado
	await _por(Vector2(21800, 2030))
	await _esperar(0.3)
	ok(p.can_gancho, "Raiz-mestra no Ninhal calado libera o gancho")
	get_tree().get_first_node_in_group("hud")._fechar_lembranca()
	get_tree().paused = false

	# M5: aula do gancho, tres nos em fila sobre a agua, depois a outra margem
	await _por(Vector2(25840, 2030))   # beira da margem (chao baixado 38 px: do alto do canto o no ainda alcanca)
	p.facing = 1
	ok(await _corrente(["no_m5_1", "no_m5_2", "no_m5_3"]) == 3, "M5: tres nos em fila")
	await _soltar_planando()
	ok(p.global_position.x > 27600 and p.global_position.y < 2098 and p.light == p.max_light, "M5: chega na ilha sem cair na agua (%s)" % p.global_position)

	# M5: nos escondidos, o Assobio pendurada revela o proximo
	await _por(Vector2(28300, 2030))
	p.facing = 1
	Input.action_press("jump")          # da ponta da margem pintada, pula e lanca o gancho no ar
	await _esperar(0.25)
	Input.action_release("jump")
	ok(await _corrente(["no_m5_4"]) == 1, "M5: no visivel antes dos escondidos")
	await _apertar("whistle")
	await _esperar(0.5)
	ok(_no("no_m5_5").visivel(), "Assobio pendurada revela o no seguinte")
	ok(await _corrente(["no_m5_5"]) == 1, "pega o no revelado")
	await _apertar("whistle")
	await _esperar(0.5)
	ok(await _corrente(["no_m5_6"]) == 1, "e o proximo")
	await _soltar_planando()
	ok(p.global_position.x > 29500 and p.light == p.max_light, "M5: chega depois dos escondidos (%s)" % p.global_position)

	# M7: a corrente mais longa do canal
	await _por(Vector2(44800, 2020))
	ok(await _corrente(["no_m7_c0", "no_m7_c1", "no_m7_c2", "no_m7_c3", "no_m7_c4", "no_m7_c5", "no_m7_c6"]) == 7, "M7: sete nos seguidos")
	await _soltar_planando()
	ok(p.global_position.x > 48600 and p.light == p.max_light, "M7: atravessa o canal (%s)" % p.global_position)

	# M9: gancho e Planar juntos, ate a outra margem
	await _por(Vector2(56775, 2690))
	ok(await _corrente(["no_m9_1"]) == 1, "M9: pega o no da arvore queimada")
	await _soltar_planando("move_right", 12.0)
	ok(p.global_position.x > 58600 and p.light == p.max_light, "M9 (luz %d/%d): solta e plana ate a outra margem (%s)" % [p.light, p.max_light, p.global_position])
	ok(GameState.data["items"].has("pena_queimada"), "M9: pena 5 no caminho de quem plana")

	# M9: do no de cima, o galho alto que leva ao atalho das escoras
	await _por(Vector2(56775, 2690))
	ok(await _corrente(["no_m9_1", "no_m9_2", "no_m9_3"]) == 3, "M9: sobe pelos nos")
	await _soltar_planando()
	ok(p.global_position.x > 58160 and p.global_position.x < 58360 and p.global_position.y < 2045, "M9: plana do no de cima ate a orelha-de-pau do tronco (%s)" % p.global_position)
	# da orelha-de-pau, um pulo planando para a direita ate o galho alto
	Input.action_press("move_right")
	Input.action_press("jump")
	await _esperar(0.3)
	var t9 := 0.0
	while t9 < 3.0 and not p.is_on_floor():
		await _esperar(0.05)
		t9 += 0.05
	Input.action_release("jump")
	await _esperar(0.3)
	Input.action_release("move_right")
	await _esperar(0.2)
	ok(p.global_position.x > 58450 and p.global_position.y < 2085, "M9: chega ao galho alto (%s)" % p.global_position)

	# M11 (docs/16): o galho comprido se anda de ponta a ponta, sem pulo e sem cair (bichos fora do caminho)
	for b in get_tree().get_nodes_in_group("inimigos"):
		var so_bicho: bool = b.get_script() != null and String(b.get_script().resource_path).contains("/enemies/")
		if so_bicho and b is Node2D and (b as Node2D).global_position.x > 59520.0 and (b as Node2D).global_position.y < 2160.0:
			b.queue_free()
	await _por(Vector2(59600, 2030))
	var anda := 0.0
	var no_ar11 := 0.0
	Input.action_press("move_right")
	while p.global_position.x < 66700.0 and anda < 40.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		anda += dt
		no_ar11 = 0.0 if p.is_on_floor() else no_ar11 + dt
		if no_ar11 > 0.25:
			break
	Input.action_release("move_right")
	ok(p.global_position.x >= 66700.0 and no_ar11 <= 0.25, "M11: anda o galho inteiro sem sair dele (%.1f s, %s)" % [anda, p.global_position])

	# M11: tres bicadas abrem o atalho de volta ao Lodo baixo
	await _por(Vector2(66980, 2030))
	p.facing = 1
	for i in 3:
		p._attack_cd = 0.0
		p._atacar()
		await _esperar(0.5)
	ok(GameState.data["segredos"].has("atalho_mangue"), "tres bicadas abrem o atalho das escoras")
	await _esperar(0.8)
	p.global_position = Vector2(67030, 2030)   # entra na passagem aberta (boca da caverna pintada)
	await _esperar(0.3)
	await get_tree().process_frame
	Input.action_press("move_up")
	await _esperar(0.1)
	Input.action_release("move_up")
	await _esperar(0.5)
	ok(p.global_position.distance_to(Vector2(12950, 1278)) < 80, "o atalho leva ao galho alto do Lodo baixo (%s)" % p.global_position)

	# volta as Raizes: o no da laje da sala 2 leva a pena 6
	await _por(Vector2(31410, 1670))
	GameState.data["area"] = "mangue"
	await _por(Vector2(200, 1330))
	await get_tree().process_frame
	Input.action_press("move_up")
	await _esperar(0.1)
	Input.action_release("move_up")
	await _esperar(1.4)
	ok(GameState.area() == "raizes", "a Boca da Fenda volta as Raizes")
	await _por(Vector2(7880, 530))
	p.facing = 1
	ok(await _corrente(["no_r2_laje", "no_r2_laje_b"]) == 2, "sala 2: os nos levam para perto da laje alta")
	await _soltar_planando()
	ok(p.global_position.x > 8800 and p.global_position.y < 380, "sala 2: chega na laje alta (%s)" % p.global_position)
	await _por(Vector2(30450, 1670))
	p.facing = -1
	ok(await _corrente(["no_r8_galho"]) == 1, "sala 8: o no do galho alto")
	await _soltar_planando("move_left")
	ok(p.global_position.x < 30260 and p.global_position.y < 1160, "sala 8: chega ao galho do eco (%s)" % p.global_position)

	print("mangue falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

## O que o docs/07 decide: 11 salas + chefe, Pousos, penas, bichos por sala.
func _estrutura() -> void:
	var lay := Dados.carregar("res://data/mangue_layout.json")
	var salas: Array = lay["salas"]
	ok(salas.size() == 13, "11 salas, o ninhal do chefe e o canal fundo (Mergulho)")
	var pousos := {}
	for po in lay["pousos"]:
		pousos[_sala_de(salas, Vector2(po["x"], po["y"] - 10))] = true
	ok(pousos.keys() == ["m1", "m4", "m7", "m10"], "Pousos em M1, M4, M7 e M10 (%s)" % [pousos.keys()])
	var itens := Dados.carregar("res://data/itens.json")
	var penas := 0
	for it in lay["itens"]:
		if itens.get(it["id"], {}).get("pena", false):
			penas += 1
	ok(penas == 5, "5 penas no mangue (a 6 fica na sala 2)")
	ok(_sala_de(salas, Vector2(lay["raiz_mestra"]["x"], lay["raiz_mestra"]["y"] - 10)) == "m4", "Raiz-mestra no Ninhal calado")
	var conta := {}
	for b in lay["bichos"]:
		var k: String = _sala_de(salas, Vector2(b["x"], b["y"])) + ":" + b["tipo"]
		conta[k] = conta.get(k, 0) + 1
	for m in lay["morcegos"]:
		var k: String = _sala_de(salas, Vector2(m["x"], m["y"])) + ":morcego"
		conta[k] = conta.get(k, 0) + 1
	var esperado := {"m1:aranha": 1, "m1:chama_mare": 1, "m2:aranha": 1, "m2:chama_mare": 2, "m2:lacraia": 1, "m2:maruim": 1,
		"m2:taturana": 1, "m3:baiacu": 2, "m3:maruim": 1, "m3:morcego": 2, "m3:taturana": 1, "m4:chama_mare": 1,
		"m4:maruim": 1, "m5:chama_mare": 2, "m5:maruim": 1, "m5:taturana": 2, "m6:aranha": 1, "m6:chama_mare": 1,
		"m6:lacraia": 1, "m6:maruim": 1, "m6:taturana": 2, "m7:baiacu": 2, "m7:chama_mare": 1, "m7:maruim": 2,
		"m7:morcego": 1, "m7:taturana": 1, "m8:aranha": 1, "m8:chama_mare": 3, "m8:lacraia": 1, "m8:taturana": 1,
		"m9:chama_mare": 1, "m9:maruim": 1, "m9:morcego": 1, "m9:taturana": 1, "m11:morcego": 1, "m11:taturana": 2,
		"m13:medusa": 1, "m13:ostra": 1}
	ok(conta == esperado, "bichos por sala como no docs/07 (%s)" % conta)
	# salas encostadas umas nas outras (nenhuma solta)
	for s in salas:
		var r := Rect2(s["rect"][0], s["rect"][1], s["rect"][2], s["rect"][3])
		var vizinha := false
		for o in salas:
			if o == s:
				continue
			var r2 := Rect2(o["rect"][0], o["rect"][1], o["rect"][2], o["rect"][3])
			if r.grow(2).intersects(r2) and not r.intersects(r2.grow(-2)):
				vizinha = true
		ok(vizinha, "sala %s encosta numa vizinha" % s["id"])

func _sala_de(salas: Array, pos: Vector2) -> String:
	for s in salas:
		if Rect2(s["rect"][0], s["rect"][1], s["rect"][2], s["rect"][3]).has_point(pos):
			return s["id"]
	return "?"
