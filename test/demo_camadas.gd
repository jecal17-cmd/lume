extends Node2D
## Demonstracao (nao e teste): a Lume anda pela M2 com o fundo em camadas (mascara + ceu em paralaxe + ar em movimento).
## godot --rendering-driver opengl3 --write-movie /tmp/camadas.avi --fixed-fps 30 --resolution 1280x720 res://test/demo_camadas.tscn
## "-- --sem-ar" desliga as particulas (o resto vem do nivel). Anda ~25 s sem parar.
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
	if ResourceLoader.exists("res://scripts/systems/profundidade.gd") and not OS.get_cmdline_user_args().has("--sem-ar"):
		var pf = load("res://scripts/systems/profundidade.gd").new()
		add_child(pf)
		pf.entrar_area()
	for i in 40:
		await get_tree().physics_frame
	Input.action_press("move_right")
	for i in 1500:     # ~25 s andando sem parar, pulando de tempos em tempos (toco)
		if i % 90 == 20:
			Input.action_press("jump")
		elif i % 90 == 50:
			Input.action_release("jump")
		if i % 300 == 0 and OS.get_cmdline_user_args().has("--medir"):
			var c = nivel._cenas["m2"]
			var linha := "cam_x=%d" % nivel.camera.get_screen_center_position().x
			for l in c.get("v2", []):
				linha += "  f=%.2f x=%.1f" % [l["fator"], (l["no"] as Node2D).position.x]
			print("MEDIDA ", linha)
		await get_tree().physics_frame
	Input.action_release("move_right")
	Input.action_release("jump")
	get_tree().quit()
