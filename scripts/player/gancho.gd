extends Node2D
## Raiz-gancho (docs/07): a Lume lanca uma raiz ate um no de raiz brilhante (grupo "nos_raiz"),
## e puxada ate ele. So fica pendurada enquanto o botao do gancho estiver seguro (pedido do Jean,
## 19/12): soltou, ela termina a viagem ate o no e cai. Pendurada, o pulo solta com impulso (da para
## planar em seguida) e baixo ou soltar o botao solta sem impulso; no ar, o gancho de novo leva ao
## proximo no.
## Valores para afinar jogando, como na Fenda.

const ALCANCE := 520.0            # distancia maxima ate o no
const LANCAR_T := 0.10            # s da raiz voando ate o no
const VEL_PUXAO := 1100.0         # px/s do puxao
const PENDURADA := Vector2(0, 58) # a Lume agarra a raiz logo abaixo do no
const BALANCO_FORCA := 30.0       # rad/s2 por rad: o pendulo volta ao meio (periodo ~1,1 s)
const BALANCO_PERDA := 0.9        # o embalo se perde devagar
const BALANCO_PUXA := 11.0        # esquerda e direita dao embalo
const BALANCO_MAX := 0.95
const BALANCO_SOLTA := 0.7        # quanto do embalo vai para o pulo (um pouco mais longe, nao o dobro)
const IMPULSO := Vector2(380.0, -660.0)   # soltar com o pulo (~120 px de altura, mais o embalo do puxao)
const EMBALO := 0.35              # parte da velocidade do puxao que sobra ao soltar no meio dele
const PUXAO_MAX := 1.2            # s: travou numa parede no caminho, solta

var fase := ""                    # "" | lancando | puxando | pendurada
var alvo: Area2D = null
var _t := 0.0
var _mirado: Area2D = null
var _linha := Line2D.new()
var angulo := 0.0                 # balanco: > 0 para a direita
var giro := 0.0
var _ultimo_puxao := Vector2.ZERO
var _largado: Area2D = null       # no que acabou de soltar: o gancho seguinte vai ao proximo
var _largado_t := 0.0
const GRACA := 0.18                # s: o pulo logo depois de soltar pendurada ainda vale (polegar que desliza do gancho ao pulo)
var _graca := 0.0
var _giro_solto := 0.0

@onready var lume: CharacterBody2D = get_parent()

func _ready() -> void:
	top_level = true                # a raiz desenha em coordenadas do mundo
	z_index = -1
	_linha.width = 8.0
	_linha.default_color = Color(0.36, 0.27, 0.18)
	var afina := Curve.new()      # raiz: grossa no no, fina na ponta
	afina.add_point(Vector2(0.0, 0.55))
	afina.add_point(Vector2(1.0, 1.0))
	_linha.width_curve = afina
	_linha.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_linha.joint_mode = Line2D.LINE_JOINT_ROUND
	_linha.visible = false
	add_child(_linha)

func ativo() -> bool:
	return fase != ""

## O no que o gancho pegaria agora: perto, com caminho livre, de preferencia a frente e acima.
func melhor_no() -> Area2D:
	var melhor: Area2D = null
	var nota := INF
	var origem := lume.global_position
	for n in get_tree().get_nodes_in_group("nos_raiz"):
		if n == alvo or (n == _largado and _largado_t > 0.0) or not n.usavel():
			continue
		var d: Vector2 = n.global_position - origem
		if d.length() > ALCANCE:
			continue
		if not _caminho_livre(origem, n.global_position):
			continue
		var pontos := d.length()
		if signf(d.x) != float(lume.facing) and absf(d.x) > 40.0:
			pontos += 260.0           # atras da Lume: so se nao houver nada a frente
		if d.y > 0.0:
			pontos += 120.0           # abaixo: pior que acima
		if pontos < nota:
			nota = pontos
			melhor = n
	return melhor

func _caminho_livre(de: Vector2, ate: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(de, ate, 1)
	q.exclude = [lume.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

## Mira (anel no no) enquanto o poder existe e nada esta acontecendo.
func atualizar_mira() -> void:
	_largado_t = maxf(0.0, _largado_t - get_physics_process_delta_time())
	var m: Area2D = melhor_no() if lume.can_gancho and fase != "lancando" and fase != "puxando" else null
	if m != _mirado:
		if _mirado != null and is_instance_valid(_mirado):
			_mirado.mirar(false)
		_mirado = m
		if m != null:
			m.mirar(true)

func lancar() -> bool:
	var n := melhor_no()
	if n == null:
		return false
	alvo = n
	fase = "lancando"
	_t = 0.0
	_linha.visible = true
	lume.velocity *= 0.3
	alvo.puxado()
	Sons.tocar(lume, "gancho", -6.0)
	return true

func soltar(com_impulso: bool) -> void:
	if com_impulso:
		var dir := Input.get_axis("move_left", "move_right")
		if dir == 0.0:
			dir = float(lume.facing)
		lume.velocity = Vector2(dir * IMPULSO.x, IMPULSO.y) + _ultimo_puxao * EMBALO * (1.0 if fase == "puxando" else 0.0)
		lume.facing = int(signf(dir))
		var embalo := giro * PENDURADA.y * BALANCO_SOLTA if fase == "pendurada" else 0.0
		if signf(embalo) == signf(dir):      # soltar no ponto certo do balanco leva mais longe
			lume.velocity.x += embalo
	else:
		lume.velocity = Vector2(giro * PENDURADA.y, 0.0) if fase == "pendurada" else Vector2.ZERO
		if fase == "pendurada":
			_graca = GRACA
			_giro_solto = giro
	if fase == "pendurada" or fase == "puxando":
		_largado = alvo
		_largado_t = 0.6
	fase = ""
	alvo = null
	_linha.visible = false

## Soltou o botao pendurada e o pulo veio logo depois: o impulso vale como se fosse junto.
func _physics_process(delta: float) -> void:
	if _graca <= 0.0:
		return
	_graca -= delta
	if fase == "" and Input.is_action_just_pressed("jump"):
		_graca = 0.0
		var dir := Input.get_axis("move_left", "move_right")
		if dir == 0.0:
			dir = float(lume.facing)
		lume.velocity = Vector2(dir * IMPULSO.x, IMPULSO.y)
		var embalo := _giro_solto * PENDURADA.y * BALANCO_SOLTA
		if signf(embalo) == signf(dir):
			lume.velocity.x += embalo
		lume.facing = int(signf(dir))

## Chamado pelo _physics_process da Lume enquanto o gancho esta ativo (no lugar do andar).
func mover(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo) or not alvo.usavel():
		soltar(false)
		return
	_t += delta
	var ponta: Vector2 = alvo.global_position
	var corpo := lume.global_position
	match fase:
		"lancando":
			lume.velocity = lume.velocity.move_toward(Vector2.ZERO, 3000.0 * delta)
			_raiz(corpo + _garra(), corpo.lerp(ponta, clampf(_t / LANCAR_T, 0.0, 1.0)), 16.0)
			if _t >= LANCAR_T:
				fase = "puxando"
				_t = 0.0
		"puxando":
			var destino := ponta + PENDURADA
			var falta := destino - corpo
			if falta.length() <= VEL_PUXAO * delta + 4.0:
				lume.global_position = destino
				lume.velocity = Vector2.ZERO
				if not Input.is_action_pressed("gancho"):
					soltar(false)     # chegou com o botao solto: termina a viagem e cai
					return
				fase = "pendurada"
				angulo = 0.0
				giro = clampf(_ultimo_puxao.x / 360.0, -2.4, 2.4)   # chega com o embalo do puxao
			else:
				_ultimo_puxao = falta.normalized() * VEL_PUXAO
				lume.velocity = _ultimo_puxao
				if _t > PUXAO_MAX:
					soltar(false)
					return
			_raiz(corpo + _garra(), ponta, 10.0 * maxf(0.0, 1.0 - _t * 4.0))
		"pendurada":
			var dir := Input.get_axis("move_left", "move_right")
			giro += (-BALANCO_FORCA * sin(angulo) + BALANCO_PUXA * dir * (1.0 if giro * dir >= 0.0 or absf(giro) < 0.4 else 0.25)) * delta
			giro *= 1.0 - BALANCO_PERDA * delta
			angulo += giro * delta
			if absf(angulo) > BALANCO_MAX:
				angulo = clampf(angulo, -BALANCO_MAX, BALANCO_MAX)
				giro = 0.0
			var lugar := ponta + PENDURADA.rotated(-angulo)
			if lume.test_move(Transform2D(0.0, corpo), lugar - corpo):
				giro *= -0.4          # bateu numa parede: volta
				angulo = move_toward(angulo, 0.0, 2.0 * delta)
			else:
				lume.global_position = lugar
			lume.velocity = Vector2.ZERO
			_raiz(lume.global_position + Vector2(0, 34).rotated(-angulo), ponta, 0.0)
			if dir != 0.0:
				lume.facing = int(signf(dir))
			if Input.is_action_just_pressed("move_down") or not Input.is_action_pressed("gancho"):
				soltar(false)
				return
			# pendurada da para assobiar: o canto revela o proximo no escondido
			if Input.is_action_just_pressed("whistle") and lume._whistle_cd <= 0.0:
				lume._assobiar()
	if fase != "lancando" and Input.is_action_just_pressed("jump"):
		soltar(true)
		return

## Onde as garras seguram a raiz (no eixo do corpo, um pouco abaixo do centro).
func _garra() -> Vector2:
	return Vector2(0.0, 8.0)

## A raiz da Lume (primeiro ponto) ate o no, com uma ondulacao que some quando ela estica.
func _raiz(de: Vector2, ate: Vector2, onda: float) -> void:
	var pts := PackedVector2Array()
	var lado := (ate - de).normalized().orthogonal()
	for i in 13:
		var k := i / 12.0
		pts.append(de.lerp(ate, k) + lado * sin(k * PI * 3.0 + _t * 30.0) * onda * sin(k * PI))
	_linha.points = pts
