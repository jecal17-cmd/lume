extends Node2D
## Bichos novos das Raizes: cada um se comporta como no docs/01.
## Uso: godot --headless res://test/test_bichos.tscn

const CHAO := 600.0

var player
var fails := 0
var bichos := []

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

func _ready() -> void:
	GameState.data["planar"] = false
	_bloco(Rect2(-2000, CHAO, 8000, 40))
	_bloco(Rect2(3000, 300, 400, 70))       # raiz que a lacraia contorna
	player = load("res://scenes/player/player.tscn").instantiate()
	add_child(player)
	await _quadros(2)

	# aranha: desce quando a Lume passa embaixo, fere no fio, sobe; Assobio esconde
	await _preparar(1000)
	var a = _novo("aranha", Vector2(1000, 200), {"fio": 330.0})
	await _quadros(60)
	ok(a.estado() in ["desce", "parada"], "aranha desceu no fio com a Lume embaixo (%s)" % a.estado())
	ok(player.light == 4, "aranha no fio feriu a Lume (luz=%d)" % player.light)
	a.atordoar(2.0)
	await _quadros(30)
	ok(a.estado() == "escondida" and a.global_position.y < 400.0, "Assobio: aranha recolheu o fio")
	player._invuln = 0.0
	player.light = 5
	await _quadros(200)
	ok(a.estado() in ["alto", "desce", "parada"], "aranha volta depois de 3 s (%s)" % a.estado())

	# aranha bicada na hora certa: a Lume nao perde luz
	await _preparar(1000)
	a = _novo("aranha", Vector2(1040, 200), {"fio": 340.0})
	await _quadros(50)
	player.facing = 1
	player._atacar()
	await _quadros(20)
	ok(a.hp == 1, "aranha bicada no fio perdeu 1 (hp=%d)" % a.hp)
	ok(player.light == 5, "bicar a aranha primeiro nao tirou luz (luz=%d)" % player.light)

	# sapo: incha (aviso) e salta na direcao da Lume; Assobio: pula para tras e fica quieto
	await _preparar(1000)
	var s = _novo("sapo", Vector2(1300, CHAO - 17), {})
	var viu_incha := false
	var viu_salto := false
	for i in 150:
		await _quadros(1)
		viu_incha = viu_incha or s.estado() == "incha"
		viu_salto = viu_salto or s.estado() == "salto"
	ok(viu_incha and viu_salto, "sapo avisou inchando e saltou")
	ok(s.global_position.x < 1300.0, "sapo saltou na direcao da Lume (x=%d)" % s.global_position.x)
	var x0: float = s.global_position.x
	s.atordoar(2.0)
	await _quadros(40)
	ok(s.estado() == "assustado" and s.global_position.x > x0, "Assobio: sapo pulou para longe da Lume")
	ok(s.hp == 3, "sapo tem 3 de vida")

	# formigas: o bico nao resolve e o contato fere; Assobio abre a fila
	await _preparar(1000)
	var f = _novo("formigas", Vector2(1010, CHAO - 7), {"largura": 160.0})
	await _quadros(10)
	ok(player.light == 4, "fila de formigas fere no contato (luz=%d)" % player.light)
	player._invuln = 0.0
	player._protegida.clear()
	player.global_position.x = 960
	await _quadros(5)
	player._atacar()
	await _quadros(2)
	ok(not player.protegida_de(f), "bicar a fila nao protege a Lume")
	f.atordoar(2.0)
	await _quadros(3)
	ok(f.aberta(), "Assobio abre a fila")
	player._invuln = 0.0
	player.light = 5
	player.global_position.x = 1080
	await _quadros(30)
	ok(player.light == 5, "com a fila aberta a Lume passa (luz=%d)" % player.light)
	await _quadros(120)
	ok(not f.aberta(), "a fila fecha de novo depois de 2 s")

	# lacraia: contorna o bloco; no teto nao leva bicada; Assobio derruba de costas
	await _preparar(2600)
	var l = _novo("lacraia", Vector2(3000, 300), {"bloco": Rect2(3000, 300, 400, 70)})
	var lados := {}
	for i in 700:
		await _quadros(1)
		lados[l.lado()] = true
	ok(lados.has("topo") and lados.has("dir") and lados.has("base"), "lacraia contorna o bloco (%s)" % str(lados.keys()))
	while l.lado() != "base":
		await _quadros(1)
	ok(not l.pode_levar_bicada(), "lacraia no teto nao leva bicada")
	l.atordoar(2.0)
	for i in 80:
		await _quadros(1)
	ok(l.estado() == "atordoada" and l.global_position.y > CHAO - 40.0, "Assobio: lacraia caiu do teto atordoada")
	ok(l.pode_levar_bicada() and not l.pode_ferir(), "caida de costas: bicavel e nao fere")

	# taturana: fere mesmo bicada; Assobio enrola
	await _preparar(1000)
	player.facing = 1
	player._atacar()
	var t = _novo("taturana", Vector2(1030, CHAO - 11), {})
	await _quadros(30)
	ok(t.hp == 1, "taturana bicada perdeu 1 (hp=%d)" % t.hp)
	ok(player.light == 4, "taturana fere mesmo bicada (espinhos) (luz=%d)" % player.light)
	t.atordoar(2.0)
	await _quadros(2)
	ok(t.enrolada(), "Assobio: taturana se enrolou")

	# tatu-bola: em bola nao leva bicada; aberto leva; Assobio para a bola
	await _preparar(600)
	var b = _novo("tatu", Vector2(1200, CHAO - 17), {"patrol_left": -200.0, "patrol_right": 200.0})
	var viu_bola := false
	for i in 200:
		await _quadros(1)
		if b.estado() == "bola":
			viu_bola = true
			break
	ok(viu_bola, "tatu fechou em bola e rolou")
	b.levar_dano(1, b.global_position + Vector2(-30, 0))
	ok(b.hp == 3, "tatu em bola nao leva bicada")
	b.atordoar(2.0)
	await _quadros(3)
	var xb: float = b.global_position.x
	ok(b.estado() == "fechado", "Assobio: o tatu parou de rolar")
	await _quadros(30)
	ok(absf(b.global_position.x - xb) < 2.0, "parado onde estava")
	await _quadros(40)
	ok(b.estado() == "aberto", "abre 1 s depois do Assobio")
	b.levar_dano(1, b.global_position + Vector2(-30, 0))
	ok(b.hp == 2, "tatu aberto leva a bicada (hp=%d)" % b.hp)

	print("TEST_BICHOS falhas=", fails)
	get_tree().quit(fails)

func _novo(tipo: String, pos: Vector2, props: Dictionary):
	var n = load("res://scripts/enemies/%s.gd" % tipo).new()
	n.position = pos
	for k in props:
		n.set(k, props[k])
	add_child(n)
	bichos.append(n)
	return n

func _preparar(x: float) -> void:
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	bichos.clear()
	player.global_position = Vector2(x, CHAO - 42)
	player.velocity = Vector2.ZERO
	player.facing = 1
	player.light = 5
	player._invuln = 0.0
	player._attack_cd = 0.0
	player._protegida.clear()
	player.attack_shape.disabled = true
	await _quadros(20)

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
