extends Node2D
## Demonstracao (nao e teste): a Lume anda pela M2 com o fundo em camadas (mascara + ceu em paralaxe + ar em movimento).
## godot --rendering-driver opengl3 --write-movie /tmp/camadas.avi --fixed-fps 30 --resolution 1280x720 res://test/demo_camadas.tscn
## "-- --sem-camadas" desliga o fundo em camadas (antes).
func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = "res://data/mangue_layout.json"
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(4300, 2100)
	add_child(player)
	nivel.definir_alvo(player)
	GameState.save_path = "user://captura.json"
	GameState.data["area"] = "mangue"
	if not OS.get_cmdline_user_args().has("--sem-camadas"):
		var pf = preload("res://scripts/systems/profundidade.gd").new()
		add_child(pf)
		pf.entrar_area()
	else:
		for id in nivel._cenas:
			nivel._cenas[id]["dados"].erase("camadas")
	for i in 40:
		await get_tree().physics_frame
	Input.action_press("move_right")
	for i in 270:
		await get_tree().physics_frame
	Input.action_release("move_right")
	get_tree().quit()
