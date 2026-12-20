extends Node2D
## Demonstracao (nao e teste): tira uma foto da sala. Uso:
## godot --rendering-driver opengl3 res://test/captura.tscn -- --x=11000 --y=0 --out=/tmp/a.png [--acordar] [--fisico]
func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	var area := _arg("area", "")   # ex.: --area=mangue
	if area != "":
		nivel.caminho_layout = "res://data/%s_layout.json" % area
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(float(_arg("x", "200")), float(_arg("y", "900")))
	add_child(player)
	nivel.definir_alvo(player)
	if OS.get_cmdline_user_args().has("--parar"):
		player.set_physics_process(false)
	for i in 40:
		await get_tree().physics_frame
	if OS.get_cmdline_user_args().has("--acordar"):
		for p in get_tree().get_nodes_in_group("dormindo"):
			p.acordar()
	for i in int(_arg("frames", "60")):
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_arg("out", "/tmp/cap/a.png"))
	get_tree().quit()
