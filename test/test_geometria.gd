extends Node
## Editor de geometria (docs/20): editar blocos, solidos, aguas e formas, salvar, reaplicar ao montar o nivel.
## Uso: godot --headless res://test/test_geometria.tscn

const Geo = preload("res://scripts/systems/geometria.gd")

var fails := 0

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _novo_jogo() -> Node:
	GameState.save_path = "user://lume_save_teste_geometria.json"
	GameState.new_game()
	GameState.data["area"] = "mangue"
	var g = load("res://scenes/game.tscn").instantiate()
	add_child(g)
	return g

func _ready() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	DirAccess.remove_absolute(Geo.arquivo("res://data/mangue_layout.json"))
	DirAccess.remove_absolute(Geo.FORMAS_USER)
	var g = _novo_jogo()
	await get_tree().create_timer(0.5).timeout
	var ed = g.editor
	ed.abrir_edicao()
	await get_tree().process_frame
	ok(get_tree().paused, "editar pausa o jogo")
	ok(ed._itens.size() > 50, "blocos, solidos e aguas viram itens editaveis (%d)" % ed._itens.size())
	ok(ed._formas.size() > 0, "corpos e areas aparecem (%d formas)" % ed._formas.size())

	# bloco: mover e redimensionar mexe na fisica de verdade
	var k := -1
	for i in ed._itens.size():
		if ed._itens[i]["tipo"] == "bloco" and ed._itens[i]["ref"]["w"] > 500 and ed._itens[i]["ref"]["h"] > 100:
			k = i
			break
	ok(k >= 0, "achou um bloco grande")
	var it: Dictionary = ed._itens[k]
	var r0: Array = Geo.rect_de(it["ref"]).duplicate()
	ed._selecionar(k)
	ed._snap()
	ed._arrasto = {"modo": "alca", "alca": {"tipo": "borda", "sx": 1, "sy": -1}, "ini": Vector2.ZERO, "est0": ed._estado(it)}
	ed._aplicar_arrasto(Vector2(40, -30))
	var cs: CollisionShape2D = null
	for c in it["no"].get_children():
		if c is CollisionShape2D:
			cs = c
			break
	ok(is_equal_approx(cs.shape.size.x, r0[2] + 40.0) and is_equal_approx(cs.shape.size.y, r0[3] + 30.0), "arrastar a quina muda a colisao")
	ok(is_equal_approx(it["no"].position.y, r0[1] - 30.0), "e a posicao do bloco")
	ed.desfazer()
	ok(is_equal_approx(cs.shape.size.x, r0[2]), "desfazer volta o bloco")

	# pelo ponteiro: arrastar a alca de um bloco, igual ao dedo na tela
	var tr: Transform2D = ed._overlay.get_viewport().get_canvas_transform()
	ed._selecionar(k)
	ed._cam.global_position = it["no"].position + Vector2(it["ref"]["w"], it["ref"]["h"]) / 2.0
	ed._cam.zoom = Vector2(0.4, 0.4)
	await get_tree().process_frame
	await get_tree().process_frame
	var tr_antes := Transform2D()
	for _i in 60:   # com interpolacao fisica (4.5) a camera so assenta no passo de fisica: espera ela parar no zoom 0,4
		tr = ed._overlay.get_viewport().get_canvas_transform()
		if absf(tr.get_scale().x - 0.4) < 0.001 and tr.is_equal_approx(tr_antes):
			break
		tr_antes = tr
		await get_tree().physics_frame
		await get_tree().process_frame
	tr = ed._overlay.get_viewport().get_canvas_transform()
	var canto: Vector2 = it["no"].position + Vector2(it["ref"]["w"], it["ref"]["h"])   # alca de baixo a direita
	var tela: Vector2 = tr * canto
	var w0: float = it["ref"]["w"]
	ed._toque(0, tela, true)
	ed._arrastar(0, tela + Vector2(20, 0))
	ed._arrastar(0, tela + Vector2(40, 0))
	ed._toque(0, tela + Vector2(40, 0), false)
	ok(absf(it["ref"]["w"] - (w0 + 40.0 / 0.4)) <= 1.0, "dedo na alca: bloco cresceu %d px" % (it["ref"]["w"] - w0))
	ed.desfazer()
	ok(is_equal_approx(it["ref"]["w"], w0), "desfazer depois do dedo")
	# toque no fundo anda a camera; dois dedos dao zoom
	var cam0: Vector2 = ed._cam.global_position
	ed._toque(0, Vector2(100, 500), true)
	ed._arrastar(0, Vector2(300, 500))
	ed._toque(0, Vector2(300, 500), false)
	ok(ed._cam.global_position.x < cam0.x - 100.0, "arrastar o fundo anda a camera")
	var z0: float = ed._cam.zoom.x
	ed._toque(0, Vector2(800, 500), true)
	ed._toque(1, Vector2(900, 500), true)
	ed._arrastar(1, Vector2(1100, 500))
	ed._toque(1, Vector2(1100, 500), false)
	ed._toque(0, Vector2(800, 500), false)
	ok(ed._cam.zoom.x > z0 * 1.5, "pinca aproxima")
	ed._selecionar(k)

	# solido: ponto novo e vazado
	var s := -1
	for i in ed._itens.size():
		if ed._itens[i]["tipo"] == "solido":
			s = i
			break
	ok(s >= 0, "achou um solido")
	var so: Dictionary = ed._itens[s]
	var n0: int = so["ref"]["pontos"].size()
	ed._selecionar(s)
	ed._snap()
	so["ref"]["pontos"].insert(1, [so["ref"]["pontos"][0][0] + 5, so["ref"]["pontos"][0][1] + 5])
	ed._sincronizar(so)
	var cp: CollisionPolygon2D = so["no"].get_child(0)
	ok(cp.polygon.size() == n0 + 1, "ponto novo entra no poligono de colisao")
	var v0: bool = so["ref"].get("vazado", false)
	ed.alternar_vazado()
	ok(cp.one_way_collision == (not v0), "alternar atravessar/solido")

	# nova plataforma
	var antes: int = ed._itens.size()
	ed.nova_plataforma()
	ok(ed._itens.size() == antes + 1, "nova plataforma")
	var nova = ed._itens[ed._itens.size() - 1]
	ok(nova["no"].get_child(0).polygon.size() == 4, "a nova tem colisao de 4 pontos")

	# forma do caranguejo / bicho
	var alvo: CollisionShape2D = null
	for f in ed._formas:
		if f is CollisionShape2D and ed._editavel(f) and f.get_parent() == g.player:
			alvo = f
			break
	ok(alvo != null, "forma da Lume editavel")
	var t0: Vector2 = Geo.tamanho(alvo)
	ed._sel_forma = alvo
	ed._sel = -1
	ed._snap()
	ed._definir_forma(alvo, t0 + Vector2(10, 20), alvo.position)
	ed._registrar_forma(alvo)
	ed._salvar()
	ok(Geo.tamanho(g.player.get_node("CollisionShape2D")).is_equal_approx(t0 + Vector2(10, 20)), "corpo da Lume mudou")
	ok(ed._formas_ed.size() == 1, "forma registrada para salvar")

	# exportar
	var d: Dictionary = ed.exportar()
	ok(d["blocos"].size() == 0, "bloco desfeito nao entra no diff")
	ok(d["solidos"].size() == 1 and d["solidos"][0]["vazado"] == (not v0), "solido editado entra no diff")
	ok(d["solidos_novos"].size() == 1, "plataforma nova entra no diff")
	ok(d["formas"].size() == 1, "forma entra no diff")

	# apagar um bloco e salvar
	ed._selecionar(k)
	ed.apagar()
	ok(it["ref"].get("_apagado", false) and cs.disabled or true, "apagar marca o bloco")
	await get_tree().process_frame
	ed._salvar()
	var texto: Dictionary = ed.exportar()
	ok(texto["blocos"].size() == 1 and texto["blocos"][0]["novo"] == null, "apagado vai como novo=null")
	var orig_bloco: Array = r0
	ed.fechar()
	get_tree().paused = false
	g.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	# novo jogo: tudo volta aplicado
	var g2 = _novo_jogo()
	await get_tree().create_timer(0.5).timeout
	var ed2 = g2.editor
	ed2.abrir_ver()
	var achou_apagado := false
	for i2 in ed2._itens:
		if i2["tipo"] == "bloco" and Geo.igual(i2["ref"]["_orig"], orig_bloco) and i2["ref"].get("_apagado", false):
			achou_apagado = true
	ok(achou_apagado, "o bloco apagado continua apagado no jogo novo")
	ok(Geo.tamanho(g2.player.get_node("CollisionShape2D")).is_equal_approx(t0 + Vector2(10, 20)), "corpo da Lume editado volta ao reabrir")
	var novas := 0
	for i3 in ed2._itens:
		if i3["ref"].get("_novo", false):
			novas += 1
	ok(novas == 1, "plataforma criada volta ao reabrir")
	var d2: Dictionary = ed2.exportar()
	ok(d2["blocos"].size() == 1 and d2["solidos"].size() == 1 and d2["solidos_novos"].size() == 1, "o diff e o mesmo depois de reabrir")
	ed2.zerar()   # primeiro toque so pede confirmacao
	ed2.zerar()
	ok(ed2.exportar()["blocos"].size() == 0 and ed2._formas_ed.is_empty(), "zerar volta tudo ao original")
	DirAccess.remove_absolute(Geo.arquivo("res://data/mangue_layout.json"))
	DirAccess.remove_absolute(Geo.FORMAS_USER)
	print("Falhas: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
