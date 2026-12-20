extends Node
## Demonstracao (nao e teste): foto do menu de mapa com todas as salas vistas (--salas=r1,r2 para so algumas).
## Uso: godot --rendering-driver opengl3 res://test/captura_mapa.tscn -- --out=D:/x.png [--zoom=1] [--salas=r1,r2]
const Dados = preload("res://scripts/systems/dados.gd")

func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _ready() -> void:
	GameState.save_path = "user://captura_mapa.json"
	var salas: Array = _arg("salas", "").split(",", false)
	if salas.is_empty():
		for a in Dados.carregar(GameState.areas_path).values():
			for s in Dados.carregar(a["layout"])["salas"]:
				salas.append(s["id"])
	GameState.data["rooms"] = salas
	GameState.data["echoes"] = Dados.carregar("res://data/ecos.json").keys()
	GameState.data["marcas"] = [[60000.0, 2600.0]]
	GameState.data["area"] = _arg("area", "raizes")
	var lume := Node2D.new()
	lume.add_to_group("player")
	lume.position = Vector2(float(_arg("x", "14000")), float(_arg("y", "900")))
	add_child(lume)
	var hud = preload("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	await get_tree().process_frame
	hud._pausa.visible = true
	if _arg("registro", "") != "":
		hud._pausa_registro()
	else:
		hud._pausa_mapa()
		hud._mapa.aproximar(int(_arg("zoom", "0")))
		hud._mapa.centrar()
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_arg("out", "user://mapa.png"))
	get_tree().quit()
