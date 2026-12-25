extends Node
## Cipos nos dois sentidos (pedido do Jean, 20/12): de pe no galho, para baixo agarra e desce; subindo,
## a Lume volta ao galho. E a saida do chao na luta do soco, so andando e pulando pelas raizes.
## Uso: godot --headless res://test/test_cipos.tscn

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

func _por(pos: Vector2) -> void:
	p.kill_y = 1e9
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._invuln = 60.0
	game.nivel._process(0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_cipos.json"
	for area in ["mangue", "grota"]:
		GameState.new_game()
		GameState.data["area"] = area
		for k in ["planar", "gancho", "mergulho", "brasa"]:
			GameState.data[k] = true
		game = load("res://scenes/game.tscn").instantiate()
		add_child(game)
		await _esperar(0.4)
		p = game.player
		for c in game.nivel.layout["cipos"]:
			await _cipo(area, c)
		if area == "mangue":
			await _raizes_do_soco()
		game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("cipos falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _cipo(area: String, c: Dictionary) -> void:
	var alt: float = c.get("altura", 288)
	var topo: float = c["y"] - alt / 2.0
	var nome := "%s, cipo em %d" % [area, c["x"]]
	# o galho fica em cima do cipo ou encostado nele; sem galho (cipo no meio de um vao), agarra no ar
	var y0 := INF
	for dx in [0.0, 35.0, -35.0]:
		await _por(Vector2(c["x"] + dx, topo - 70.0))
		await _esperar(0.35)
		if p.is_on_floor() and p.global_position.y < topo + 30.0:
			y0 = p.global_position.y
			break
	if y0 == INF:
		await _por(Vector2(c["x"], topo - 30.0))
		y0 = topo - 27.0
	Input.action_press("move_down")
	await _esperar(1.0)
	Input.action_release("move_down")
	ok(p.global_position.y > y0 + 90.0 and absf(p.global_position.x - c["x"]) < 6.0,
		"%s: para baixo desce pelo cipo (%d -> %s)" % [nome, y0, p.global_position])
	var ate := minf(alt / 100.0, 9.0) + 1.5
	Input.action_press("move_up")
	var t := 0.0
	while t < ate and not (p.is_on_floor() and p.global_position.y < y0 + 8.0):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	Input.action_release("move_up")
	await _esperar(0.4)   # o impulso do cipo para o galho
	ok(p.global_position.y < y0 + 12.0, "%s: para cima volta ao galho (%s)" % [nome, p.global_position])

## Sem gancho: do chao da arena, andando pela raiz, ate a raiz alta e ate o ninho.
func _raizes_do_soco() -> void:
	var luta = game.nivel.get_node("SocoLuta")
	luta.set_physics_process(false)   # so o cenario, sem a luta
	for lado in [["move_right", luta.arena_esq - 20.0, "a raiz alta da esquerda"], ["move_right", luta.ninho.x - 850.0, "o ninho"]]:
		await _por(Vector2(lado[1], 3110))
		var alto := 9999.0
		Input.action_press(lado[0])
		var t := 0.0
		while t < 4.0 and alto > 2740.0:
			if p.is_on_floor():
				alto = minf(alto, p.global_position.y)
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		Input.action_release(lado[0])
		ok(alto <= 2740.0, "soco: andando da para subir ate %s (y %d)" % [lado[2], alto])
