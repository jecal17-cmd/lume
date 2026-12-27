extends "res://scripts/enemies/bicho.gd"
## Louva-a-deus (docs/12): parado, parece uma folha, e de folha nao leva bicada nem fere. Com a Lume
## perto ele abre os bracos (aviso de 0,45 s), da o bote para a frente e fica 1 s recolhendo: a hora de
## bicar. O Assobio o faz se balancar como folha ao vento: ele para o que fazia e fica mole por 2 s.

const VE := 260.0
const VE_Y := 110.0
const AVISO := 0.45
const BOTE := 0.28
const BOTE_VEL := 620.0
const RECOLHE := 1.0
const MOLE := 2.0

var _estado := "folha"      # folha | aviso | bote | recolhe | mole
var _t := 0.0
var _dir := -1.0

func _init() -> void:
	vida_corpo = false      # tem movimento proprio por cima das poses
	nome = "louva"
	pose_ref = "folha"
	largura_arte = 110.0        # a arte da folha (deitado) na tela; de pe fica com uns 100 px
	tamanho = Vector2(48, 72)
	cor = Color(0.42, 0.55, 0.28)
	hp = 2

func _iniciar() -> void:
	pose = "folha"

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	match _estado:
		"folha":
			pose = "folha"
			velocity.x = 0.0
			if p != null and _t > 0.5:
				var d := p.global_position - global_position
				if absf(d.x) < VE and absf(d.y) < VE_Y:
					_dir = signf(d.x) if d.x != 0.0 else _dir
					_mudar("aviso")
		"aviso":
			pose = "aviso"
			velocity.x = 0.0
			if _t >= AVISO:
				_mudar("bote")
		"bote":
			pose = "bote"
			velocity.x = BOTE_VEL * _dir if _tem_chao() else 0.0
			if _t >= BOTE:
				_mudar("recolhe")
		"recolhe":
			pose = "recolhe"
			velocity.x = move_toward(velocity.x, 0.0, 2600.0 * delta)
			if _t >= RECOLHE:
				_mudar("folha")
		"mole":
			pose = "recolhe"
			velocity.x = move_toward(velocity.x, 0.0, 2600.0 * delta)
			sprite.rotation = sin(_t * 7.0) * 0.12
			if _t >= MOLE:
				sprite.rotation = 0.0
				_mudar("folha")
	move_and_slide()
	sprite.flip_h = _dir > 0.0      # a arte olha para a esquerda

## O bote para na ponta do galho: ele nao cai.
func _tem_chao() -> bool:
	var de := global_position + Vector2(_dir * 40.0, 0)
	var q := PhysicsRayQueryParameters2D.create(de, de + Vector2(0, tamanho.y / 2.0 + 30.0), 1)
	q.exclude = [get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func estado() -> String:
	return _estado

func pode_levar_bicada() -> bool:
	return _estado != "folha"

func pode_ferir() -> bool:
	return _estado in ["bote", "aviso"]

func _ao_assobio(s: float) -> void:
	if _estado != "mole":
		_mudar("mole")
	_t = minf(_t, MOLE - s)

func _desenho_provisorio(c: Color) -> void:
	if _estado == "folha":
		draw_colored_polygon(PackedVector2Array([Vector2(0, 36), Vector2(-22, 4), Vector2(0, -36), Vector2(22, 4)]), c)
		draw_line(Vector2(0, 36), Vector2(0, -36), c.darkened(0.3), 2.0)
		return
	draw_line(Vector2(0, 36), Vector2(8 * _dir, -24), c, 12.0)
	draw_circle(Vector2(12 * _dir, -32), 9.0, c.lightened(0.15))
	var alcance := 46.0 if _estado == "bote" else 24.0
	draw_line(Vector2(8 * _dir, -14), Vector2(alcance * _dir, -26 if _estado == "aviso" else -6), c.lightened(0.2), 6.0)
