extends Node2D
## A volta a Fenda, o final, os creditos e o jogo depois do final (docs/15).
## Uso: godot --headless res://test/test_final.tscn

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
	GameState.save_path = "user://lume_save_teste_final.json"
	await _final(false)
	await _final(true)
	await _depois()
	print("final falhas=", fails)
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

func _final(todos: bool) -> void:
	GameState.new_game()
	for f in ["planar", "gancho", "mergulho", "brasa", "fenda_curada", "grota_curada", "mata_curada", "mares_curada", "sertao_curado", "coracao_curado", "bolha_canto"]:
		GameState.data[f] = true
	if todos:
		for e in GameState.Dados.carregar("res://data/ecos.json"):
			GameState.add_echo(e)
		ok(GameState.data["echoes"].size() == 12, "o jogo tem 12 ecos (%d)" % GameState.data["echoes"].size())
	await _abrir_jogo()
	var luta = game.nivel.get_node("FendaLuta")
	var fim = luta.get_node_or_null("FendaFinal")
	ok(fim != null, "com a bolha, a Fenda espera o final")
	await _por(Vector2(30900, 1650), 60)
	ok(p.cena, "a cena comeca perto dos dois")
	var menor := 99
	var viu_ave := false
	var viu_boi := false
	var t := 0
	while not GameState.data["final_feito"] and t < 4200:
		await _quadros(1)
		menor = mini(menor, p.light)
		viu_ave = viu_ave or fim._ave > 0.5
		viu_boi = viu_boi or fim._boi != null
		t += 1
	ok(menor == 1, "o canto devolvido apaga a lamparina (%d)" % menor)
	ok(viu_boi and p.light == p.max_light, "o guardiao a reacende")
	ok(viu_ave == todos, "a despedida so vem com os 12 ecos")
	ok(GameState.data["final_feito"], "a floresta acorda")
	ok(game.get_node_or_null("Manha") != null, "luz de manha")
	var hud = get_tree().get_first_node_in_group("hud")
	t = 0
	while hud._creditos == null and t < 1200:
		await _quadros(1)
		t += 1
		if hud._lembranca != null:
			hud._fechar_lembranca()
	ok(hud._creditos != null, "os creditos sobem")
	hud.fechar_creditos()
	await _quadros(4)
	ok(hud._final.visible and hud._final_pergunta.text.contains("voltaram"), "a ultima tela responde a primeira pergunta")
	hud._final_continuar()
	ok(not get_tree().paused and not p.cena, "Continuar devolve o jogo")
	game.queue_free()
	await _quadros(3)

func _depois() -> void:
	GameState.load_game()
	ok(GameState.data["final_feito"], "o final fica salvo")
	await _abrir_jogo()
	var luta = game.nivel.get_node("FendaLuta")
	ok(luta.get_node_or_null("FendaFinal") == null and luta._dormindo == null, "a Fenda fica vazia: foram para casa")
	ok(game.get_node_or_null("Manha") != null, "a manha continua")
	ok(get_tree().get_nodes_in_group("bolha_canto").is_empty(), "a bolha nao volta")
