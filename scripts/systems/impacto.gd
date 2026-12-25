class_name Impacto
extends RefCounted
## Sensacao do golpe (docs/01, "Contato e impacto"): pausa curta, tremor de camera e faiscas.
## Tudo estatico: quem bate ou apanha chama Impacto.golpe(...) e nao guarda estado.
## Nao muda regra nenhuma (dano, vida, tempos de recuo): so o que se ve e se sente.

const BRILHO: Texture2D = preload("res://assets/art/glow_placeholder.png")

const PAUSA_BICADA := 0.045      # s reais de quase-parada quando o bico acerta
const PAUSA_MORTE := 0.09        # a bicada que derruba segura um pouco mais
const PAUSA_DANO := 0.07         # a Lume levando dano
const LENTO := 0.05              # velocidade do jogo durante a pausa

const COR_BICADA := Color(1.0, 0.92, 0.7)
const COR_CHAMA := Color(1.0, 0.72, 0.35)     # brasas que sobem do bicho que se apaga
const COR_DANO := Color(1.0, 0.45, 0.35)

static var ligado := true         # os testes podem desligar para contar quadros exatos
static var _pausando := false
static var tremor := true         # opcao do jogador (Opcoes): camera parada

## Bico acertou: pausa, faisca no ponto do golpe e o bicho pisca claro.
static func bicada(alvo: Node2D, de: Vector2, derrubou: bool) -> void:
	if alvo == null or not alvo.is_inside_tree():
		return
	var ponto := alvo.global_position.lerp(de, 0.35)
	Sons.tocar(alvo, "queda" if derrubou else "bicada", -4.0)
	faiscas(alvo.get_parent(), ponto, COR_BICADA, 10 if derrubou else 6, 260.0)
	pausa(alvo.get_tree(), PAUSA_MORTE if derrubou else PAUSA_BICADA)
	tremer(alvo.get_viewport(), 7.0 if derrubou else 3.0, 0.18)

## A Lume levou dano: pausa, tremor mais forte e faiscas avermelhadas.
static func dano(lume: Node2D) -> void:
	if lume == null or not lume.is_inside_tree():
		return
	faiscas(lume.get_parent(), lume.global_position, COR_DANO, 8, 200.0)
	pausa(lume.get_tree(), PAUSA_DANO)
	tremer(lume.get_viewport(), 9.0, 0.25)

## Quase-parada do jogo por `segundos` reais (o tempo do motor volta sozinho).
static func pausa(tree: SceneTree, segundos: float) -> void:
	if not ligado or tree == null or _pausando or tree.paused:
		return
	_pausando = true
	Engine.time_scale = LENTO
	await tree.create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0
	_pausando = false

## Tremor da camera atual, decaindo ate zero.
static func tremer(vp: Viewport, forca: float, segundos: float) -> void:
	if not ligado or not tremor or vp == null:
		return
	var cam := vp.get_camera_2d()
	if cam == null:
		return
	var t := cam.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var passos := 6
	for i in passos:
		var f := forca * (1.0 - float(i) / passos)
		t.tween_property(cam, "offset", Vector2(randf_range(-f, f), randf_range(-f, f)), segundos / passos)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)

## Faiscas que saem em leque e somem (um disparo so; o no se apaga sozinho).
static func faiscas(pai: Node, ponto: Vector2, cor: Color, qtd: int, vel: float) -> CPUParticles2D:
	if pai == null:
		return null
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = qtd
	p.lifetime = 0.35
	p.texture = BRILHO
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.11
	p.spread = 180.0
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector2(0, 500)
	p.damping_min = 200.0
	p.damping_max = 400.0
	p.color = cor
	p.color_ramp = _sumindo(cor)
	p.z_index = 5
	p.global_position = ponto
	pai.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

## Brasas lentas que sobem (o bicho derrubado se apaga em luz, sem sangue nem pedaco).
static func brasas(pai: Node, ponto: Vector2, largura: float, qtd := 16) -> CPUParticles2D:
	if pai == null:
		return null
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.55
	p.amount = qtd
	p.lifetime = 1.1
	p.texture = BRILHO
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(maxf(8.0, largura / 2.0), 8.0)
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.14
	p.direction = Vector2.UP
	p.spread = 25.0
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 80.0
	p.gravity = Vector2(0, -60)
	p.color = COR_CHAMA
	p.color_ramp = _sumindo(COR_CHAMA)
	p.z_index = 5
	p.global_position = ponto
	pai.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p

static func _sumindo(cor: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(cor, 1.0))
	g.set_color(1, Color(cor, 0.0))
	return g
