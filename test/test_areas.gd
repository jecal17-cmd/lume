extends Node
## Troca de area (fase 2, docs/05 marco 5): a porta de area leva a outro layout, a area fica no save,
## o mapa da pausa mostra as salas da area atual e morrer volta ao Pouso mesmo se ele for de outra area.
## Uso: godot --headless res://test/test_areas.tscn

var fails := 0
var game

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.save_path = "user://lume_save_teste_areas.json"
	GameState.areas_path = "res://test/areas/areas_teste.json"
	GameState.new_game()
	GameState.data["area"] = "a"
	GameState.data["checkpoint_area"] = "a"
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.3)
	var p: Node2D = game.player
	ok(game.nivel.caminho_layout == "res://test/areas/layout_a.json", "monta o layout da area do save")
	ok(p.global_position.distance_to(Vector2(200, 800)) < 120, "comeca no spawn da area A")
	ok(game.get_node("Musica").playing, "musica da area A tocando")

	# Pouso da area A
	p.global_position = Vector2(400, 860)
	await _esperar(0.3)
	ok(GameState.data["checkpoint_id"] == "pouso_a" and GameState.data["checkpoint_area"] == "a", "Pouso salva a area junto")

	# porta de area: Cima leva ao layout B
	p.global_position = Vector2(1532, 860)
	await _esperar(0.3)
	var portas := get_tree().get_nodes_in_group("portas")
	await get_tree().process_frame   # apertar antes do _process da porta, no mesmo quadro
	Input.action_press("move_up")
	await _esperar(0.1)
	Input.action_release("move_up")
	await _esperar(1.4)
	ok(GameState.area() == "b", "area B no save")
	ok(game.nivel.caminho_layout == "res://test/areas/layout_b.json", "nivel trocado pelo layout B")
	ok(get_tree().get_nodes_in_group("nivel").size() == 1, "nivel antigo desmontado")
	ok(p.global_position.distance_to(Vector2(300, 800)) < 120, "Lume na posicao de chegada (%s)" % p.global_position)
	ok(not game.get_node("Musica").playing, "area B sem musica")
	ok(p.find_children("*", "Camera2D", false, false).size() == 1, "uma camera so")
	await _esperar(0.3)
	ok(GameState.data["rooms"].has("b1"), "sala da area B marcada como vista")
	var hud = get_tree().get_first_node_in_group("hud")
	hud._pausa_mapa()
	var txt: String = hud._pausa_lista.text
	ok(txt.contains("Área B") and txt.contains("Sala B1") and not txt.contains("Sala A1"), "mapa da pausa mostra a area atual")

	# morrer na area B volta ao Pouso da area A
	p.levar_dano(99, p.global_position + Vector2(10, 0))
	await _esperar(2.2)
	ok(GameState.area() == "a", "renasce na area do Pouso")
	ok(game.nivel.caminho_layout == "res://test/areas/layout_a.json", "layout A montado de novo")
	ok(p.global_position.distance_to(Vector2(400, 820)) < 80, "renasce no Pouso (%s)" % p.global_position)
	ok(p.light == p.max_light, "luz cheia ao renascer")
	ok(game.get_node("Musica").playing, "musica da area A volta")

	print("areas falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)
