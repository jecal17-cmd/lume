extends Node2D
## Cena pintada (docs/06-cenas-pintadas.md): a sala com cena.json usa a pintura e os blocos
## viram so fisica invisivel; "solidos" colidem; o objeto recebe a arte recortada no lugar certo;
## a pintura so carrega perto da camera. A sala sem cena segue desenhada.
## Uso: godot --headless res://test/test_cenas.tscn

var fails := 0

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _desenhos(sb: Node) -> int:
	var n := 0
	for c in sb.get_children():
		if c is Polygon2D or c is TextureRect or c is Sprite2D:
			n += 1
	return n

func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = "res://test/cenas/layout_teste.json"
	add_child(nivel)
	await get_tree().physics_frame
	await get_tree().physics_frame

	ok(nivel.tem_cena_em(Vector2(100, 100)), "sala pintada reconhecida")
	ok(not nivel.tem_cena_em(Vector2(3500, 100)), "sala sem cena segue desenhada")

	var blocos := []
	for c in nivel.get_children():
		if c is StaticBody2D and c.get_script() == null:
			blocos.append(c)
	var pintado = blocos.filter(func(b): return b.position.x < 3000 and b.position.y >= 899)
	var desenhado = blocos.filter(func(b): return b.position.x >= 3000)
	ok(pintado.size() == 1 and _desenhos(pintado[0]) == 0, "chao da sala pintada sem desenho, so colisao")
	ok(desenhado.size() == 1 and _desenhos(desenhado[0]) > 0, "chao da sala desenhada com textura")
	ok(get_tree().get_nodes_in_group("fisica_da_cena").size() == 3, "chao, galho e solido marcados como fisica da cena")

	var cena: Node2D = nivel.get_node("Cena_pintada")
	var pecas := cena.get_children()
	ok(pecas.size() == 3, "duas pecas de fundo e uma de frente")
	ok(pecas[1].position == Vector2(1500, 0) and pecas[1].scale == Vector2(1.5, 1.5), "peca na posicao e escala da cena")
	ok(pecas[2].z_index > 0 and pecas[0].z_index < 0, "fundo atras e frente na frente da Lume")
	ok(pecas.all(func(p): return p.texture == null), "pintura ainda nao carregada")
	nivel.carregar_cenas_perto(Rect2(0, 0, 3000, 900))
	ok(pecas.all(func(p): return p.texture != null), "pintura carregada com a sala perto")
	var longe: Node2D = nivel.get_node("Cena_longe")
	ok(longe.get_children().all(func(p): return p.texture == null), "sala longe nao carrega")
	nivel.carregar_cenas_perto(Rect2(20000, 0, 1920, 1080))
	ok(pecas.all(func(p): return p.texture == null), "pintura solta ao ir para longe")

	var enfeites := nivel.get_children().filter(func(c): return c is Sprite2D)
	ok(enfeites.is_empty(), "enfeite da sala pintada nao e desenhado por cima")

	var dorm: Node2D = get_tree().get_nodes_in_group("dormindo")[0]
	var arte: Sprite2D = null
	for c in dorm.get_children():
		if c is Sprite2D and c.visible:
			arte = c
	ok(arte != null, "plataforma dormente com a arte da cena")
	if arte != null:
		var canto: Vector2 = arte.get_global_transform() * Vector2.ZERO
		ok(canto.distance_to(Vector2(600, 600)) < 0.5, "arte no lugar exato da pintura (%s)" % canto)
		var larg: float = (arte.get_global_transform() * Vector2(80, 0)).x - canto.x
		ok(absf(larg - 120.0) < 0.5, "arte na escala da cena, sem esticar (%.1f)" % larg)

	# fisica: um corpo cai sobre o solido (rampa) e para nele
	var corpo := CharacterBody2D.new()
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 20)
	cs.shape = r
	corpo.add_child(cs)
	corpo.position = Vector2(2390, 500)
	add_child(corpo)
	var bateu := corpo.move_and_collide(Vector2(0, 400))
	ok(bateu != null and corpo.position.y < 700, "solido livre colide (parou em y=%.0f)" % corpo.position.y)
	corpo.position = Vector2(1300, 650)
	bateu = corpo.move_and_collide(Vector2(0, -100))
	ok(bateu == null, "galho vazado deixa passar por baixo")

	print("cenas falhas=", fails)
	get_tree().quit(fails)
