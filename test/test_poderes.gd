extends Node
## Mergulho e Brasa (docs/11 e docs/12). Uso: godot --headless res://test/test_poderes.tscn

var fails := 0
var game
var p
var hud

func ok(cond: bool, nome: String) -> void:
	if not cond:
		fails += 1
	print("PASS: " if cond else "FAIL: ", nome)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _apertar(acao: String, segurar := 0.08) -> void:
	await get_tree().physics_frame
	Input.action_press(acao)
	await _esperar(segurar)
	Input.action_release(acao)

func _ir(x: float, y: float) -> void:
	p.colocar_em(Vector2(x, y))
	await _esperar(0.5)

func _fechar() -> void:
	var texto: RichTextLabel = hud._lembranca.get_node("Texto") if hud._lembranca != null else null
	ok(texto != null and "[img" in texto.text and not "{" in texto.text, "a lembranca do poder mostra o icone do botao")
	hud._fechar_lembranca()
	get_tree().paused = false
	await _esperar(0.2)

func _botao(acao: String) -> TouchScreenButton:
	for d in hud._botoes:
		if d["node"].action == acao:
			return d["node"]
	return null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_poderes.json"
	GameState.areas_path = "res://test/areas/areas_teste.json"
	GameState.new_game()
	GameState.data["area"] = "poderes"
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.4)
	p = game.player
	hud = get_tree().get_first_node_in_group("hud")
	for acao in ["mergulho", "brasa"]:
		ok(InputMap.has_action(acao) and InputMap.action_get_events(acao).size() >= 2, "%s tem tecla e controle" % acao)
		ok(not _botao(acao).visible, "botao %s escondido antes do poder" % acao)

	# sem o Mergulho, a agua devolve
	await _ir(700, 860)
	var luz: int = p.light
	p.global_position = Vector2(1000, 900)
	await _esperar(0.5)
	ok(p.light == luz - 1 and p.global_position.x < 800.0, "sem o Mergulho a agua devolve e apaga 1")

	await _ir(500, 860)
	await _fechar()
	ok(p.can_mergulho and GameState.data["mergulho"], "a Gota-mestra da o Mergulho")
	ok(_botao("mergulho").visible and not _botao("brasa").visible, "so o botao do Mergulho aparece")

	# boia, mergulha, nada por baixo da parede e sai do outro lado
	p.restaurar_luz()
	luz = p.light
	await _ir(700, 860)
	p.global_position = Vector2(1000, 880)
	await _esperar(1.2)
	ok(p.nado.ativo() and not p.nado.submersa() and absf(p.global_position.y - 918.0) < 14.0, "boia na superficie (%s)" % p.global_position)
	Input.action_press("mergulho")
	await _esperar(2.2)
	Input.action_release("mergulho")
	ok(p.nado.submersa() and p.global_position.y > 1240.0, "o botao leva para o fundo (%s)" % p.global_position)
	ok(p.nado.folego < p.nado.FOLEGO, "o ar diminui la embaixo")
	Input.action_press("move_right")
	await _esperar(3.2)
	Input.action_release("move_right")
	ok(p.global_position.x > 1460.0, "nada por baixo da parede (%s)" % p.global_position)
	Input.action_press("move_up")
	await _esperar(2.6)
	Input.action_release("move_up")
	ok(not p.nado.submersa(), "sobe ate a superficie (%s)" % p.global_position)
	# so com o pulo: mergulha de novo e volta a tona segurando o pulo (o celular nao precisa de seta)
	Input.action_press("mergulho")
	await _esperar(1.4)
	Input.action_release("mergulho")
	ok(p.nado.submersa(), "mergulha de novo (%s)" % p.global_position)
	Input.action_press("jump")
	await _esperar(2.6)
	Input.action_release("jump")
	ok(not p.nado.submersa(), "segurar o pulo nada ate a tona (%s)" % p.global_position)
	await _esperar(0.3)
	await _esperar(1.6)
	ok(p.nado.folego > p.nado.FOLEGO - 0.5, "o ar volta na superficie")
	Input.action_press("move_right")
	await _esperar(2.4)
	await _apertar("jump", 0.3)
	await _esperar(0.9)
	Input.action_release("move_right")
	await _esperar(0.3)
	ok(p.is_on_floor() and p.global_position.x > 2000.0 and not p.nado.ativo(), "pula da agua para a margem (%s)" % p.global_position)
	ok(p.light == luz, "nadar nao gasta luz")

	# sem ar
	await _ir(700, 860)
	p.global_position = Vector2(1000, 1300)
	Input.action_press("move_down")
	await _esperar(0.4)
	p.nado.folego = 0.2
	await _esperar(0.6)
	Input.action_release("move_down")
	ok(p.light == luz - 1 and p.global_position.x < 800.0, "sem ar volta a margem e apaga 1 (%s)" % p.global_position)

	# Brasa
	p.restaurar_luz()
	await _ir(2300, 860)
	await _fechar()
	ok(p.can_brasa and _botao("brasa").visible, "a Brasa-mestra da a Brasa")
	await _ir(2600, 860)
	Input.action_press("move_right")
	await _esperar(0.7)
	Input.action_release("move_right")
	ok(p.global_position.x < 2700.0 and p.light == luz - 1, "espinhos ferem e fecham o caminho")
	p.restaurar_luz()
	await _ir(2640, 860)
	await _apertar("brasa")
	ok(p.light == luz - 1, "a Brasa gasta 1 de luz")
	await _esperar(1.4)
	ok(GameState.data["segredos"].has("esp_a"), "os espinhos queimam e ficam salvos")
	Input.action_press("move_right")
	await _esperar(1.2)
	Input.action_release("move_right")
	ok(p.global_position.x > 2800.0, "o caminho abre (%s)" % p.global_position)
	ok(not GameState.data["segredos"].has("teia_a"), "a teia longe nao queima")
	await _esperar(1.0)
	await _ir(3140, 860)
	p._vida_id += 1
	p.light = 1
	await _apertar("brasa")
	ok(not p.brasa.acesa() and p.light == 1, "com 1 de luz a Brasa nao acende")
	p.light = 2
	await _apertar("brasa")
	ok(p.brasa.acesa() and p.light == 1, "com 2 de luz ela acende")
	await _esperar(p.brasa.VOLTA + 0.4)
	ok(p.light == 2, "a luz gasta volta depois")
	ok(GameState.data["segredos"].has("teia_a"), "a teia queima")

	print("poderes falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)
