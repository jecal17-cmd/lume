extends Node2D
## Demonstracao (nao e teste): mede o custo de cada sala de uma area. A Lume e levada de ponta a ponta da sala
## e o pior quadro mostra o engasgo ao carregar a pintura. Uso:
## godot --rendering-driver opengl3 --disable-vsync res://test/desempenho.tscn -- --area=grota
func _ready() -> void:
	var area := "grota"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area="):
			area = a.substr(7)
	GameState.save_path = "user://desempenho.json"
	GameState.data["area"] = area
	var quadros := 240
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quadros="):
			quadros = int(a.substr(10))
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = "res://data/%s_layout.json" % area
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	player.set_physics_process(false)
	nivel.definir_alvo(player)
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(nivel.caminho_layout))
	print("sala   media ms  pior ms  desenhos  texturas MB  script ms  fisica ms  nos")
	var so := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sala="):
			so = a.substr(7)
	for s in layout["salas"]:
		if so != "" and s["id"] != so:
			continue
		var r: Array = s["rect"]
		var total := 0.0
		var pior := 0.0
		var desenhos := 0
		player.global_position = Vector2(r[0] + 100.0, r[1] + r[3] - 200.0)
		for i in 10:
			await get_tree().process_frame
		for i in quadros:
			player.global_position = Vector2(r[0] + 100.0 + (r[2] - 200.0) * i / float(quadros), r[1] + r[3] - 200.0)
			var t := Time.get_ticks_usec()
			await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			total += ms
			if ms > 100.0:
				print("  engasgo de %d ms em x=%d" % [ms, player.global_position.x - r[0]])
			pior = maxf(pior, ms)
			desenhos = maxi(desenhos, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		print("%-6s %8.2f %8.1f %9d %12.0f %10.2f %10.2f %6d" % [s["id"], total / quadros, pior, desenhos,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	get_tree().quit()
