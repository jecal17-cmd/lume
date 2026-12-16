extends Node2D
## Contato com o chao e desfecho dos bichos (docs/01, "Contato e impacto").
## - Pes no chao: a base opaca da arte fica a no maximo 6 px da superficie (nem flutua, nem afunda).
## - Derrubado: o bicho sai do grupo "inimigos" na hora, nao fere mais, cai no chao sem
##   atravessar, fica de costas encostado e some em ate 3 s.
## Uso: godot --headless res://test/test_contato.tscn

const CHAO := 600.0
const TOLERA := 6.0

var fails := 0
var player

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _bloco(r: Rect2) -> void:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	sb.add_child(cs)
	sb.position = r.get_center()
	add_child(sb)

## y no mundo do pixel opaco mais baixo da arte (de costas: o mais alto da imagem).
func base_arte(sp: Sprite2D) -> float:
	var l := Pes.linhas_opacas(sp.texture)
	var h := float(sp.texture.get_height())
	var y: float = (h - l.x) if sp.flip_v else l.y
	var local := Vector2(0, y - (h / 2.0 if sp.centered else 0.0)) + sp.offset
	return (sp.get_global_transform() * local).y

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	Impacto.ligado = false
	GameState.data["planar"] = false
	_bloco(Rect2(-3000, CHAO, 12000, 60))
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(-2000, CHAO - 60)
	add_child(player)
	await _quadros(40)
	var d: float = base_arte(player.sprite) - CHAO
	ok(absf(d) <= TOLERA, "Lume parada com os pes no chao (dif=%.1f px)" % d)

	# pes no chao, pose a pose
	var poses := {"sapo": ["parado", "incha", "salto", "assustado"], "taturana": ["andando", "enrolada"],
		"tatu": ["aberto"], "lacraia": ["andando_1", "andando_2", "costas"]}
	var x := 0.0
	for tipo in poses:
		var n = _novo(tipo, Vector2(x, CHAO - 80))
		if tipo == "lacraia":
			n.set("_estado", "chao")
		await _quadros(60)
		for p in poses[tipo]:
			n._mostrar(p)
			d = base_arte(n.sprite) - CHAO
			ok(absf(d) <= TOLERA, "%s %s com os pes no chao (dif=%.1f px)" % [tipo, p, d])
		n.queue_free()
		x += 400.0
	var b = load("res://scenes/enemies/beetle.tscn").instantiate()
	b.position = Vector2(x, CHAO - 60)
	add_child(b)
	await _quadros(60)
	d = base_arte(b.sprite) - CHAO
	ok(absf(d) <= TOLERA, "besouro andando com os pes no chao (dif=%.1f px; antes 29)" % d)
	b.queue_free()

	# derrubados: um de cada
	x = 3000.0
	for tipo in ["sapo", "taturana", "tatu", "lacraia", "aranha", "besouro", "morcego"]:
		var n = _derrubavel(tipo, Vector2(x, CHAO - 80))
		await _quadros(30)
		if tipo == "tatu":
			n.set("_estado", "aberto")
		player.global_position = Vector2(x - 60, CHAO - 40)
		player._invuln = 0.0
		player.light = 5
		var hp: int = n.hp
		for i in hp:
			n.levar_dano(1, player.global_position)
			await _quadros(1)
		ok(not n.is_in_group("inimigos"), "%s derrubado sai do grupo dos inimigos na hora" % tipo)
		var menor_dif := INF
		var achou_caido := false
		var luz: int = player.light
		for i in 200:
			await _quadros(1)
			if not is_instance_valid(n):
				break
			var des = null
			for c in n.get_children():
				if c is Desfecho:
					des = c
			if des != null and des.estado() == "caido":
				achou_caido = true
				var dd: float = base_arte(n.sprite) - CHAO
				menor_dif = minf(menor_dif, absf(dd))
		ok(achou_caido, "%s derrubado cai e fica de costas no chao" % tipo)
		ok(menor_dif <= TOLERA, "%s caido encosta no chao sem atravessar (dif=%.1f px)" % [tipo, menor_dif])
		ok(not is_instance_valid(n), "%s some sozinho depois de se apagar" % tipo)
		ok(player.light == luz, "%s derrubado nao fere a Lume (luz=%d)" % [tipo, player.light])
		x += 500.0
	print("TEST_CONTATO falhas=", fails)
	get_tree().quit(fails)

func _novo(tipo: String, pos: Vector2) -> Node:
	var n = load("res://scripts/enemies/%s.gd" % tipo).new()
	n.position = pos
	if tipo == "lacraia":
		n.set("bloco", Rect2(-9000, -9000, 10, 10))
	add_child(n)
	return n

func _derrubavel(tipo: String, pos: Vector2) -> Node:
	if tipo == "besouro":
		var b = load("res://scenes/enemies/beetle.tscn").instantiate()
		b.position = pos
		add_child(b)
		return b
	if tipo == "morcego":
		var m = load("res://scenes/enemies/bat.tscn").instantiate()
		m.position = pos + Vector2(0, -200)   # bicado no ar: tem que cair ate o chao
		add_child(m)
		m.set("estado", "voo")
		return m
	if tipo == "aranha":
		var a = _novo("aranha", pos + Vector2(0, -300))
		a.set("fio", 200.0)
		return a
	var n = _novo(tipo, pos)
	if tipo == "lacraia":
		n.set("_estado", "chao")
	return n
