extends "res://scripts/enemies/bicho.gd"
## Traca de cinza (docs/14): dorme pendurada e acorda com a luz da lamparina. Vem devagar, em zigue-zague,
## e pousa na luz: fere e se desfaz em cinza. O Assobio a faz fechar as asas e cair. Com a Brasa acesa ela
## nao chega: vira faisca. 1 de vida.

const VE := 420.0
const VEL := 120.0
const TONTA := 2.0

var _estado := "dorme"      # dorme | voa | cai
var _t := 0.0

func _init() -> void:
	nome = "traca"
	pose_ref = "voa_1"
	ancora_base = false
	tamanho = Vector2(40, 32)
	cor = Color(0.62, 0.58, 0.55)
	hp = 1

func _iniciar() -> void:
	pose = "dorme"
	collision_mask = 0
	_t = randf()

func _mover(delta: float) -> void:
	_t += delta
	var p := _jogador()
	if p != null and p.get("brasa") != null and p.brasa.acesa() and global_position.distance_to(p.global_position) < 150.0:
		levar_dano(9, p.global_position)
		return
	match _estado:
		"dorme":
			pose = "dorme"
			velocity = Vector2.ZERO
			if p != null and global_position.distance_to(p.global_position) < VE:
				_mudar("voa")
		"voa":
			pose = "voa_%d" % _quadro(_t, 3, 10.0)
			if p != null:
				var d := (p.global_position + Vector2(0, -10) - global_position).normalized()
				velocity = velocity.lerp(d * VEL + d.orthogonal() * sin(_t * 4.0) * 110.0, 3.0 * delta)
		"cai":
			pose = "dorme"
			velocity = Vector2(0, minf(velocity.y + 500.0 * delta, 220.0))
			if _t >= TONTA:
				_mudar("voa")
	move_and_slide()
	sprite.flip_h = velocity.x > 0.0

func _mudar(novo: String) -> void:
	_estado = novo
	_t = 0.0
	collision_mask = 1 if novo == "cai" else 0

func estado() -> String:
	return _estado

func pode_ferir() -> bool:
	return _estado == "voa"

func _tocou(body: Node) -> void:
	super(body)
	if _estado == "voa" and body.is_in_group("player") and not _dying:
		Impacto.faiscas(get_parent(), global_position, Color(0.7, 0.66, 0.62), 12, 120.0)
		_dying = true
		queue_free()

func _ao_assobio(_s: float) -> void:
	_mudar("cai")

func _desenho_provisorio(c: Color) -> void:
	var a := 18.0 * (1.0 if _estado != "voa" else absf(sin(_t * 20.0)) + 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(-24, -a), Vector2(-16, 10)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(24, -a), Vector2(16, 10)]), c)
	draw_line(Vector2(0, -8), Vector2(0, 10), c.darkened(0.4), 6.0)
