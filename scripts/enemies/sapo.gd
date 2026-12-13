extends "res://scripts/enemies/bicho.gd"
## Sapo-cururu: fica na beira. Incha a garganta (aviso de 0,4 s) e salta em arco
## na direcao da Lume. 3 de vida. Assobio: se assusta e pula para tras, e fica 2 s quieto.

const AVISO := 0.4
const ENTRE := 1.3
const ALCANCE := 420.0
const SALTO := Vector2(250.0, -620.0)

var _estado := "parado"          # parado | incha | salto | assustado
var _t := 0.0
var _dir := -1.0

func _init() -> void:
	nome = "sapo"
	tamanho = Vector2(48, 34)
	cor = Color(0.45, 0.38, 0.22)
	hp = 3

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	var p := _jogador()
	match _estado:
		"parado":
			pose = "parado"
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if p != null and absf(p.global_position.x - global_position.x) < ALCANCE \
					and absf(p.global_position.y - global_position.y) < 220.0:
				_dir = signf(p.global_position.x - global_position.x)
				if _t >= ENTRE and is_on_floor():
					_mudar("incha")
		"incha":
			pose = "incha"
			velocity.x = 0.0
			if _t >= AVISO:
				velocity = Vector2(SALTO.x * _dir, SALTO.y)
				_mudar("salto")
		"salto":
			pose = "salto"
			if _t > 0.1 and is_on_floor():
				_mudar("parado")
		"assustado":
			pose = "assustado"
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t >= 2.0:
				_mudar("parado")
	move_and_slide()
	sprite.flip_h = _dir < 0.0      # a arte olha para a direita

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0

func _ao_levar_dano(de: Vector2) -> void:
	velocity = Vector2(signf(global_position.x - de.x) * 200.0, -120.0)
	_mudar("parado")

func _ao_assobio(_s: float) -> void:
	var p := _jogador()
	var longe := -signf(p.global_position.x - global_position.x) if p != null else -_dir
	velocity = Vector2(longe * 180.0, -360.0)
	_mudar("assustado")

func _tinta() -> Color:
	return Color(0.7, 0.9, 1.0) if _estado == "assustado" else Color.WHITE

func estado() -> String:
	return _estado

func _desenho_provisorio(c: Color) -> void:
	draw_circle(Vector2(0, 2), 18.0, c)
	if _estado == "incha":
		draw_circle(Vector2(12 * _dir, 8), 10.0, Color(0.9, 0.8, 0.5))
	draw_circle(Vector2(10 * _dir, -12), 5.0, Color(0.9, 0.7, 0.2))
