extends Node
## Luta do soco-boi (docs/07): bote e bico preso, mare com nos, final com o Assobio baixinho,
## e morrer recomeca do zero. Uso: godot --headless res://test/test_soco.tscn

var fails := 0
var game
var p
var luta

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

## Espera o aviso, sai da linha do bote e, com o bico preso, bica a cabeca.
func _ciclo(nome: String) -> void:
	var t := 0.0
	while luta._soco.pose != "aviso" and t < 10.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var antes: int = luta.acertos
	p.light = p.max_light
	p._invuln = 1.0          # a esquiva: o bote passa
	await _esperar(0.7)
	ok(luta._soco.pose == "preso" and luta._soco.vulneravel, "%s: errou e o bico ficou preso (%s, %s)" % [nome, luta._soco.pose, luta.estado])
	var cab: Vector2 = luta._soco.cabeca_global()
	_por(cab + Vector2(-50, 0))
	p.facing = 1
	p._attack_cd = 0.0
	p._atacar()
	await _esperar(0.3)
	ok(luta.acertos == antes + 1 or (antes == 2 and luta.acertos == 0), "%s: a bicada na cabeca presa conta (%d -> %d)" % [nome, antes, luta.acertos])

func _bote_perdido() -> void:
	var t := 0.0
	while luta._vaga == null and t < 14.0:
		p._invuln = 1.0
		p.light = p.max_light
		await get_tree().physics_frame
		t += get_physics_process_delta_time()

func _passar_onda(pendurada: bool) -> void:
	var no = get_tree().get_nodes_in_group("nos_raiz").filter(func(n): return n.no_id == "no_arena_1")[0]
	while luta._vaga != null and is_instance_valid(luta._vaga):
		if pendurada:
			p.global_position = no.global_position + p.gancho.PENDURADA
			p.velocity = Vector2.ZERO
		await get_tree().physics_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_soco.json"
	GameState.new_game()
	GameState.data["area"] = "mangue"
	GameState.data["planar"] = true
	GameState.data["gancho"] = true
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.4)
	p = game.player
	luta = game.nivel.get_node("SocoLuta")
	ok(luta.estado == "espera", "o soco espera no ninhal")

	# ao entrar na arena a luta comeca e a passagem fecha
	_por(Vector2(71400, 3110))
	await _esperar(0.3)
	ok(luta.estado == "fase1" and luta._barreira != null, "entrar na arena comeca a luta e fecha a passagem")

	# um bote que pega a Lume tira luz
	p._invuln = 0.0
	var luz: int = p.light
	var t := 0.0
	while luta._soco.pose != "aviso" and t < 10.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	ok(luta._soco.pose == "aviso", "aviso antes do bote (o pescoco recolhe)")
	await _esperar(0.7)
	ok(p.light == luz - 1, "o bote que acerta apaga 1 de luz (%d -> %d)" % [luz, p.light])

	# fase 1: tres bicadas no bico preso
	for i in 3:
		await _ciclo("fase 1, ciclo %d" % (i + 1))
	ok(luta.estado == "fase2", "tres bicadas passam para a mare")

	# a mare: quem fica no chao volta a raiz alta
	_por(Vector2(71600, 3110))
	p.light = p.max_light
	p._invuln = 0.0
	await _esperar(3.2)
	ok(luta._agua.position.y <= luta.mare_y + 2.0, "a mare sobe")
	ok(p.global_position.distance_to(luta.refugio) < 60.0, "a Lume no chao volta a raiz alta (%s)" % p.global_position)
	ok(p.light == p.max_light - 1, "a agua apaga 1 de luz")

	ok(luta._soco.cabeca_global().y < luta.mare_y and luta._soco.position.y - 150.0 < luta.mare_y,
		"com a mare alta o soco boia, com o corpo fora da agua (%s)" % luta._soco.position)

	# a onda: na raiz ela leva 1 de luz; pendurada num no, nao
	await _bote_perdido()
	_por(luta.refugio)
	p.light = p.max_light
	await _passar_onda(false)
	ok(p.light == p.max_light - 1, "a onda cobre a raiz alta e apaga 1 de luz (%d)" % p.light)
	await _bote_perdido()
	p.light = p.max_light
	await _passar_onda(true)
	ok(p.light == p.max_light, "pendurada no no, a onda passa por baixo (%d)" % p.light)
	_por(luta.ninho + Vector2(-60, -30))
	await _esperar(0.3)
	var x0: float = p.global_position.x
	luta._no_ninho_t = 5.0
	luta._guardar_ninho(0.1)
	await _esperar(0.25)
	ok(p.global_position.x < x0 - 80.0, "durante a mare ele empurra a Lume para longe do ninho (%d -> %d)" % [x0, p.global_position.x])

	# fase 2: botes nos nos; tres acertos na cabeca presa
	for i in 3:
		await _ciclo("fase 2, ciclo %d" % (i + 1))
	ok(luta.estado == "final", "tres acertos na mare levam ao final")
	await _esperar(2.6)
	ok(luta._soco.position.distance_to(luta.ninho) < 4.0 and luta._soco.pose == "cansado", "ele cansa no ninho")
	ok(luta._agua.position.y > luta.piso_y, "a mare baixa")

	# final: assobiar baixinho perto do ninho
	_por(luta.ninho + Vector2(-150, -30))
	await _esperar(0.3)
	p._whistle_cd = 0.0
	p._assobiar()
	await _esperar(8.0)
	ok(GameState.data["mangue_curado"], "o mangue fica curado")
	ok(luta._luz_final > 0.99, "as flores reacendem e os guaras acordam vermelhos")
	var hud = get_tree().get_first_node_in_group("hud")
	if ResourceLoader.exists("res://assets/art/cena_final_mangue_placeholder.png"):   # o painel do fim vem antes da pergunta
		ok(hud._lembranca != null, "o painel do fim do mangue aparece")
		if hud._lembranca != null:
			hud._fechar_lembranca()
		await _esperar(1.5)
	ok(hud._final.visible and hud._final_pergunta.text == "Quem calou o mangue?", "a pergunta do fim do mangue")
	hud._final_continuar()

	# morrer na luta recomeca do zero (luta nova)
	GameState.data["mangue_curado"] = false
	luta._mostrar_curado()
	luta.estado = "espera"
	luta._soco.position = luta.soco_pos
	luta._soco.pose = "parado"
	_por(Vector2(71400, 3110))
	await _esperar(1.5)
	ok(luta.estado == "fase1", "luta recomeca ao voltar")
	p.levar_dano(99, p.global_position + Vector2(10, 0))
	await _esperar(0.3)
	ok(luta.estado == "espera" and luta._barreira == null and luta.acertos == 0, "morrer na luta recomeca do zero e abre a passagem")

	print("soco falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)
