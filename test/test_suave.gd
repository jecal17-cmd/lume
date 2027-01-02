extends Node2D
## Movimento liso em 90/120 Hz (scripts/systems/suave.gd): so os corpos sao interpolados, o desenho nao; teleporte corta;
## a camera alcanca a Lume com a mesma puxada de antes. Rodar: godot --headless res://test/test_suave.tscn

var falhas := 0
const ON := Node.PHYSICS_INTERPOLATION_MODE_ON
const OFF := Node.PHYSICS_INTERPOLATION_MODE_OFF

func ok(c: bool, nome: String) -> void:
	print("PASS: " if c else "FAIL: ", nome)
	if not c:
		falhas += 1

func _passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	Impacto.ligado = false
	GameState.save_path = "user://teste_suave.json"
	GameState.data["area"] = "raizes"
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	add_child(nivel)
	var lume = preload("res://scenes/player/player.tscn").instantiate()
	add_child(lume)
	lume.colocar_em(Vector2(900, 980))
	nivel.definir_alvo(lume)
	await _passos(40)
	ok(get_tree().physics_interpolation, "interpolacao ligada no projeto")
	ok(get_tree().root.physics_interpolation_mode == OFF and not nivel.is_physics_interpolated(), "o resto da arvore fica de fora")
	ok(lume.is_physics_interpolated() and nivel.camera.is_physics_interpolated(), "Lume e camera deslizam entre os passos")
	ok(not lume.sprite.is_physics_interpolated() and not lume.glow.is_physics_interpolated() and not lume.gancho.is_physics_interpolated(),
		"arte, brilho e raiz do gancho mudam no proprio passo")
	var bichos := 0
	var presos := 0
	for b in get_tree().get_nodes_in_group("inimigos"):
		if b is CharacterBody2D and b.get("suave") == true:
			bichos += 1
			if b.is_physics_interpolated() and not b.sprite.is_physics_interpolated():
				presos += 1
	ok(bichos > 0 and presos == bichos, "bichos: corpo desliza, arte nao (%d)" % bichos)

	# a camera: atraso de 9 passos andando, como com position_smoothing 6 a 60 quadros por segundo
	Input.action_press("move_right")
	await _passos(50)
	var v: float = lume.velocity.x / Engine.physics_ticks_per_second
	var atras: float = lume.global_position.x - nivel._cam_pos.x
	Input.action_release("move_right")
	ok(v > 1.0 and absf(atras / v - 9.0) < 1.2, "camera %.1f passos atras da Lume (antes: 9)" % (atras / v))

	# teleporte: nada risca a tela
	await _passos(10)
	lume.global_position += Vector2(1500, 0)
	Suave._cortar_teleportes()
	ok(Suave.atraso(lume) == Vector2.ZERO, "teleporte corta direto")
	lume.global_position += Vector2(5, 0)
	ok(Suave.atraso(lume).x <= 0.0 and Suave.atraso(lume).x >= -5.0, "passo comum continua deslizando")

	# espiar vai e volta sem deixar desvio
	lume.colocar_em(Vector2(900, 980))
	await _passos(30)
	nivel.espiar(lume.global_position + Vector2(400, 0))
	await _passos(50)
	ok(nivel._cam_desvio.x > 390.0, "espiar leva a camera ao ponto")
	await _passos(120)
	ok(nivel._cam_desvio.length() < 0.5, "e devolve")
	var antes: int = Suave._corpos.size()
	nivel.queue_free()
	await _passos(3)
	ok(Suave._corpos.size() < antes and Suave._corpos.has(lume), "bicho que sai da arvore sai da lista (%d -> %d)" % [antes, Suave._corpos.size()])
	print("TEST_SUAVE falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
