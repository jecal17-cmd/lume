extends Node
## Teste funcional headless: roda a cena do jogo e exercita as mecanicas.
## Uso: godot --headless res://test/test_runner.tscn

var game
var player
var step := 0
var frames := 0
var fails := 0
var floor_y := 0.0
var idx_pulo := 0

func _ready() -> void:
	GameState.data["checkpoint_id"] = ""  # save de rodada anterior nao pode pre-ativar o pouso
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	player = game.player
	floor_y = player.global_position.y
	print("TEST floor_y=", floor_y)

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	frames += 1
	match step:
		0:
			ok(player != null, "jogador existe")
			ok(abs(player.global_position.x - 200.0) < 5.0, "spawn x=200")
			Input.action_press("move_right")
			step = 1; frames = 0
		1:
			if frames >= 60:
				Input.action_release("move_right")
				ok(player.global_position.x > 350.0, "correr moveu para a direita (x=%d)" % player.global_position.x)
				step = 2; frames = 0
		2:
			Input.action_press("jump")
			step = 3; frames = 0
		3:
			if frames == 2:
				ok(player.get_node("Som_pulo").playing, "som de pulo tocou")
			if frames >= 14:
				ok(player.global_position.y < floor_y - 60.0, "pulo saiu do chao (y=%d)" % player.global_position.y)
				Input.action_release("jump")
				step = 4; frames = 0
		4:
			if frames >= 40:
				Input.action_press("whistle")
				step = 5; frames = 0
		5:
			if frames >= 2:
				Input.action_release("whistle")
				var achou := false
				for n in get_tree().get_nodes_in_group("pulso"):
					achou = true
				ok(achou, "assobio criou o pulso")
				ok(player.get_node("Som_assobio").playing, "som de assobio tocou")
				step = 6; frames = 0
		6:
			if frames >= 30:
				Input.action_press("attack")
				step = 7; frames = 0
		7:
			if frames >= 2:
				Input.action_release("attack")
				ok(not player.attack_shape.disabled, "ataque ativou a caixa de golpe")
				var l0: int = player.light
				player.levar_dano(1, player.global_position + Vector2(30, 0))
				ok(player.light == l0 - 1, "dano tirou 1 de luz (luz=%d)" % player.light)
				ok(player.get_node("Som_dano").playing, "som de dano tocou")
				step = 8; frames = 0
		8:
			if frames >= 30:
				# planar: caindo rapido, segurar o pulo abre as asas e limita a queda
				player.can_planar = true
				player.global_position = Vector2(600, 300)
				player.velocity = Vector2(0, 400)
				player._coyote = 0.0
				player._buffer = 0.0
				step = 9; frames = 0
		9:
			# espera uns frames no ar (coyote expirado) e so entao segura o pulo:
			# assim o pulo bufferizado nao dispara e o que se mede e o planar
			if frames == 10:
				Input.action_press("jump")
			if frames >= 30:
				ok(player.velocity.y <= 71.0 and player.velocity.y >= 60.0, "planar limita a queda (vy=%d)" % player.velocity.y)
				Input.action_release("jump")
				step = 10; frames = 0
		10:
			# regressao: segurar o pulo NAO pode voar para sempre (bug do pulo infinito)
			player.global_position = Vector2(700, 950)
			player.velocity = Vector2.ZERO
			player._coyote = 0.0
			player._buffer = 0.0
			Input.action_press("jump")
			step = 11; frames = 0
		11:
			if frames >= 200:
				ok(player.is_on_floor(), "pulo seguro volta ao chao, sem pulo infinito (y=%d)" % player.global_position.y)
				Input.action_release("jump")
				step = 12; frames = 0
		12:
			if frames >= 5:
				# pouso: encosta no pouso 1
				player.global_position = Vector2(2200, 930)
				player.velocity = Vector2.ZERO
				step = 13; frames = 0
		13:
			if frames >= 20:
				ok(GameState.data.get("checkpoint_id", "") == "pouso_1", "pouso salvou o checkpoint")
				ok(player.light == player.max_light, "pouso recuperou a luz")
				var som_pouso := false
				for n in game.find_children("*", "Area2D", true, false):
					if n.get("pouso_id") == "pouso_1":
						for c in n.get_children():
							if c is AudioStreamPlayer and c.playing:
								som_pouso = true
				ok(som_pouso, "som de pouso tocou")
				# plataforma dormente: acordar DE VERDADE, via pulso do assobio
				var plats := get_tree().get_nodes_in_group("dormindo")
				ok(plats.size() == 6, "existem 6 plataformas dormentes")
				player.global_position = Vector2(4150, 830)
				player.velocity = Vector2.ZERO
				player._whistle_cd = 0.0
				Input.action_press("whistle")
				step = 14; frames = 0
		14:
			if frames == 2:
				Input.action_release("whistle")
			if frames >= 40:
				var restam := get_tree().get_nodes_in_group("dormindo").size()
				ok(restam < 6, "assobio acordou plataforma via pulso (restam %d)" % restam)
				step = 15; frames = 0
		15:
			# travessia do Poco das raizes SO COM PULO (planar vem depois na progressao).
			# O pulso do assobio ja foi validado; aqui acorda o restante direto.
			for n in get_tree().get_nodes_in_group("dormindo"):
				n.acordar()
			ok(get_tree().get_nodes_in_group("dormindo").size() == 0, "todas as plataformas acordadas")
			player.can_planar = false
			player.global_position = Vector2(3900, 950)
			player.velocity = Vector2.ZERO
			idx_pulo = 0
			Input.action_release("whistle")
			Input.action_press("move_right")
			step = 16; frames = 0
		16:
			# cruza a sala pulando no momento certo de cada plataforma
			var gatilhos := [3980, 4239, 4509, 4779, 5025, 5244, 5600]
			if idx_pulo < gatilhos.size() and player.is_on_floor() and player.global_position.x >= gatilhos[idx_pulo]:
				Input.action_press("jump")
				idx_pulo += 1
			if not player.is_on_floor() and player.velocity.y >= 0.0:
				Input.action_release("jump")
			if player.global_position.x > 5830.0:
				ok(true, "travessia do Poco das raizes so com pulo (x=%d)" % player.global_position.x)
				Input.action_release("move_right")
				Input.action_release("jump")
				player.can_planar = true
				step = 17; frames = 0
			elif frames > 1500:
				ok(false, "travessia do Poco das raizes excedeu o tempo (x=%d, y=%d)" % [player.global_position.x, player.global_position.y])
				Input.action_release("move_right")
				Input.action_release("jump")
				player.can_planar = true
				step = 17; frames = 0
		17:
			# travessia do Vao largo COM PLANAR (a pena dourada ja veio na progressao)
			player.can_planar = true
			player.global_position = Vector2(9700, 950)
			player.velocity = Vector2.ZERO
			Input.action_press("move_right")
			step = 18; frames = 0
		18:
			# corre ate perto da beirada, pula e SEGURA o pulo para planar;
			# passando do lado de la, SOLTA o pulo para pousar no bloco
			if player.is_on_floor() and player.global_position.x >= 10280.0:
				Input.action_press("jump")
			if not player.is_on_floor() and player.global_position.x >= 10790.0:
				Input.action_release("jump")
			if player.global_position.x > 10780.0 and player.is_on_floor():
				ok(true, "travessia do Vao largo com planar (x=%d)" % player.global_position.x)
				Input.action_release("move_right")
				Input.action_release("jump")
				step = 19; frames = 0
			elif frames > 900:
				ok(false, "travessia do Vao largo excedeu o tempo (x=%d, y=%d)" % [player.global_position.x, player.global_position.y])
				Input.action_release("move_right")
				Input.action_release("jump")
				step = 19; frames = 0
		19:
			# morte: leva 5 de dano
			player._invuln = 0.0
			for i in range(6):
				player._invuln = 0.0
				player.levar_dano(1, player.global_position + Vector2(10, 0))
			step = 20; frames = 0
		20:
			if frames >= 80:
				# renasceu no lugar do pouso, com luz cheia
				ok(player.light == player.max_light, "renasceu com luz cheia")
				ok(abs(player.global_position.x - 2200.0) < 120.0, "renasceu no pouso (x=%d)" % player.global_position.x)
				ok(player.can_planar, "planar persistido do save")
				step = 21; frames = 0
		21:
			print("TESTES FIM. falhas=", fails)
			get_tree().quit(1 if fails > 0 else 0)
