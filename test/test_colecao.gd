extends Node
## Colecionaveis e menu: 20 itens, 12 ecos, 6 murais, um Cururu por area, contagens do Registro, mapa e opcao de tremor.

const Dados = preload("res://scripts/systems/dados.gd")
const AREAS := ["raizes", "mangue", "grota", "mata", "mares", "sertao", "coracao"]
var fails := 0

func ok(c: bool, nome: String) -> void:
	print(("PASS: " if c else "FAIL: ") + nome)
	if not c:
		fails += 1

func _ready() -> void:
	var itens := Dados.carregar("res://data/itens.json")
	var murais := Dados.carregar("res://data/murais.json")
	var postos := {}
	var pintados := {}
	var ecos := {}
	for a in AREAS:
		var lay := Dados.carregar("res://data/%s_layout.json" % a)
		for it in lay.get("itens", []):
			ok(itens.has(it["id"]), "%s: item %s tem texto" % [a, it["id"]])
			ok(not postos.has(it["id"]), "%s: item %s num lugar so" % [a, it["id"]])
			postos[it["id"]] = true
		for m in lay.get("murais", []):
			pintados[m["id"]] = true
		for e in lay.get("ecos", []):
			ecos[e["id"]] = true
		ok(lay.get("cururus", []).size() == 1, "%s: um Cururu" % a)
		ok(_enterrados(lay).is_empty(), "%s: nenhum bicho nasce dentro do chao (%s)" % [a, _enterrados(lay)])
	var sem_pena := itens.keys().filter(func(id): return not itens[id].get("pena", false))
	ok(sem_pena.size() == 20, "20 itens (%d)" % sem_pena.size())
	ok(itens.size() - sem_pena.size() == 20, "20 penas (%d)" % (itens.size() - sem_pena.size()))
	ok(pintados.size() == 6 and pintados.keys().all(func(id): return murais.has(id)), "6 murais com texto (%s)" % [pintados.keys()])
	ok(ecos.size() == 12, "12 ecos (%d)" % ecos.size())

	GameState.data["items"] = ["raiz_mestra"]
	GameState.data["rooms"] = ["r1", "r2"]
	var hud = preload("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	await get_tree().process_frame
	hud._pausa_registro()
	var txt: String = hud._pausa_lista.text
	ok(txt.contains("Itens: 1 de 20") and txt.contains("Murais: 0 de 6") and txt.contains("Ecos: 0 de 12"), "o Registro conta o que falta")
	ok(not hud._mapa.visible, "o Registro nao mostra o mapa")
	hud._pausa_mapa()
	ok(hud._mapa.visible and hud._mapa._areas.size() == 1, "o mapa desenha so a area visitada")
	ok(hud._mapa._areas[0]["no"].texture.get_image().get_pixel(30, 56).r > 0.5, "a silhueta da sala vista aparece")
	GameState.data["marcas"] = []
	hud._mapa.marcar(Vector2(300, 200))
	ok(GameState.data["marcas"].size() == 1, "tocar no mapa poe uma marca")
	hud._mapa.marcar(Vector2(305, 203))
	ok(GameState.data["marcas"].is_empty(), "tocar na marca tira")
	var z: Vector2 = hud._mapa._escala()
	hud._mapa.aproximar(1)
	ok(hud._mapa._escala().x > z.x, "o mapa aproxima")
	var pos: bool = Opcoes.mapa_posicao
	Opcoes.mapa_posicao = not pos
	await get_tree().process_frame
	Opcoes.mapa_posicao = pos
	GameState.data["rooms"] = []
	for a in AREAS:
		for s in Dados.carregar("res://data/%s_layout.json" % a)["salas"]:
			GameState.data["rooms"].append(s["id"])
	var ms := Time.get_ticks_msec()
	hud._mapa.abrir()
	ms = Time.get_ticks_msec() - ms
	ok(hud._mapa._areas.size() == 7 and ms < 400, "o mundo inteiro abre depressa (%d ms)" % ms)
	for a in hud._mapa._areas:
		for b in hud._mapa._areas:
			if a != b:
				ok(not Rect2(a["ret"].position + a["desvio"], a["ret"].size).intersects(Rect2(b["ret"].position + b["desvio"], b["ret"].size)), "%s nao cobre %s no mapa" % [a["id"], b["id"]])

	# corrida: as penas tambem dao velocidade
	GameState.data["items"] = []
	ok(is_equal_approx(GameState.corrida(), 0.2), "corrida comeca 20% mais veloz que o passo")
	GameState.data["items"] = itens.keys()
	ok(is_equal_approx(GameState.corrida(), 0.5), "com as 20 penas, 50%")
	GameState.data["items"] = []
	var chao := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	forma.shape = RectangleShape2D.new()
	forma.shape.size = Vector2(8000, 100)
	chao.add_child(forma)
	chao.position = Vector2(4000, 5050)
	add_child(chao)
	var p = preload("res://scenes/player/player.tscn").instantiate()
	add_child(p)
	p.colocar_em(Vector2(200, 4960))
	await get_tree().create_timer(0.4).timeout
	Input.action_press("move_right")
	await get_tree().create_timer(0.5).timeout
	ok(absf(p.velocity.x - 220.0) < 2.0, "o passo curto nao mudou (%.0f)" % p.velocity.x)
	await get_tree().create_timer(1.2).timeout
	ok(absf(p.velocity.x - 264.0) < 2.0, "andando sem parar, ela corre (%.0f)" % p.velocity.x)
	Input.action_release("move_right")
	Input.action_press("move_left")
	await get_tree().create_timer(0.4).timeout
	ok(absf(p.velocity.x + 220.0) < 2.0, "virar recomeca do passo (%.0f)" % p.velocity.x)
	Input.action_release("move_left")

	var antes: bool = Opcoes.tremor
	Opcoes.definir_tremor(false, false)
	var cam := Camera2D.new()
	add_child(cam)
	cam.make_current()
	Impacto.tremer(get_viewport(), 20.0, 0.3)
	await get_tree().process_frame
	await get_tree().process_frame
	ok(cam.offset == Vector2.ZERO, "sem tremor, a camera fica parada")
	Opcoes.definir_tremor(antes, false)

	# som e nevoa de cada area
	var ar = preload("res://scripts/systems/ambiente.gd").new()
	add_child(ar)
	for a in AREAS:
		GameState.data["area"] = a
		ar.entrar_area()
		ok(ar._som.playing and ar._ret.visible, "%s tem som de fundo e nevoa" % a)
	for nome in ["bicada", "queda", "gancho", "item", "chama", "eco", "agua", "brasa", "raizes"]:
		var som := Sons.tocar(p, nome)
		ok(som != null and som.playing, "som %s" % nome)
		if som != null:
			som.free()

	# a trilha ganha um instrumento a cada canto
	var tr = preload("res://scripts/systems/trilha.gd").new()
	add_child(tr)
	for flag in ["mangue_curado", "grota_curada", "mata_curada", "mares_curada", "sertao_curado", "coracao_curado"]:
		GameState.data[flag] = false
	GameState.data["area"] = "mangue"
	tr.entrar_area()
	tr._process(10.0)
	ok(tr.instrumentos().is_empty() and not tr.playing, "o mangue comeca calado")
	GameState.data["mangue_curado"] = true
	tr._process(10.0)
	ok(tr.instrumentos() == ["base", "berimbau"] and tr.playing, "o canto do mangue traz o berimbau (%s)" % [tr.instrumentos()])
	GameState.data["area"] = "grota"
	for flag in ["grota_curada", "mata_curada", "mares_curada", "sertao_curado", "coracao_curado"]:
		GameState.data[flag] = true
	tr.entrar_area()
	tr._process(10.0)
	ok(tr.instrumentos().size() == 7, "com todos os cantos, todos os instrumentos")
	GameState.data["area"] = "raizes"
	tr.entrar_area()
	tr._process(10.0)
	ok(not tr.playing, "nas Raizes toca a musica delas")

	print("colecao falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)

## Bichos que o layout poe dentro de um bloco cheio (o bicho que vive no teto ou na toca fica de fora).
func _enterrados(lay: Dictionary) -> Array:
	var r := []
	for b in lay["bichos"]:
		if b["tipo"] in ["aranha", "moreia"]:
			continue
		for c in lay["blocos"]:
			if not c.get("vazado", false) and Rect2(c["x"], c["y"], c["w"], c["h"]).grow(-4).has_point(Vector2(b["x"], b["y"])):
				r.append("%s %d" % [b["tipo"], b["x"]])
	return r
