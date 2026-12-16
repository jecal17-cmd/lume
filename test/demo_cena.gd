extends Node2D
## Demonstracao (nao e teste): a sala 8 com a cena pintada piloto (assets/art/cenas/r8) e a fisica
## invisivel. Com "-- --sem-cena" mostra a sala como esta no jogo. Use "-- --fisico" para ver os contornos.
## Grava com: godot --rendering-driver opengl3 --write-movie /tmp/x.png res://test/demo_cena.tscn
func _ready() -> void:
	var f := FileAccess.open("res://data/raizes_layout.json", FileAccess.READ)
	var lay: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	if not OS.get_cmdline_user_args().has("--sem-cena"):
		for s in lay["salas"]:
			if s["id"] == "r8":
				s["cena"] = "r8"
	var g := FileAccess.open("user://demo_cena_layout.json", FileAccess.WRITE)
	g.store_string(JSON.stringify(lay))
	g.close()
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = "user://demo_cena_layout.json"
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(30150, 1120)
	add_child(player)
	nivel.definir_alvo(player)
	for i in 70:
		await get_tree().physics_frame
	get_tree().quit()
