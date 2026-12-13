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
var luta
var ultimo_assobio := 0
var assobios := 0
var pousou_embaixo := false
var frames_andando := 0
var poleiros_vistos := {}
var viu_ameaca := false
var espera_ms := 0
var morcego
var estados_morcego := []
var viu_boitata := false
var saltos := []
var salto_i := 0
var salto_f := 0
var salto_fase := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # a cena final pausa o jogo
	GameState.data["fenda_curada"] = false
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
			_ok_camera(0, 1920, "sala 1")
			_ok_icones()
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
				var mus: AudioStreamPlayer = game.get_node("Musica")
				ok(mus.playing and mus.stream.loop, "musica ambiente tocando em loop")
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
				step = 30; frames = 0
		30:
			# regra do canto: a nota apaga luz so por um tempo
			player.restaurar_luz()
			player._invuln = 0.0
			player.apagar_luz(1, player.global_position + Vector2(10, 0), 0.5)
			ok(player.light == player.max_light - 1, "canto apagou 1 de luz")
			step = 31; frames = 0
		31:
			if frames >= 60:
				ok(player.light == player.max_light, "luz apagada pelo canto voltou sozinha")
				step = 40; frames = 0
		40:
			# morcego: dorme, solta, voa, avisa, mergulha; o Assobio derruba
			player.global_position = Vector2(800, 950)
			player.velocity = Vector2.ZERO
			morcego = load("res://scenes/enemies/bat.tscn").instantiate()
			morcego.position = Vector2(800, 650)
			game.add_child(morcego)
			estados_morcego = []
			step = 41; frames = 0
		41:
			player._invuln = 99.0
			if estados_morcego.is_empty() or estados_morcego.back() != morcego.estado:
				estados_morcego.append(morcego.estado)
			if morcego.estado == "recua":
				ok(estados_morcego == ["pendurado", "solta", "voo", "aviso", "mergulho", "recua"]
					or estados_morcego == ["solta", "voo", "aviso", "mergulho", "recua"], "morcego: ciclo %s" % [estados_morcego])
				morcego.atordoar(2.0)
				step = 42; frames = 0
			elif frames > 600:
				ok(false, "morcego nao mergulhou %s" % [estados_morcego])
				step = 42; frames = 0
		42:
			if frames == 60:
				ok(morcego.estado == "atordoado" and morcego.global_position.y > 900.0, "atordoado, o morcego cai (y=%d)" % morcego.global_position.y)
				morcego.queue_free()
				player._invuln = 0.0
				step = 21; frames = 0
		21:
			# ---------- luta da Fenda ----------
			luta = get_tree().get_first_node_in_group("fenda_luta")
			ok(luta != null and luta.estado == "espera", "luta da Fenda montada na sala 8")
			ok(luta._batidas != null and luta._batidas.playing, "a presa se debate (batidas) antes da luta")
			player.restaurar_luz()
			player.kill_y = 2120.0   # o teleporte vem antes de a sala atualizar o limite de queda
			player.global_position = Vector2(luta.presa_pos.x - 90.0, luta.piso_y - 30.0)
			player.velocity = Vector2.ZERO
			step = 22; frames = 0
		22:
			# chegar perto nao comeca a luta; bicar as raizes sim
			if luta.estado == "espera":
				_bicar_presa()
			# fica bem onde ele vai pousar: tem que ser empurrada para fora, longe da presa
			if luta.estado == "chegada" and not pousou_embaixo:
				pousou_embaixo = true
				player.global_position = Vector2(luta.chefe_pos.x + 20.0, luta.piso_y - 30.0)
				player.velocity = Vector2.ZERO
			if luta.estado == "chegada" and luta._chefe._pose == "ameaca":
				viu_ameaca = true
			if luta.estado == "fase1":
				ok(player.global_position.x <= luta.chefe_pos.x - 130.0,
					"pousando em cima, empurra a Lume para fora da presa (x=%d)" % player.global_position.x)
				ok(luta._barreira != null and luta._chefe.visible, "chefe desceu e a sala fechou")
				ok(luta._batidas == null, "as batidas calam quando a luta comeca")
				ok(viu_ameaca, "chega de asas abertas")
				_ok_camera(13940, 15360, "arena da Fenda", 720, 1800)
				for i in range(6):
					player._invuln = 0.0
					player.levar_dano(1, player.global_position + Vector2(10, 0))
				step = 23; frames = 0
			elif frames > 600:
				ok(false, "chefe nao chegou (estado=%s)" % luta.estado)
				step = 99
		23:
			Input.action_release("attack")
			if frames == 90:
				ok(luta.estado == "espera" and luta._barreira == null and not luta._chefe.visible, "morte reinicia a luta")
			if frames >= 160:
				player.kill_y = 2120.0   # o teleporte vem antes de a sala atualizar o limite de queda
				player.global_position = Vector2(luta.presa_pos.x - 90.0, luta.piso_y - 30.0)
				player.velocity = Vector2.ZERO
				step = 24; frames = 0
		24:
			player._invuln = 99.0
			if luta.estado == "espera":
				_bicar_presa()
			# correr para a presa: ele salta para o meio e barra a passagem
			if luta.estado == "fase1":
				frames_andando += 1
				if not luta._chefe.saltando:
					poleiros_vistos[luta._chefe.position.round()] = true
			if frames_andando == 90:
				player.global_position = Vector2(14900, luta.piso_y - 30.0)
				player.velocity = Vector2.ZERO
			elif frames_andando == 150:
				ok(is_equal_approx(luta._chefe.position.y, luta.piso_y) and luta._chefe.position.x > player.global_position.x
					and luta._chefe.position.x < luta.presa_pos.x, "salta para bloquear a presa (x=%d)" % luta._chefe.position.x)
				Input.action_press("move_right")
			elif frames_andando == 240:
				Input.action_release("move_right")
				ok(player.global_position.x < luta._chefe.position.x - 125.0,
					"corpo do chefe barra a passagem (x=%d)" % player.global_position.x)
				player.global_position = Vector2(14500, luta.piso_y - 30.0)
			if luta.estado == "cansado" and frames_andando > 240:
				ok(poleiros_vistos.size() >= 2, "troca de poleiro entre as ondas (%d)" % poleiros_vistos.size())
				step = 25; frames = 0
			elif frames > 2000:
				ok(false, "chefe nao cansou (estado=%s)" % luta.estado)
				step = 99
		25:
			# bicadas na abertura (pode levar mais de um ciclo)
			player._invuln = 99.0
			if luta.estado == "cansado":
				# encostada no corpo solido: a bicada precisa alcancar
				player.global_position = Vector2(luta._chefe.global_position.x - 140.0, luta.piso_y - 30.0)
				player.velocity = Vector2.ZERO
				player.facing = 1
				if frames % 25 == 0:
					player._attack_cd = 0.0
					Input.action_press("attack")
				elif frames % 25 == 1:
					Input.action_release("attack")
			if luta.estado.begins_with("fase2"):
				Input.action_release("attack")
				ok(luta.acertos >= 3, "3 bicadas levam a fase 2")
				var hud_l = get_tree().get_first_node_in_group("hud")
				ok(hud_l._luta != null and hud_l._luta.visible and hud_l._luta_fase == 2, "penas da luta mostram a fase 2 (afinar)")
				step = 26; frames = 0
			elif frames > 5000:
				ok(false, "fase 2 nao comecou (acertos=%d)" % luta.acertos)
				step = 99
		26:
			# a primeira afinacao (1 nota) espera sem limite
			player._invuln = 99.0
			if frames % 2 == 1:
				Input.action_release("whistle")
			if luta.estado == "fase2_vez":
				if espera_ms == 0:
					espera_ms = Time.get_ticks_msec()
					ok(luta._vagas.size() == 1, "primeira afinacao tem 1 nota")
					ok(player.whistle_recarga == luta.RECARGA_CONTRACANTO, "Assobio recarrega mais rapido no contracanto")
				elif assobios == 0 and Time.get_ticks_msec() - espera_ms > 5000:
					ok(true, "primeira afinacao espera sem limite")
					_assobiar()
			if luta.afinacao == 1:
				assobios = 0
				step = 32; frames = 0
			elif frames > 1500:
				ok(false, "primeira afinacao nao passou (estado=%s)" % luta.estado)
				step = 99
		32:
			# erro de ritmo: assobia uma vez e para
			player._invuln = 99.0
			if frames % 2 == 1:
				Input.action_release("whistle")
			if luta.estado == "fase2_vez" and assobios == 0:
				_assobiar()
			if assobios == 1 and luta.estado == "fase2":
				ok(luta.afinacao == 1, "errar o ritmo repete a afinacao")
				assobios = 0
				step = 27; frames = 0
			elif frames > 900:
				ok(false, "erro de ritmo nao foi detectado")
				step = 99
		27:
			# acerta as 3 afinacoes no ritmo (1 assobio por segundo, relogio real)
			player._invuln = 99.0
			if frames % 2 == 1:
				Input.action_release("whistle")
			if luta.estado == "fase2_vez":
				var agora := Time.get_ticks_msec()
				if assobios == 0 or agora - ultimo_assobio >= 1000:
					_assobiar()
			else:
				assobios = 0
			if luta.afinacao >= 3:
				ok(true, "3 afinacoes no ritmo")
				step = 28; frames = 0
			elif frames > 4000:
				ok(false, "afinacoes nao terminaram (afinacao=%d)" % luta.afinacao)
				step = 99
		28:
			var hud = get_tree().get_first_node_in_group("hud")
			if _fechar_video(hud, "boitata"):
				viu_boitata = true
			elif hud._lembranca != null:
				hud._fechar_lembranca()
			if hud._final.visible:
				ok(viu_boitata, "final: o video do Boitata toca ao soltar a presa")
				ok(GameState.data.get("fenda_curada", false), "final: fenda curada salva")
				ok(not get_tree().get_first_node_in_group("hud")._luta.visible, "penas da luta somem no final")
				ok(player.whistle_recarga == player.WHISTLE_CD, "recarga do Assobio volta ao normal")
				ok(luta._presa.texture == luta.TEX_SOLTO, "final: a presa saiu da Fenda")
				ok(not player.cena and player.light == player.max_light, "final: a cena devolve o controle e a luz")
				ok(luta._chefe.visible, "final: o semelhante fica")
				step = 50; frames = 0
			elif frames > 1200:
				ok(false, "tela final nao apareceu (estado=%s)" % luta.estado)
				step = 99
		50:
			# os videos do Assobio (eco-licao) e do Planar (pena dourada)
			var hud = get_tree().get_first_node_in_group("hud")
			hud._final.visible = false
			get_tree().paused = false
			var nivel = game.get_node("Raizes")
			var licao: Node = null
			for n in nivel.get_children():
				if n.get("licao") == true:
					licao = n
			ok(licao != null and licao.position.x < 4100.0, "eco que ensina o Assobio vem antes das plataformas")
			GameState.data["licao_assobio"] = false
			player.global_position = Vector2(3990, 940)
			player.velocity = Vector2.ZERO
			step = 51; frames = 0
		51:
			var hud = get_tree().get_first_node_in_group("hud")
			if _fechar_video(hud, "assobio"):
				ok(GameState.data["licao_assobio"], "so de chegar perto o eco mostra o video do Assobio")
				GameState.data["planar"] = false
				var pena = load("res://scripts/objects/feather_pickup.gd").new()
				game.add_child(pena)
				pena._entrou(player)
				step = 52; frames = 0
			elif frames > 300:
				ok(false, "video do Assobio nao abriu")
				step = 99
		52:
			var hud = get_tree().get_first_node_in_group("hud")
			if _fechar_video(hud, "planar"):
				ok(true, "pena dourada toca o video do Planar")
				step = 53; frames = 0
			elif frames > 300:
				ok(false, "video do Planar nao abriu")
				step = 99
		53:
			ok(player.sprite.material == null or player.sprite.texture == player.TEX_IDLE, "efeito de parada so na pose parada")
			_ok_celular()
			var hud = get_tree().get_first_node_in_group("hud")
			ok(not _botao(hud, "move_up").visible and not _botao(hud, "move_down").visible, "cima e baixo escondidos longe da porta")
			GameState.data["atalho_aberto"] = false
			for p in get_tree().get_nodes_in_group("portas"):
				p._raizes = null
				p._fechar()
			player.global_position = Vector2(13182, 940)
			player.velocity = Vector2.ZERO
			step = 54; frames = 0
		54:
			if frames == 10:
				var hud = get_tree().get_first_node_in_group("hud")
				ok(not _botao(hud, "move_up").visible, "atalho comeca trancado")
				Input.action_press("move_up")
			elif frames == 20:
				Input.action_release("move_up")
				ok(player.global_position.x > 13000.0, "raizes impedem o atalho")
				for p in get_tree().get_nodes_in_group("portas"):
					if p.quebravel:
						for i in 3:
							p._raizes.levar_dano(1, player.global_position)
				ok(GameState.data["atalho_aberto"], "tres bicadas liberam o atalho")
			elif frames == 30:
				var hud = get_tree().get_first_node_in_group("hud")
				ok(_botao(hud, "move_up").visible and not _botao(hud, "move_down").visible, "na porta aparece so o botao de cima")
				Input.action_press(_botao(hud, "move_up").action)
			elif frames == 60:
				var hud = get_tree().get_first_node_in_group("hud")
				Input.action_release("move_up")
				ok(player.global_position.x < 2000.0, "botao de cima atravessa o atalho (x=%d)" % player.global_position.x)
				ok(not _botao(hud, "move_up").visible, "botao some depois da porta")
				player.global_position = Vector2(1150, 720)
				player.velocity = Vector2.ZERO
			elif frames == 75:
				Input.action_press("move_up")
			elif frames == 80:
				Input.action_release("move_up")
				ok(player.global_position.x > 13000.0, "atalho vale nos dois sentidos (x=%d)" % player.global_position.x)
				player.global_position = Vector2(2000, 940)
				player.velocity = Vector2.ZERO
			elif frames == 85:
				var cipo = load("res://scenes/objects/vine.tscn").instantiate()
				cipo.position = player.global_position
				game.add_child(cipo)
			elif frames == 110:
				var hud = get_tree().get_first_node_in_group("hud")
				ok(_botao(hud, "move_up").visible and _botao(hud, "move_down").visible, "no cipo aparecem cima e baixo")
				espera_ms = int(player.global_position.y)
				Input.action_press("move_up")
			elif frames == 125:
				Input.action_release("move_up")
				ok(player.global_position.y < espera_ms - 10, "cima escala o cipo")
				step = 60; frames = 0
		60:
			# eco das duas aves (sala 4): guarda o dueto da ave de luz com a pequena
			var hud = get_tree().get_first_node_in_group("hud")
			hud._final.visible = false
			get_tree().paused = false
			var nivel = game.get_node("Raizes")
			ok(nivel._fundos.any(func(p): return (p[0] as Sprite2D).texture.resource_path.contains("sala4_parede")), "sala 4 tem a parede rachada como fundo")
			GameState.data["echoes"].erase("eco_ave")
			var eco = load("res://scenes/objects/echo.tscn").instantiate()
			eco.eco_id = "eco_ave"
			game.add_child(eco)
			eco.revelar()
			step = 61; frames = 0
		61:
			var hud = get_tree().get_first_node_in_group("hud")
			if _fechar_video(hud, "duas_aves"):
				ok(true, "eco das duas aves toca o seu video")
				step = 62; frames = 0
			elif frames > 300:
				ok(false, "video das duas aves nao abriu")
				step = 99
		62:
			# descida da sala 7: geometria (degraus ate 130 px, bem abaixo do pulo de 144)
			var nivel = game.get_node("Raizes")
			var topos: Array = [980.0]
			for b in nivel.layout["blocos"]:
				if b.get("tipo", "") == "plataforma" and b["x"] >= 12000 and b["x"] < 13000 and b["y"] > 1000:
					topos.append(float(b["y"]))
			topos.sort()
			var passo := 0.0
			for i in range(1, topos.size()):
				passo = maxf(passo, topos[i] - topos[i - 1])
			ok(passo <= 130.0, "degraus da descida cabem no pulo (maior %d px)" % passo)
			var eco_f := Vector2.ZERO
			for e in nivel.layout["ecos"]:
				if e["id"] == "eco_fenda":
					eco_f = Vector2(e["x"], e["y"])
			ok(eco_f.y < 1700.0 - 400.0, "eco do final fica no alto, alem do pulo e do alcance do Assobio")
			ok(not nivel.layout.get("dicas", []).is_empty(), "ha dicas de ambiente")
			# sem planar o vao do fundo da descida nao passa
			player.light = player.max_light
			player.can_planar = false
			player._invuln = 99.0
			player.global_position = Vector2(12300, 1380)
			player.velocity = Vector2.ZERO
			step = 63; frames = 0
		63:
			if frames == 20:
				var nivel = game.get_node("Raizes")
				# a descida e a mesma sala da superficie: a camera so acompanha, sem trocar de enquadramento
				ok(nivel._sala_atual == "r7", "descida fica na mesma sala da superficie (%s)" % nivel._sala_atual)
				ok(nivel.camera.limit_top == 0 and nivel.camera.limit_bottom >= 1800,
					"camera cobre da superficie ao fundo da descida (%d..%d)" % [nivel.camera.limit_top, nivel.camera.limit_bottom])
				ok(player.kill_y > 1900.0, "queda so mata bem abaixo da descida (kill_y=%d)" % player.kill_y)
				Input.action_press("move_right")
			elif frames >= 20 and player.is_on_floor() and player.global_position.x >= 12300.0 and frames < 200:
				Input.action_press("jump")
			elif frames == 260:
				Input.action_release("move_right")
				Input.action_release("jump")
				ok(player.global_position.x < 12500.0, "sem planar o vao da descida nao passa (x=%d)" % player.global_position.x)
				player.can_planar = true
				player.global_position = Vector2(12300, 1380)
				player.velocity = Vector2.ZERO
				step = 64; frames = 0
		64:
			player._invuln = 99.0
			if frames == 5:
				Input.action_press("move_right")
			if frames > 5 and player.is_on_floor() and player.global_position.x >= 12300.0 and player.global_position.x < 12400.0:
				Input.action_press("jump")
			if not player.is_on_floor() and player.global_position.x >= 12700.0:
				Input.action_release("jump")
			if frames > 20 and player.is_on_floor() and player.global_position.x > 12700.0:
				ok(true, "com planar o vao da descida passa (x=%d, y=%d)" % [player.global_position.x, player.global_position.y])
				Input.action_release("move_right")
				Input.action_release("jump")
				step = 65; frames = 0
			elif frames > 500:
				ok(false, "planar nao atravessou a descida (x=%d, y=%d)" % [player.global_position.x, player.global_position.y])
				Input.action_release("move_right")
				Input.action_release("jump")
				step = 65; frames = 0
		65:
			# do fundo da descida um tunel leva a Camara da Fenda, subterranea
			player._invuln = 99.0
			if frames == 1:
				player.global_position = Vector2(12940, 1600)
				player.velocity = Vector2.ZERO
				Input.action_press("move_right")
			elif frames == 300:
				Input.action_release("move_right")
				var nivel = game.get_node("Raizes")
				ok(nivel._sala_atual == "r8" and player.global_position.x > 13500.0, "o tunel do fundo leva a Camara da Fenda (sala %s, x=%d)" % [nivel._sala_atual, player.global_position.x])
				ok(player.global_position.y > 1500.0, "a camara fica no subsolo (y=%d)" % player.global_position.y)
				step = 66; frames = 0
		66:
			# labirinto da sala 5: cada degrau sobe com um pulo (teleporte so entre os trechos)
			player._invuln = 99.0
			player.kill_y = 1400.0
			if frames == 1:
				# [teleporte, andar ate x, direcao do pulo, topo onde deve pousar]
				saltos = [
					[Vector2(9150, 950), null, 0.0, 870.0, "chao -> degrau da direita"],
					[null, 9125.0, -1.0, 760.0, "degrau -> corredor 2"],
					[Vector2(7920, 730), null, 0.0, 640.0, "corredor 2 -> degrau da esquerda"],
					[null, null, 1.0, 540.0, "degrau -> corredor 3"],
					[Vector2(9480, 950), null, 0.0, 870.0, "volta: chao -> degrau vazado 1"],
					[null, null, 1.0, 760.0, "volta: degrau 1 -> 2"],
					[null, null, -1.0, 650.0, "volta: degrau 2 -> 3"],
					[null, 9440.0, -1.0, 540.0, "volta: degrau 3 -> corredor 3"],
				]
				salto_i = 0
				salto_f = 0
				salto_fase = 0
			var s: Array = saltos[salto_i]
			salto_f += 1
			if salto_fase == 0:
				if s[0] != null and salto_f == 1:
					player.global_position = s[0]
					player.velocity = Vector2.ZERO
				if salto_f > 20 and player.is_on_floor():
					if s[1] != null and player.global_position.x > s[1]:
						Input.action_press("move_left")
					else:
						Input.action_release("move_left")
						if s[2] < 0.0:
							Input.action_press("move_left")
						elif s[2] > 0.0:
							Input.action_press("move_right")
						Input.action_press("jump")
						salto_fase = 1
						salto_f = 0
			elif salto_fase == 1:
				if salto_f == 25:
					Input.action_release("jump")
				var y: float = player.global_position.y
				if salto_f > 10 and player.is_on_floor() and y < s[3] and y > s[3] - 60.0:
					Input.action_release("move_left")
					Input.action_release("move_right")
					ok(true, "labirinto: %s" % s[4])
					salto_i += 1
					salto_fase = 0
					salto_f = 0
				elif salto_f > 120:
					Input.action_release("move_left")
					Input.action_release("move_right")
					Input.action_release("jump")
					ok(false, "labirinto: %s (x=%d, y=%d)" % [s[4], player.global_position.x, y])
					salto_i += 1
					salto_fase = 0
					salto_f = 0
			if salto_i >= saltos.size():
				step = 99; frames = 0
		99:
			print("TESTES FIM. falhas=", fails)
			get_tree().quit(1 if fails > 0 else 0)

## voltar do Android, pausa ao sair do app, volume, folga do toque e "Novo jogo"
func _ok_celular() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	get_tree().paused = false
	hud._pausa.visible = false
	hud.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	ok(hud._pausa.visible and get_tree().paused, "voltar do Android abre a pausa")
	hud.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	ok(not hud._pausa.visible and not get_tree().paused, "voltar de novo fecha a pausa")
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	hud.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(hud._pausa.visible and get_tree().paused, "sair do app deixa na pausa")
	var antes: float = Opcoes.volume["Musica"]
	var barra: HSlider = hud._pausa.find_child("VolumeMusica", true, false)
	barra.value = 0.0
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musica")), "volume zero silencia a musica")
	barra.value = antes
	ok(game.get_node("Musica").bus == "Musica", "musica no canal de musica")
	hud._pausa_continuar()
	var nivel = game.get_node("Raizes")
	var base: int = nivel.camera.limit_bottom
	hud._mostrar_toque(true)
	ok(nivel.camera.limit_bottom == base + int(nivel.FOLGA_TOQUE), "com toque a camera mostra mais chao")
	hud._mostrar_toque(false)
	ok(nivel.camera.limit_bottom == base, "sem toque a camera volta")
	GameState.data["has_save"] = true
	GameState.data["started"] = true
	GameState.data["items"] = ["pena_sem_dono"]
	var titulo = load("res://scenes/ui/title.tscn").instantiate()
	add_child(titulo)
	for b in titulo.find_children("*", "Button", true, false):
		if b.text == "Novo jogo":
			b.pressed.emit()
	ok(titulo._confirma.visible and GameState.data["items"].size() == 1, "Novo jogo pede confirmacao antes de apagar")
	titulo.queue_free()

func _botao(hud, acao: String) -> TouchScreenButton:
	for d in hud._botoes:
		if d["node"].action == acao:
			return d["node"]
	return null

## confere que a lembranca aberta toca o video pedido e a fecha
func _fechar_video(hud, nome: String) -> bool:
	if hud._lembranca == null:
		return false
	var v: Array = hud._lembranca.find_children("*", "VideoStreamPlayer", true, false)
	if v.is_empty() or not v[0].stream.file.contains(nome):
		return false
	ok(v[0].is_playing() and get_tree().paused, "video %s tocando com o jogo pausado" % nome)
	hud._fechar_lembranca()
	return true

func _ok_camera(esq: int, dir: int, sala: String, topo := 0, base := 1080) -> void:
	var cam: Camera2D = game.get_node("Raizes").camera
	ok(cam.limit_left == esq and cam.limit_right == dir and cam.limit_top == topo and cam.limit_bottom == base,
		"camera presa na %s (%d..%d, base %d)" % [sala, cam.limit_left, cam.limit_right, cam.limit_bottom])

## nenhuma mensagem de sala pode citar tecla, e os marcadores precisam virar icone
func _ok_icones() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	var antes: String = hud._msg.text
	for sala in game.get_node("Raizes").layout["salas"]:
		var m: String = sala.get("mensagem", "")
		if m.contains("{"):
			hud.mostrar_mensagem(m)
			ok(not hud._msg.get_parsed_text().contains("{") and hud._msg.text.contains("[img"),
				"icone na mensagem da sala %s" % sala["id"])
		if m != "":
			ok(not (m.contains("(C)") or m.contains("(X)") or m.contains("Shift")), "sem nome de tecla em %s" % sala["id"])
	hud._msg.text = antes

var _bico_t := 0
func _bicar_presa() -> void:
	player.facing = 1
	_bico_t += 1
	if _bico_t == 40:
		ok(luta.estado == "espera", "chegar perto sem bicar nao comeca a luta")
	if _bico_t > 40 and _bico_t % 30 == 0:
		player._attack_cd = 0.0
		Input.action_press("attack")
	elif _bico_t % 30 == 1:
		Input.action_release("attack")

func _assobiar() -> void:
	player._whistle_cd = 0.0
	Input.action_press("whistle")
	ultimo_assobio = Time.get_ticks_msec()
	assobios += 1
