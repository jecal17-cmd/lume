extends Node2D
## Demonstracao (nao e teste): fotos da Lume lancando, sendo puxada e pendurada no gancho. Uso:
## godot --rendering-driver opengl3 res://test/captura_gancho.tscn -- --out=/tmp/cap/g
## Gera g_01.png ... (lancando, puxando, pendurada em varios angulos do balanco).
func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout

func _foto(n: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [_arg("out", "/tmp/cap/g"), n])

func _ready() -> void:
	Impacto.ligado = false
	GameState.save_path = "user://captura_gancho.json"
	GameState.areas_path = "res://test/areas/areas_teste.json"
	GameState.new_game()
	GameState.data["area"] = "gancho"
	GameState.data["gancho"] = true
	var game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.5)
	var p = game.player
	p.can_gancho = true
	p.global_position = Vector2(760, 860)
	p.facing = 1
	await _esperar(0.3)
	var n := 0
	await _foto(0)     # em pe, para comparar o tamanho
	Input.action_press("gancho")
	if _arg("filme", "0") == "1":
		# para --write-movie: aperta o gancho e solta depois de ~4 s
		var maximo := 0.0
		for i in 150:
			await _esperar(0.05)
			if p.gancho.fase == "pendurada":
				# o jogador empurra no sentido do balanco (embalo)
				var d: float = signf(p.gancho.giro) if i > 70 and absf(p.gancho.giro) > 0.15 else 0.0
				Input.action_release("move_left")
				Input.action_release("move_right")
				if d > 0.0:
					Input.action_press("move_right")
				elif d < 0.0:
					Input.action_press("move_left")
				maximo = maxf(maximo, absf(p.gancho.angulo))
				if i % 6 == 0:
					print("t=%.1f angulo=%.3f giro=%.3f" % [i * 0.1, p.gancho.angulo, p.gancho.giro])
		print("amplitude maxima (rad) ", maximo)
		Input.action_release("gancho")
		await _esperar(0.3)
		get_tree().quit()
		return
	if _arg("seq", "0") == "1":
		# sequencia natural: lancar, puxao, giro e balanco, uma foto a cada 0,05 s
		for i in 44:
			await _esperar(0.05)
			n += 1
			await _foto(n)
		Input.action_release("gancho")
		print("fotos ", n)
		get_tree().quit()
		return
	# lancando e puxando: fotos a cada 0,03 s
	for i in 14:
		await _esperar(0.035)
		if p.gancho.fase != "":
			n += 1
			await _foto(n)
		if p.gancho.fase == "pendurada":
			break
	# pendurada: balanco de um lado ao outro
	for a in [-0.9, -0.6, -0.3, 0.0, 0.3, 0.6, 0.9]:
		p.gancho.angulo = a
		p.gancho.giro = 0.0
		await _esperar(0.05)
		n += 1
		await _foto(n)
	Input.action_release("gancho")
	print("fotos ", n)
	get_tree().quit()
