extends Node2D
## Demonstracao (nao e teste): Lume descendo o barranco da M1. Uso:
## godot --rendering-driver opengl3 res://test/demo_descida.tscn -- --out=/tmp/desc [--x=300] [--passos=14] [--dir=right]
func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = "res://data/mangue_layout.json"
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(float(_arg("x", "300")), float(_arg("y", "880")))
	add_child(player)
	nivel.definir_alvo(player)
	for i in 30:
		await get_tree().physics_frame
	Input.action_press("move_" + _arg("dir", "right"))
	var out := _arg("out", "/tmp/desc")
	DirAccess.make_dir_recursive_absolute(out)
	var log := ""
	for n in int(_arg("passos", "14")):
		for i in 12:
			await get_tree().physics_frame
			log += "%d f=%s n=(%.2f,%.2f) v=(%.0f,%.0f) pos=(%.0f,%.0f) tex=%s\n" % [n, player.is_on_floor(), player.get_floor_normal().x, player.get_floor_normal().y, player.velocity.x, player.velocity.y, player.global_position.x, player.global_position.y, player.sprite.texture.resource_path.get_file()]
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var c: Vector2 = player.get_global_transform_with_canvas().origin
		var r := Rect2i(int(c.x) - 150, int(c.y) - 130, 300, 200).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var rec: Image = img.get_region(r)
		rec.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_NEAREST)
		rec.save_png("%s/f%02d.png" % [out, n])
	print(log)
	get_tree().quit()
