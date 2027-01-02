extends Node
## Visual do gancho: escala e rotacao ao sair do gancho (soltar, pular, dano) e continuidade do eixo do corpo.
## Uso: godot --headless res://test/test_visual_gancho.tscn
const DELTA_MAX := 0.05       # rad por quadro: variacao do eixo desenhado que o pendulo NAO explica (~3 graus)

var fails := 0
var trocas_lado := 0    # vezes que o flip_h mudou com ela pendurada (deve ser 0)
var giro_max := 0.0    # maior variacao bruta do eixo por passo durante o giro (o corpo vira, mas sem saltos)
var game
var p

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _pendurar() -> void:
	p.global_position = Vector2(760, 860)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await _esperar(0.5)
	await get_tree().physics_frame
	Input.action_press("gancho")
	await _esperar(0.6)

## Passos de ~0,02 s: variacao do eixo desenhado menos a variacao que o proprio pendulo (e o balanco leve) pede.
## O que sobra e o salto causado pelas poses; deve ficar perto de zero. Aperta a direcao do balanco se `empurrar`.
func _medir(segundos: float, empurrar: bool) -> float:
	var maximo := 0.0
	var ant: float = p.eixo_visual
	var ant_esp: float = -(p.gancho.angulo + p._sway)
	var ant_flip: bool = p.sprite.flip_h
	var n := int(segundos * 60.0)
	for i in n:
		await get_tree().physics_frame    # o desenho da Lume e atualizado na fisica: uma amostra por tique (sem pular nem repetir)
		if empurrar:
			var d: float = signf(p.gancho.giro) if absf(p.gancho.giro) > 0.15 else 0.0
			Input.action_release("move_left")
			Input.action_release("move_right")
			if d > 0.0:
				Input.action_press("move_right")
			elif d < 0.0:
				Input.action_press("move_left")
		var esp: float = -(p.gancho.angulo + p._sway)
		if p.gancho.fase == "pendurada" and p.sprite.flip_h != ant_flip:
			trocas_lado += 1
		ant_flip = p.sprite.flip_h
		if p.gancho.fase != "pendurada" or p._giro_t < 0.03:
			ant = p.eixo_visual
			ant_esp = esp
			continue
		if p._giro_t < p.GIRO_T and p.gancho.fase == "pendurada":
			giro_max = maxf(giro_max, absf(p.eixo_visual - ant))
		if p._giro_t >= p.GIRO_T:
			maximo = maxf(maximo, absf((p.eixo_visual - ant) - (esp - ant_esp)))
		ant = p.eixo_visual
		ant_esp = esp
	Input.action_release("move_left")
	Input.action_release("move_right")
	return maximo

func _escala_ok() -> bool:
	return absf(p.sprite.scale.x - p.BASE_SCALE.x) < 0.05 and absf(p.sprite.scale.y - p.BASE_SCALE.y) < 0.05 and absf(p.sprite.rotation) < 0.1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Impacto.ligado = false
	GameState.save_path = "user://lume_save_teste_visual_gancho.json"
	GameState.areas_path = "res://test/areas/areas_teste.json"
	GameState.new_game()
	GameState.data["area"] = "gancho"
	GameState.data["gancho"] = true
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _esperar(0.5)
	p = game.player
	p.can_gancho = true
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null and get_tree().paused:
		hud._fechar_lembranca()
		get_tree().paused = false

	# 1) soltar o botao
	await _pendurar()
	ok(p.gancho.fase == "pendurada", "pendurada (%s)" % p.gancho.fase)
	ok(not _escala_ok(), "pendurada usa a escala dos quadros do gancho (%.2f)" % p.sprite.scale.x)
	Input.action_release("gancho")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(p.gancho.fase == "" and _escala_ok(), "soltar: escala e rotacao voltam no mesmo quadro (%.2f)" % p.sprite.scale.x)
	# 2) pular
	await _pendurar()
	await get_tree().physics_frame
	Input.action_press("jump")
	await _esperar(0.08)
	Input.action_release("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(p.gancho.fase == "" and _escala_ok(), "pular: escala e rotacao voltam no mesmo quadro (%.2f)" % p.sprite.scale.x)
	Input.action_release("gancho")
	await _esperar(1.0)
	# 3) dano pendurada
	await _pendurar()
	p._invuln = 0.0
	p.levar_dano(1, p.global_position + Vector2(40, 0))
	await get_tree().physics_frame      # o desenho e atualizado na fisica; process_frame podia passar sem nenhum tique
	await get_tree().physics_frame
	ok(_escala_ok(), "dano: o quadro de dano nao leva a escala do gancho (%.2f)" % p.sprite.scale.x)
	Input.action_release("gancho")
	await _esperar(1.2)

	# 4) continuidade do eixo do corpo: giro, balanco parado, balanco empurrado
	await _pendurar()
	await _esperar(0.1)
	Input.action_release("gancho")
	await _esperar(1.0)
	p.global_position = Vector2(760, 860)
	p.velocity = Vector2.ZERO
	await _esperar(0.5)
	await get_tree().physics_frame
	Input.action_press("gancho")
	var d_giro: float = await _medir(1.0, false)
	print("salto do eixo por quadro alem do pendulo: inicio do balanco = %.3f rad" % d_giro)
	ok(d_giro < DELTA_MAX, "eixo continuo ao entrar no balanco (%.3f < %.2f)" % [d_giro, DELTA_MAX])
	print("giro: maior variacao do eixo por passo = %.3f rad (de 63 graus a vertical em 0,3 s)" % giro_max)
	ok(giro_max < 0.15, "o corpo vira em rampa, sem saltos (%.3f rad por passo)" % giro_max)
	var d_rep: float = await _medir(3.0, false)
	print("repouso (sem comando) = %.3f rad" % d_rep)
	ok(d_rep < DELTA_MAX, "eixo continuo sem comando (%.3f)" % d_rep)
	var d_emp: float = await _medir(5.0, true)
	print("empurrando = %.3f rad, amplitude %.2f" % [d_emp, absf(p.gancho.angulo)])
	ok(d_emp < DELTA_MAX, "eixo continuo empurrando o balanco (%.3f)" % d_emp)
	ok(trocas_lado == 0, "o lado (flip_h) nao muda com ela pendurada, nem nas pontas do balanco (%d trocas)" % trocas_lado)
	# apertar para os dois lados em seguida nao vira o desenho
	var flip0: bool = p.sprite.flip_h
	Input.action_press("move_left")
	await _esperar(0.3)
	var f_esq: bool = p.sprite.flip_h
	Input.action_release("move_left")
	Input.action_press("move_right")
	await _esperar(0.3)
	var f_dir: bool = p.sprite.flip_h
	Input.action_release("move_right")
	ok(f_esq == flip0 and f_dir == flip0, "esquerda e direita pendurada: o desenho continua do mesmo lado")
	Input.action_release("gancho")
	await _esperar(0.3)
	print("visual gancho falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)
