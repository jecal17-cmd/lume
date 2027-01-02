extends Node
## Demonstracao (nao e teste): fotos do editor de geometria. Uso:
## godot --rendering-driver opengl3 res://test/captura_geometria.tscn -- --x=11000 --y=1900 --out=/tmp/g
func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _foto(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_arg("out", "/tmp/g"), nome])

func _ready() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	GameState.save_path = "user://captura_geometria.json"
	GameState.new_game()
	GameState.data["area"] = "mangue"
	var g = load("res://scenes/game.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.3).timeout
	g.player.global_position = Vector2(float(_arg("x", "11000")), float(_arg("y", "1900")))
	g.player.velocity = Vector2.ZERO
	await get_tree().create_timer(1.0).timeout
	var ed = g.editor
	ed.abrir_ver()
	await _foto("ver")
	ed.abrir_edicao()
	await _foto("editar")
	# escolhe o corpo do bicho mais proximo
	var melhor = null
	var d := 1e9
	for f in ed._formas:
		if f is CollisionShape2D and ed._editavel(f) and f.get_parent() != g.player and f.get_parent() is CharacterBody2D:
			var dd: float = f.global_position.distance_to(g.player.global_position)
			if dd < d:
				d = dd
				melhor = f
	if melhor != null:
		ed._sel_forma = melhor
		ed._cam.global_position = melhor.global_position
		ed._cam.zoom = Vector2(2.2, 2.2)
		ed._atualizar_info()
		await _foto("bicho")
	ed._sel_forma = null
	var k := -1
	for i in ed._itens.size():
		var r: Rect2 = ed._rect_item(ed._itens[i]) if ed._itens[i]["tipo"] != "solido" else Rect2()
		if ed._itens[i]["tipo"] == "bloco" and r.has_point(g.player.global_position + Vector2(0, 60)):
			k = i
	if k >= 0:
		ed._selecionar(k)
		ed._cam.global_position = g.player.global_position
		ed._cam.zoom = Vector2(0.5, 0.5)
		ed._atualizar_info()
		await _foto("bloco")
	get_tree().quit()
