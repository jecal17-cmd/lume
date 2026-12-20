extends "res://scripts/enemies/bicho.gd"
## Ostra-sino (docs/13): presa no fundo, abre e fecha devagar. Aberta, quem encosta leva a mordida.
## O Assobio a faz soltar uma bolha de ar grande: tocar na bolha enche o folego. Nao leva dano.

const CICLO := 4.0
const ABERTA := 2.2
const BOLHA_CD := 5.0

var _t := 0.0
var _cd := 0.0

func _init() -> void:
	nome = "ostra"
	pose_ref = "fechada"
	tamanho = Vector2(62, 40)
	cor = Color(0.5, 0.48, 0.45)
	hp = 999

func _iniciar() -> void:
	_t = fmod(global_position.x * 0.017, CICLO)

func aberta() -> bool:
	return fmod(_t, CICLO) < ABERTA

func _mover(delta: float) -> void:
	_t += delta
	_cd = maxf(0.0, _cd - delta)
	pose = "aberta" if aberta() else "fechada"
	velocity = Vector2(0, velocity.y + GRAVIDADE * delta)
	move_and_slide()

func pode_levar_bicada() -> bool:
	return false

func pode_ferir() -> bool:
	return aberta()

func _ao_assobio(_s: float) -> void:
	if _cd > 0.0:
		return
	_cd = BOLHA_CD
	_t = 0.0
	var b := Area2D.new()
	b.set_script(preload("res://scripts/objects/bolha_ar.gd"))
	b.position = position + Vector2(0, -40)
	get_parent().add_child(b)

func _desenho_provisorio(c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-31, 20), Vector2(-24, 2), Vector2(24, 2), Vector2(31, 20)]), c.darkened(0.2))
	var y := -18.0 if aberta() else 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(-31, y), Vector2(-14, y - 14), Vector2(14, y - 14), Vector2(31, y)]), c)
	if aberta():
		draw_circle(Vector2(0, -2), 6.0, Color(0.85, 0.95, 1.0))
