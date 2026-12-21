extends Node
## Raiz-gancho e agua funda (fase 2, docs/07).
## Uso: godot --headless res://test/test_gancho.tscn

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

## Aperta uma acao no comeco de um quadro (antes do _physics_process da Lume) e solta depois.
func _apertar(acao: String, segurar := 0.08) -> void:
	await get_tree().physics_frame
	Input.action_press(acao)
	await _esperar(segurar)
	Input.action_release(acao)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_gancho.json"
	GameState.areas_path = "res://test/areas/areas_teste.json"
	GameState.new_game()
	GameState.data["area"] = "gancho"
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.4)
	p = game.player
	var hud = get_tree().get_first_node_in_group("hud")
	var nos := get_tree().get_nodes_in_group("nos_raiz")
	ok(nos.size() == 2, "dois nos montados")
	ok(not p.can_gancho and not nos[0].usavel(), "sem a Raiz-mestra o no fica apagado")
	ok(not nos[1].visivel(), "no escondido nao aparece")
	ok(not _botao(hud).visible, "botao do gancho escondido antes do poder")

	# agua funda: volta ao ultimo chao seguro e apaga 1 de luz
	p.global_position = Vector2(700, 860)
	await _esperar(0.6)
	var luz_antes: int = p.light
	p.global_position = Vector2(1000, 860)
	await _esperar(0.5)
	ok(p.light == luz_antes - 1, "agua funda apaga 1 de luz (%d -> %d)" % [luz_antes, p.light])
	ok(p.global_position.x < 800.0 and p.global_position.y < 900.0, "volta ao chao seguro (%s)" % p.global_position)

	# Raiz-mestra
	p.global_position = Vector2(400, 860)
	await _esperar(0.3)
	ok(p.can_gancho and GameState.data["gancho"], "Raiz-mestra libera o gancho")
	ok(GameState.data["items"].has("raiz_mestra"), "Raiz-mestra no registro")
	ok(_botao(hud).visible, "botao do gancho aparece")
	hud._fechar_lembranca()
	get_tree().paused = false
	await _esperar(0.3)

	# lancar, ser puxada, ficar pendurada
	p.global_position = Vector2(760, 860)
	p.facing = 1
	await _esperar(0.3)
	ok(p.gancho.melhor_no() == nos[0], "mira o no a frente")
	# so um toque: termina a viagem ate o no e cai (pedido do Jean, 19/12)
	await _apertar("gancho")
	await _esperar(0.6)
	ok(p.gancho.fase == "" and p.velocity.y > 0.0, "toque no gancho: chega ao no e cai (%s)" % p.gancho.fase)
	p.global_position = Vector2(760, 860)
	p.velocity = Vector2.ZERO
	await _esperar(0.5)
	# segurando o botao: fica pendurada
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.6)
	ok(p.gancho.fase == "pendurada", "pendurada no no (%s)" % p.gancho.fase)
	ok(absf(p.global_position.distance_to(nos[0].global_position) - p.gancho.PENDURADA.y) < 4.0 and p.global_position.y > nos[0].global_position.y, "presa na raiz, abaixo do no")
	await _esperar(0.5)
	ok(p.gancho.fase == "pendurada" and p.light == luz_antes - 1, "fica pendurada sobre a agua sem cair")

	# soltar com impulso: chega a outra margem
	Input.action_press("move_right")
	await _apertar("jump")
	ok(p.gancho.fase == "" and p.velocity.y < -400.0, "pulo solta com impulso (vy=%d)" % p.velocity.y)
	Input.action_release("gancho")
	await _esperar(1.3)
	Input.action_release("move_right")
	ok(p.is_on_floor() and p.global_position.x > 1300.0 and p.light == luz_antes - 1, "impulso leva a outra margem (%s)" % p.global_position)

	# no escondido: o Assobio revela
	p.global_position = Vector2(1900, 860)
	p.facing = 1
	await _esperar(0.4)
	ok(p.gancho.melhor_no() == null, "no escondido nao pega")
	await _apertar("whistle")
	await _esperar(0.5)
	ok(nos[1].visivel() and nos[1].usavel(), "Assobio revela o no")
	ok(GameState.data["segredos"].has("no_b"), "no revelado fica salvo")
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.7)
	ok(p.gancho.fase == "pendurada" and p.gancho.alvo == nos[1], "gancho pega o no revelado")
	await _apertar("move_down")
	await _esperar(0.6)
	ok(p.gancho.fase == "" and p.is_on_floor(), "baixo solta sem impulso")
	# soltar o botao pendurada tambem solta e cai
	Input.action_release("gancho")
	p.global_position = Vector2(1900, 860)
	await _esperar(0.4)
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.7)
	var pendurou: bool = p.gancho.fase == "pendurada"
	Input.action_release("gancho")
	await _esperar(0.2)
	ok(pendurou and p.gancho.fase == "" and p.velocity.y > 0.0, "soltar o botao solta e cai")
	# o polegar desliza do gancho ao pulo: o pulo logo depois de soltar ainda da o impulso
	p.global_position = Vector2(1900, 860)
	await _esperar(0.4)
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.7)
	pendurou = p.gancho.fase == "pendurada"
	Input.action_release("gancho")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _apertar("jump")
	ok(pendurou and p.velocity.y < -400.0, "pulo logo apos soltar ainda impulsiona (vy=%d)" % p.velocity.y)
	ok(p.gancho._graca == 0.0, "a folga se gasta no pulo")
	# soltar sem pular: a folga acaba sozinha e nao fica um pulo guardado
	p.global_position = Vector2(1900, 860)
	await _esperar(0.4)
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.7)
	Input.action_release("gancho")
	await _esperar(0.3)
	ok(p.gancho._graca <= 0.0, "a folga dura menos de 0,3 s")

	print("gancho falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

func _botao(hud) -> TouchScreenButton:
	for d in hud._botoes:
		if d["node"].action == "gancho":
			return d["node"]
	return null
