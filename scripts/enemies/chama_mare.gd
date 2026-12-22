extends "res://scripts/enemies/bicho.gd"
## Chama-mare (docs/07): caranguejo de uma garra grande, anda de lado na lama.
## Com a Lume na frente (lado da garra, na mesma altura), ergue a garra como escudo e a bicada
## nao passa. Bica-se por tras ou de cima, depois de pular por cima dele: ele demora a se virar.
## 2 de vida. Assobio: entra na toca por 2 s, e a toca vira um degrau baixo.

const VEL := 55.0
const VE := 360.0            # distancia em que ele ve a Lume e ergue a garra
const VIRAR := 0.9           # s para dar a volta depois que a Lume passa para tras
const TOCA := 2.0
const DEGRAU := 26.0         # altura do degrau da toca

## Sala onde ele vive (o level_builder preenche): cada sala tem a toca pintada com o solo dela, em
## assets/art/bichos/chama_mare_<pose>_<sala>_placeholder.png (pose = toca, entrar_1, entrar_2, sair).
## Sem a arte da sala, usa a toca padrao. O caranguejo e o mesmo em todas as salas.
const POSES_TOCA := ["toca", "entrar_1", "entrar_2", "sair"]

var sala := ""
const CENTRO_BURACO := 0.55   # linha onde o caranguejo some no buraco (0 = topo da arte, 1 = base)
var _borda: Sprite2D          # a borda da frente do buraco, por cima do caranguejo
var _cr: Sprite2D             # o caranguejo afundando/saindo do buraco pintado da sala
var _tem_arte := -1
@export var patrol_left := -140.0
@export var patrol_right := 140.0

var _x0 := 0.0
var _anda := 1.0             # para onde anda (de lado)
var _frente := -1.0          # para onde a garra aponta
var _virando := 0.0
var _toca := 0.0
var _escudo := false
var _t := 0.0                # relogio da animacao
var _fase := 0.0             # fase do passo (6 quadros)
var _esc_t := 0.0            # ha quanto tempo a garra esta erguida
var _desce := 0.0            # garra baixando (quadro "descer")
var _lado_vira := 1.0        # para onde ele esta virando

func _init() -> void:
	nome = "chama_mare"
	pose_ref = "andando_1"
	largura_arte = 84.0
	tamanho = Vector2(52, 30)
	cor = Color(0.55, 0.5, 0.42)
	hp = 2

func _iniciar() -> void:
	_x0 = global_position.x

func _textura(p: String) -> Texture2D:
	if sala != "" and p in POSES_TOCA:
		var k := "%s@%s" % [p, sala]
		if not _texturas.has(k):
			_texturas[k] = _carregar("res://assets/art/bichos/%s_%s_%s_placeholder.png" % [nome, p, sala])
		if _texturas[k] != null:
			return _texturas[k]
	return super._textura(p)

func _arte_da_sala() -> bool:
	if _tem_arte < 0:
		_tem_arte = 1 if sala != "" and _carregar("res://assets/art/bichos/%s_toca_%s_placeholder.png" % [nome, sala]) != null else 0
	return _tem_arte == 1

## Caranguejo clipado na altura do centro do buraco: afunda (0,3 s), some, e sobe nos ultimos 0,45 s.
func _caranguejo_no_buraco(dentro: float) -> void:
	var tex := super._textura("parado_1")
	var buraco := _textura("toca")
	if tex == null or buraco == null:
		return
	if _cr == null:
		_cr = Sprite2D.new()
		_cr.centered = false
		_cr.region_enabled = true
		add_child(_cr)
		_borda = Sprite2D.new()
		_borda.centered = false
		_borda.region_enabled = true
		add_child(_borda)
	var s := 1.0
	if dentro < 0.3:
		s = dentro / 0.3
	elif _toca < 0.45:
		s = clampf(_toca / 0.45, 0.0, 1.0)
	var esc := _escala()
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var base := tamanho.y / 2.0 + Pes.AFUNDA
	var yc := base - float(buraco.get_height()) * esc * (1.0 - CENTRO_BURACO)
	_cr.texture = tex
	_cr.scale = Vector2(esc, esc)
	_cr.flip_h = _frente < 0.0
	_cr.region_rect = Rect2(0.0, 0.0, w, maxf(h * (1.0 - s), 1.0))
	_cr.position = Vector2(-w * esc / 2.0, yc + s * h * esc - h * esc)
	_cr.visible = s < 1.0
	var hb := float(buraco.get_height())
	_borda.texture = buraco
	_borda.scale = Vector2(esc, esc)
	_borda.region_rect = Rect2(0.0, hb * CENTRO_BURACO, float(buraco.get_width()), hb * (1.0 - CENTRO_BURACO))
	_borda.position = Vector2(-float(buraco.get_width()) * esc / 2.0, yc)
	_borda.visible = _cr.visible

func _mover(delta: float) -> void:
	_t += delta
	velocity.y += GRAVIDADE * delta
	if _toca <= 0.0 and _cr != null:
		_cr.visible = false
		_borda.visible = false
	if _toca > 0.0:
		_toca -= delta
		velocity.x = 0.0
		var dentro := TOCA - _toca       # entra afundando na lama e sai espiando
		if _arte_da_sala():
			pose = "toca"                # buraco da sala; o caranguejo (mesmo desenho) afunda e sai dele
			_caranguejo_no_buraco(dentro)
		elif dentro < 0.12:
			pose = "entrar_1"
		elif dentro < 0.28:
			pose = "entrar_2"
		elif _toca < 0.3:
			pose = "sair"
		else:
			pose = "toca"
		if _toca <= 0.0:
			_sair_da_toca()
		move_and_slide()
		return
	var p := _jogador()
	_escudo = false
	if p != null and absf(p.global_position.y - global_position.y) < 120.0 \
			and absf(p.global_position.x - global_position.x) < VE:
		var lado := signf(p.global_position.x - global_position.x)
		if lado == _frente:
			_escudo = _lume_na_frente()
			_virando = 0.0
		else:
			# a Lume passou para tras: ele vira, mas devagar
			_lado_vira = lado
			_virando += delta
			if _virando >= VIRAR:
				_frente = lado
				_virando = 0.0
	else:
		_virando = 0.0
	_escolher_pose(delta)
	if _recuo <= 0.0:
		velocity.x = 0.0 if _escudo else _anda * VEL
	var x := global_position.x - _x0
	if x < patrol_left:
		_anda = 1.0
	elif x > patrol_right:
		_anda = -1.0
	move_and_slide()
	sprite.flip_h = _frente < 0.0
	if _virando > VIRAR * 0.66:
		sprite.flip_h = _lado_vira < 0.0      # a ultima parte da volta ja olha para o lado novo

## Quadro da vez: anda de lado em 6 quadros; ergue a garra em 2 passos e a segura tremendo de leve;
## baixa a garra; vira em 3 quadros; leva o golpe (dano).
func _escolher_pose(delta: float) -> void:
	if _escudo:
		_esc_t += delta
		_desce = 0.0
		if _esc_t < 0.08:
			pose = "subir_1"
		elif _esc_t < 0.17:
			pose = "subir_2"
		else:
			pose = "escudo_1" if int(_esc_t * 6.0) % 2 == 0 else "escudo_2"
		return
	if _esc_t > 0.0:
		_esc_t = 0.0
		_desce = 0.16
	if _desce > 0.0:
		_desce -= delta
		pose = "descer"
	elif _virando > 0.0:
		var f := _virando / VIRAR
		pose = "virar_1" if f < 0.33 else ("virar_2" if f < 0.66 else "virar_3")
	elif _hit_t > 0.0:
		pose = "dano"
	elif absf(velocity.x) < 1.0:
		pose = "parado_%d" % (1 + int(_t * 1.6) % 2)
	else:
		_fase += delta * 9.0
		pose = "andando_%d" % (1 + int(_fase) % 6)

## A Lume esta do lado da garra e na altura dela (de cima a garra nao cobre).
func _lume_na_frente() -> bool:
	var p := _jogador()
	if p == null:
		return false
	return signf(p.global_position.x - global_position.x) == _frente \
		and p.global_position.y > global_position.y - tamanho.y * 1.2

func pode_levar_bicada() -> bool:
	return _toca <= 0.0 and not _lume_na_frente()

func pode_ferir() -> bool:
	return _toca <= 0.0

func escudo() -> bool:
	return _escudo

func na_toca() -> bool:
	return _toca > 0.0

func _ao_levar_dano(de: Vector2) -> void:
	velocity.x = signf(global_position.x - de.x) * 200.0

func _ao_assobio(_s: float) -> void:
	_toca = TOCA
	hitbox.set_deferred("monitoring", false)
	# a toca e um montinho de lama: um degrau baixo em que a Lume pisa
	collision_layer = 1 | 4
	var forma: CollisionShape2D = get_child(0)
	forma.set_deferred("scale", Vector2(1.6, DEGRAU / tamanho.y))
	forma.set_deferred("position", Vector2(0, tamanho.y / 2.0 - DEGRAU / 2.0))

func _sair_da_toca() -> void:
	collision_layer = 4
	var forma: CollisionShape2D = get_child(0)
	forma.set_deferred("scale", Vector2.ONE)
	forma.set_deferred("position", Vector2.ZERO)
	if _recuo <= 0.0:
		hitbox.set_deferred("monitoring", true)

func _desenho_provisorio(c: Color) -> void:
	if _toca > 0.0:
		var h := tamanho.y / 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(-42, h), Vector2(-26, h - DEGRAU), Vector2(26, h - DEGRAU), Vector2(42, h)]), Color(0.3, 0.26, 0.2))
		draw_circle(Vector2(0, h - DEGRAU + 4), 7.0, Color(0.08, 0.06, 0.05))
		return
	draw_rect(Rect2(Vector2(-22, -8), Vector2(44, 22)), c)
	draw_circle(Vector2(-8, -12), 3.0, Color(0.95, 0.9, 0.7))
	draw_circle(Vector2(8, -12), 3.0, Color(0.95, 0.9, 0.7))
	# a garra grande, a frente; erguida, cobre a frente do corpo
	var g := Vector2(30 * _frente, -20 if _escudo else 4)
	draw_circle(g, 13.0, Color(0.9, 0.45, 0.3))
