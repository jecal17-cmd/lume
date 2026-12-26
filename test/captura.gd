extends Node2D
## Demonstracao (nao e teste): tira uma foto da sala. Uso:
## godot --rendering-driver opengl3 res://test/captura.tscn -- --x=11000 --y=0 --out=/tmp/a.png [--acordar] [--fisico] [--tecla=move_up]
## --tedio=S: finge S segundos parada (10 olha, 12 brava, 15 fogo); --frames=N espera N quadros depois; --garca: a Lume evoluida; --toque: HUD de toque com todos os poderes; --polegar=dx:dy poe um dedo no direcional
func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _ready() -> void:
	if OS.get_cmdline_user_args().has("--caixas"):   # desenha todas as formas de colisao (corpos e Hitbox dos bichos, Lume)
		get_tree().debug_collisions_hint = true
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	var area := _arg("area", "")   # ex.: --area=mangue
	if area != "":
		nivel.caminho_layout = "res://data/%s_layout.json" % area
	add_child(nivel)
	if OS.get_cmdline_user_args().has("--garca"):   # a Lume evoluida (depois do Boitata)
		GameState.data["garca"] = true
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(float(_arg("x", "200")), float(_arg("y", "900")))
	add_child(player)
	nivel.definir_alvo(player)
	if OS.get_cmdline_user_args().has("--ar"):      # com a nevoa da area
		GameState.save_path = "user://captura.json"
		GameState.data["area"] = area if area != "" else "raizes"
		var ar = preload("res://scripts/systems/ambiente.gd").new()
		add_child(ar)
		ar.entrar_area()
		var pf = preload("res://scripts/systems/profundidade.gd").new()
		add_child(pf)
		pf.entrar_area()
	if OS.get_cmdline_user_args().has("--parar"):
		player.set_physics_process(false)
	if _arg("tecla", "") != "":                     # foto em movimento (ex.: --tecla=move_up no cipo)
		Input.action_press(_arg("tecla", ""))
	for i in 40:
		await get_tree().physics_frame
	if _arg("tedio", "") != "":                     # foto da tedio: --tedio=S finge S s parada (depois de pousar)
		player._tedio.ocioso = float(_arg("tedio", "0"))
	if OS.get_cmdline_user_args().has("--acordar"):
		for p in get_tree().get_nodes_in_group("dormindo"):
			p.acordar()
	_posar(nivel, player)
	if OS.get_cmdline_user_args().has("--toque"):
		for k in ["gancho", "mergulho", "brasa"]:
			GameState.data[k] = true
		var hud = load("res://scenes/ui/hud.tscn").instantiate()
		add_child(hud)
		await get_tree().process_frame
		hud._mostrar_toque(true)
		hud._atualizar_verticais()
		if _arg("polegar", "") != "" and hud.get("direcional") != null:
			var t := InputEventScreenTouch.new()
			var tela: Vector2 = get_viewport().get_visible_rect().size
			t.pressed = true
			t.position = Vector2(260, tela.y - 260)
			hud.direcional._input(t)
			var d := InputEventScreenDrag.new()
			d.position = t.position + Vector2(float(_arg("polegar", "0:0").get_slice(":", 0)), float(_arg("polegar", "0:0").get_slice(":", 1)))
			hud.direcional._input(d)
	if _arg("zoom", "") != "":                      # --zoom=0.5: ve mais da sala de uma vez
		nivel.camera.zoom = Vector2.ONE * float(_arg("zoom", "1.35"))
	for i in int(_arg("frames", "60")):
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_arg("out", "/tmp/cap/a.png"))
	get_tree().quit()

## Foto do soco-boi numa pose, com o bote mirado em --bote=x:y e o ninhal aceso (--luz=1).
func _posar(nivel: Node2D, player: Node2D) -> void:
	var pose := _arg("pose", "")
	var luta := nivel.get_node_or_null("SocoLuta")
	if _arg("curupira", "") != "":      # --curupira=tonto:46400
		var c := nivel.get_node("CurupiraLuta")
		c.set_physics_process(false)
		c._muro(c.arena_esq)
		c._deixar_trilhas("fase1")
		c._trilha_t = 9.0
		c._cur.pose = _arg("curupira", "").get_slice(":", 0)
		c._cur.position.x = float(_arg("curupira", "").get_slice(":", 1))
		c._cur.vulneravel = c._cur.pose == "tonto"
		nivel.travar_camera(c.arena_esq)
	if _arg("onda", "") != "":          # --onda=71700
		luta._agua.position.y = luta.mare_y
		luta._soco.position.y = luta.piso_y - luta.BOIA
		var o := preload("res://scripts/objects/onda.gd").new()
		o.altura = -luta.ONDA_TOPO
		o.k = 1.0
		o.position = Vector2(float(_arg("onda", "0")), luta.mare_y)
		luta.add_child(o)
	if pose == "" or luta == null:
		return
	luta.set_physics_process(false)
	luta._gen += 1
	luta._luz_final = float(_arg("luz", "0"))
	luta.queue_redraw()
	luta._soco.position.x = float(_arg("soco", str(luta._soco.position.x)))
	luta._soco.olhando = signf(player.global_position.x - luta._soco.position.x)
	luta._soco.descansar_cabeca()
	luta._soco.pose = pose
	if pose in ["bote", "preso"]:
		luta._soco.vulneravel = pose == "preso"
		luta._soco.mover_cabeca_para(luta._soco.ponta_do_bote(player.global_position))
	if pose in ["dormindo", "cantando", "cansado"]:
		luta._soco.position = luta.ninho
		luta._no_ninho()
	if _arg("escora", "") != "":
		luta._fechar(true)
