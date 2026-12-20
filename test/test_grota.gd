extends Node2D
## Area 3, Grota de Pedra (docs/11): bichos novos, murais, Cururu, a luta do Curupira.
## Uso: godot --headless res://test/test_grota.tscn

const CHAO := 600.0

var fails := 0
var player
var bichos := []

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
	GameState.save_path = "user://lume_save_teste_grota.json"
	GameState.new_game()
	await _bichos()
	await _jogo()
	print("grota falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

# ---------- bichos ----------
func _bichos() -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(8000, 40)
	cs.shape = s
	sb.add_child(cs)
	sb.position = Vector2(2000, CHAO + 20)
	add_child(sb)
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await _quadros(2)

	# caracol: fecha de perto, abre depois; Assobio vira degrau
	await _preparar(400)
	var c = _novo("caracol", Vector2(1000, CHAO - 22))
	await _quadros(20)
	ok(c.estado() == "anda" and c.pode_levar_bicada(), "caracol anda com a cabeca de fora")
	player.global_position = Vector2(900, CHAO - 42)
	await _quadros(10)
	ok(c.estado() == "casca" and not c.pode_levar_bicada() and not c.pode_ferir(), "caracol se fecha com a Lume perto")
	c.levar_dano(1, player.global_position)
	ok(c.hp == 2, "a casca nao leva bicada")
	await _quadros(90)
	ok(c.estado() == "anda", "reabre depois de um tempo")
	c.levar_dano(1, player.global_position)
	ok(c.hp == 1 and c.estado() == "casca", "bicada na hora certa passa")
	c.atordoar(2.0)
	player.light = 5
	player._invuln = 0.0
	await _quadros(3)
	player.global_position = Vector2(c.global_position.x, CHAO - 150)
	player.velocity = Vector2.ZERO
	await _quadros(35)
	ok(player.is_on_floor() and player.global_position.y < CHAO - 60 and player.light == 5, "Assobio: a casca e degrau (y=%d)" % player.global_position.y)
	await _quadros(190)
	ok(c.estado() != "degrau", "o degrau dura 3 s")

	# grilo: salta em quem ouve; o Assobio o atrai de longe
	await _preparar(200)
	var g = _novo("grilo", Vector2(1000, CHAO - 14))
	g.patrol_left = -10.0
	g.patrol_right = 10.0
	await _quadros(5)
	var x0: float = g.global_position.x
	g.atordoar(2.0)
	await _quadros(5)
	ok(g.estado() == "agacha", "grilo se agacha com o Assobio")
	await _quadros(60)
	ok(g.global_position.x < x0 - 80.0, "grilo salta para o som (%d)" % (g.global_position.x - x0))
	g.levar_dano(1, player.global_position)
	ok(g._dying, "uma bicada derruba o grilo")

	# chicote: alcance maior que o bico, cansa depois do golpe
	await _preparar(600)
	var a = _novo("chicote", Vector2(1000, CHAO - 15))
	a._dir = -1.0
	player.global_position = Vector2(850, CHAO - 42)
	await _quadros(4)
	ok(a.estado() == "aviso", "chicote avisa")
	ok(player.light == 5, "o aviso nao fere")
	await _quadros(36)
	ok(player.light == 4, "o chicote fere de longe (luz=%d)" % player.light)
	ok(a.estado() == "cansado", "depois do golpe ele cansa")
	a.levar_dano(1, player.global_position)
	ok(a.hp == 1, "cansado, leva a bicada")
	a.atordoar(2.0)
	ok(a.estado() == "tonto" and not a.pode_ferir(), "Assobio deixa tonto")
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	player.queue_free()
	sb.queue_free()
	await _quadros(3)

func _novo(tipo: String, pos: Vector2):
	var n = load("res://scripts/enemies/%s.gd" % tipo).new()
	n.position = pos
	add_child(n)
	bichos.append(n)
	return n

func _preparar(x: float) -> void:
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	bichos.clear()
	player.global_position = Vector2(x, CHAO - 42)
	player.velocity = Vector2.ZERO
	player.light = 5
	player._invuln = 0.0
	player._protegida.clear()
	await _quadros(20)

# ---------- no jogo ----------
var game
var p

func _por(pos: Vector2) -> void:
	p.gancho.soltar(false)
	p.kill_y = 1e9
	p.global_position = pos
	p.velocity = Vector2.ZERO
	p._last_safe = pos
	p.light = p.max_light
	await _quadros(14)

func _cima() -> void:
	await _quadros(1)
	Input.action_press("move_up")
	await _quadros(4)
	Input.action_release("move_up")

func _fechar_lembranca() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	hud._fechar_lembranca()
	get_tree().paused = false
	await _quadros(4)

func _jogo() -> void:
	GameState.data["planar"] = true
	GameState.data["gancho"] = true
	GameState.data["mangue_curado"] = true
	GameState.data["area"] = "mangue"
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _quadros(20)
	p = game.player
	p._invuln = 999.0
	# do ninhal curado sai a passagem para a Grota
	await _por(Vector2(72880, 3110))
	await _cima()
	await _quadros(90)
	ok(GameState.area() == "grota", "o ninhal leva a Grota")
	ok(p.is_on_floor() and p.global_position.x < 900, "chega na Garganta de pedra (%s)" % p.global_position)

	# as tres bocas: duas enganam, uma leva para baixo
	await _por(Vector2(23388, 950))
	await _cima()
	await _quadros(10)
	ok(p.global_position.x < 22900 and p.global_position.y < 1000, "a boca errada devolve ao comeco")
	await _quadros(100)
	await _por(Vector2(24328, 950))
	await _cima()
	await _quadros(10)
	ok(p.global_position.y > 1900, "a boca certa leva para baixo")

	# mural e Registro
	await _por(Vector2(14380, 950))
	ok(p.pista._meta > 0.0, "a lamparina sente a pista perto")
	await _por(Vector2(14640, 950))
	await _quadros(60)
	await _cima()
	ok(GameState.data["murais"].has("mural_salao"), "o mural entra no Registro")
	await _fechar_lembranca()
	get_tree().get_first_node_in_group("hud")._pausa_registro()
	ok(get_tree().get_first_node_in_group("hud")._pausa_lista.text.contains("Mural do Salão"), "o Registro mostra o mural")

	# Cururu aponta de perto
	var cu = get_tree().get_first_node_in_group("cururus")
	ok(not cu.apontando(), "o Cururu fica quieto com a Lume longe")
	await _por(Vector2(15600, 950))
	ok(cu.apontando(), "e aponta quando ela chega perto")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(GameState.data.get("viu_cururu", false), "na primeira vez uma frase explica quem ele e")
	cu.ouvir_assobio()
	ok(cu._onda == 0.0 and cu._pisca > 0.0, "o Assobio perto dele acende o detalhe")

	await _curupira()

func _curupira() -> void:
	GameState.set_checkpoint("pouso_g10", Vector2(42900, 3110))
	var luta = game.nivel.get_node("CurupiraLuta")
	await _por(Vector2(44100, 3110))
	ok(luta.estado == "fase1", "a luta comeca ao entrar na clareira")
	Engine.time_scale = 4.0
	var certo := true
	for fase in ["fase1", "fase2"]:
		for i in 3:
			var t := 0
			while not luta._cur.vulneravel and t < 1400:
				if not luta.trilhas.is_empty():
					var real = luta.trilhas.filter(func(x): return x["real"])[0]
					certo = certo and real["dedos"] == -luta.lado
				if fase == "fase2" and luta.trilhas.size() == 2 and not luta._revelada:
					p.assobiou.emit()
				await _quadros(1)
				t += 1
			ok(luta._cur.vulneravel, "%s, ciclo %d: ele fica tonto" % [fase, i + 1])
			if i == 0 and fase == "fase1":
				ok(luta.estado == "fase1", "ainda na fase 1")
			luta._cur.levar_dano(1, p.global_position)
			await _quadros(3)
	ok(certo, "os dedos sempre apontam para o lado contrario ao dele")
	ok(luta.estado == "final", "seis bicadas levam ao final (%s)" % luta.estado)
	var t2 := 0
	while luta._cur.pose != "assobia" and t2 < 900:
		await _quadros(1)
		t2 += 1
	await _quadros(5)
	ok(not GameState.data["grota_curada"], "sem a resposta, ele espera")
	p.assobiou.emit()
	t2 = 0
	while not GameState.data["grota_curada"] and t2 < 2400:
		await _quadros(1)
		t2 += 1
	ok(GameState.data["grota_curada"], "a Lume responde e o nicho se acende")
	Engine.time_scale = 1.0
	get_tree().paused = false
	await _quadros(60)
	ok(luta._muros.is_empty(), "as pedras abrem a passagem")

	# morrer na luta: recomeca do zero
	GameState.data["grota_curada"] = false
	game.queue_free()
	await _quadros(3)
	get_tree().paused = false
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _quadros(10)
	p = game.player
	luta = game.nivel.get_node("CurupiraLuta")
	await _por(Vector2(44100, 3110))
	ok(luta.estado == "fase1", "nova luta")
	luta.acertos = 2
	p._morrer()
	await _quadros(10)
	ok(luta.estado == "espera" and luta._muros.size() == 1, "morrer abre a arena e zera a luta")
	await _quadros(130)
	ok(p.global_position.distance_to(Vector2(42900, 3110)) < 140, "renasce no Pouso antes da clareira (%s)" % p.global_position)
