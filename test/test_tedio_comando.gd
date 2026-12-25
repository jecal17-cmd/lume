extends Node2D
## Depois da baforada do tedio, a Lume executa o comando que o jogador mandou (segurado ou toque curto).
## Uso: godot --rendering-driver opengl3 res://test/test_tedio_comando.tscn   (com tela; no xvfb funciona)
var fails := 0

func ok(cond: bool, nome: String) -> void:
	print(("PASS: " if cond else "FAIL: "), nome)
	if not cond:
		fails += 1

func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	add_child(nivel)
	var p = load("res://scenes/player/player.tscn").instantiate()
	p.position = Vector2(200.0, 900.0)
	add_child(p)
	nivel.definir_alvo(p)
	for i in 60:
		await get_tree().physics_frame
	# 1) segurando a direita
	p._tedio.ocioso = Tedio.T_OLHA + Tedio.T_BRAVA + Tedio.T_FOGO + 0.5
	for i in 30:
		await get_tree().physics_frame
	ok(p._tedio.estagio == Tedio.Estagio.FOGO, "em fogo")
	var x0: float = p.position.x
	Input.action_press("move_right")
	for i in 60:      # 1 s: ainda travada
		await get_tree().physics_frame
	ok(p._tedio.travado() and absf(p.position.x - x0) < 4.0, "durante a baforada nao anda (dx=%.1f)" % (p.position.x - x0))
	for i in 240:     # passa da trava
		await get_tree().physics_frame
	ok(p.position.x - x0 > 40.0, "depois da baforada anda para onde mandou (dx=%.1f)" % (p.position.x - x0))
	Input.action_release("move_right")
	for i in 60:
		await get_tree().physics_frame
	# 2) toque curto no pulo durante a baforada
	p._tedio.ocioso = Tedio.T_OLHA + Tedio.T_BRAVA + Tedio.T_FOGO + 0.5
	for i in 30:
		await get_tree().physics_frame
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	var subiu := false
	var travou_pulo := true
	for i in 360:
		await get_tree().physics_frame
		if p._tedio.travado() and p.velocity.y < -50.0:
			travou_pulo = false
		if not p._tedio.travado() and p.velocity.y < -50.0:
			subiu = true
	ok(travou_pulo, "o pulo nao sai durante a baforada")
	ok(subiu, "o toque no pulo vale depois da baforada")
	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
