extends CharacterBody2D
class_name Player
## Lume: movimento (correr, pular variavel com coyote/buffer, esquivar, escalar, planar),
## luz da lamparina como vida, ataque com o bico e o Assobio.
## Valores iniciais do documento de design; ajustar no celular.

const SPEED := 220.0
const ACCEL := 2000.0
const CORRIDA_ESPERA := 0.6      # s andando sem parar ate comecar a ganhar velocidade
const CORRIDA_ACEL := 120.0      # px/s2 ate a velocidade de corrida (GameState.corrida)
const FRICTION := 2600.0
const GRAVITY := 1800.0
const JUMP_VEL := 720.0          # altura ~144 px
const JUMP_CUT := 0.45           # soltar o botao corta a subida
const COYOTE := 0.10
const BUFFER := 0.12
const DODGE_SPEED := 400.0
const DODGE_TIME := 0.22
const DODGE_CD := 0.5
const DODGE_FOLGA := 0.12       # s sem levar dano depois da esquiva (generosa de proposito)
const GLIDE_FALL := 70.0
const DEGRAU := 46.0               # px: degrau que se sobe e desce andando (pedido do Jean, 20/12)
const EMBALO_PERDA := 260.0      # px/s2: o embalo do gancho no ar se perde devagar
const CLIMB_SPEED := 150.0
const KILL_Y := 1400.0       # padrao; o nivel ajusta por sala (kill_y)
const WHISTLE_CD := 0.8
const ATTACK_TIME := 0.14
const ATTACK_CD := 0.35
const PROTEGIDA := 0.4           # quem leva a bicada primeiro nao fere a Lume por esse tempo
const ALCANCE_BICO := 74.0       # frente do bico (44 + metade da caixa de 52 + folga)

signal light_changed(value: int, maximum: int)
signal morreu
signal assobiou

const TEX_ASSOBIO: Texture2D = preload("res://assets/art/lume_assobio_placeholder.png")
const TEX_DANO: Texture2D = preload("res://assets/art/lume_dano_placeholder.png")

var max_light := 5
var light := 5
var facing := 1
var can_planar := false
var can_gancho := false          # Raiz-gancho (fase 2): ganho com a Raiz-mestra
var gancho: Node2D               # scripts/player/gancho.gd
var can_mergulho := false        # Mergulho (Manguezal das mares)
var can_brasa := false           # Brasa (Sertao de Brasa)
var nado: Node2D                 # scripts/player/nado.gd
var brasa: Node2D                # scripts/player/brasa.gd
var pista: Node                  # scripts/player/pista.gd: a lamparina pulsa perto de pistas

var _state := "move"             # move | dodge | climb
var _coyote := 0.0
var _buffer := 0.0
var _dodge_t := 0.0
var _dodge_cd := 0.0
var _attack_cd := 0.0
var _relogio := 0.0
var _whistle_cd := 0.0
var whistle_recarga := WHISTLE_CD   # a luta encurta no contracanto
var _invuln := 0.0
var _in_vine := false
var _degrau := 0.0               # o desenho alcanca o corpo depois de um degrau
var _vines: Array = []        # os cipos em que ela encosta
var _vine: Node2D = null          # o cipo em que esta (eixo e alto do cipo)
var _last_safe := Vector2.ZERO
var kill_y := INF   # a sala atual ajusta (level_builder); ate la, nada conta como queda
var _safe_t := 0.0
var na_agua := 0                 # dentro de agua funda: o chao de baixo nao vale como volta
var _vida_id := 0                # muda a cada morte/recarga: cancela luz que ia voltar
var _protegida := {}             # bicho -> ate quando (s) o contato dele nao fere
var _acertados := {}             # bichos ja bicados nesta bicada (nao bica duas vezes)
var _morta := false              # entre a morte e o renascimento: avisa a morte uma vez so

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow: Sprite2D = $Glow
@onready var _glow_pos0: Vector2 = $Glow.position
@onready var attack_box: Area2D = $AttackBox
@onready var attack_shape: CollisionShape2D = $AttackBox/CollisionShape2D

var pulse_scene: PackedScene = preload("res://scenes/objects/whistle_pulse.tscn")

# sprites animados da Lume (trocados por estado em _update_visual)
const TEX_IDLE: Texture2D = preload("res://assets/art/lume_idle.png")
# corrida: 12 quadros de um ciclo completo (as duas passadas), todos na mesma postura
const TEX_WALK: Array[Texture2D] = [
	preload("res://assets/art/lume_run_01_placeholder.png"),
	preload("res://assets/art/lume_run_02_placeholder.png"),
	preload("res://assets/art/lume_run_03_placeholder.png"),
	preload("res://assets/art/lume_run_04_placeholder.png"),
	preload("res://assets/art/lume_run_05_placeholder.png"),
	preload("res://assets/art/lume_run_06_placeholder.png"),
	preload("res://assets/art/lume_run_07_placeholder.png"),
	preload("res://assets/art/lume_run_08_placeholder.png"),
	preload("res://assets/art/lume_run_09_placeholder.png"),
	preload("res://assets/art/lume_run_10_placeholder.png"),
	preload("res://assets/art/lume_run_11_placeholder.png"),
	preload("res://assets/art/lume_run_12_placeholder.png"),
]
const TEX_ARRANQUE: Texture2D = preload("res://assets/art/lume_walk_1.png")   # meio termo entre parada e corrida
const ARRANQUE := 0.08
const QUADROS_POR_S := 18.0      # na velocidade cheia
const TEX_DODGE: Array[Texture2D] = [
	preload("res://assets/art/lume_dodge_1.png"),
	preload("res://assets/art/lume_dodge_2.png"),
	preload("res://assets/art/lume_dodge_3.png"),
]
const TEX_NADO: Array[Texture2D] = [
	preload("res://assets/art/lume_dodge_1.png"),
	preload("res://assets/art/lume_dodge_2.png"),
	preload("res://assets/art/lume_dodge_3.png"),
	preload("res://assets/art/lume_dodge_2.png")]
const TEX_JUMP: Texture2D = preload("res://assets/art/lume_jump.png")
const TEX_FALL: Texture2D = preload("res://assets/art/lume_fall.png")
const TEX_GLIDE: Texture2D = preload("res://assets/art/lume_glide.png")
const TEX_PECK: Texture2D = preload("res://assets/art/lume_peck.png")
const TEX_ESCALAR: Texture2D = preload("res://assets/art/lume_escalar_placeholder.png")
## subida no cipo (Gemini, 19/12): 4 quadros sem cipo desenhado, um pe de cada vez
const TEX_ESCALAR_Q: Array[Texture2D] = [
	preload("res://assets/art/lume_escalar_01_placeholder.png"),
	preload("res://assets/art/lume_escalar_02_placeholder.png"),
	preload("res://assets/art/lume_escalar_03_placeholder.png"),
	preload("res://assets/art/lume_escalar_04_placeholder.png")]
## escalada refeita (Gemini, 20/12): 6 quadros subindo e 6 descendo, fundo magenta recortado por
## tools/recortar_escalada.py; o eixo de agarrar (pontas dos pes) fica no centro de cada quadro
const TEX_SUBIR: Array[Texture2D] = [
	preload("res://assets/art/lume_subir_01_placeholder.png"),
	preload("res://assets/art/lume_subir_02_placeholder.png"),
	preload("res://assets/art/lume_subir_03_placeholder.png"),
	preload("res://assets/art/lume_subir_04_placeholder.png"),
	preload("res://assets/art/lume_subir_05_placeholder.png"),
	preload("res://assets/art/lume_subir_06_placeholder.png")]
const TEX_DESCER: Array[Texture2D] = [
	preload("res://assets/art/lume_descer_01_placeholder.png"),
	preload("res://assets/art/lume_descer_02_placeholder.png"),
	preload("res://assets/art/lume_descer_03_placeholder.png"),
	preload("res://assets/art/lume_descer_04_placeholder.png"),
	preload("res://assets/art/lume_descer_05_placeholder.png"),
	preload("res://assets/art/lume_descer_06_placeholder.png")]
## gancho (Gemini, 19/12): lancar, ser puxada e pendurada pelos pes (dois quadros de balanco)
const TEX_GANCHO_LANCAR: Texture2D = preload("res://assets/art/lume_gancho_lancar_placeholder.png")
const TEX_GANCHO_PUXADA: Texture2D = preload("res://assets/art/lume_gancho_puxada_placeholder.png")
const TEX_GANCHO_PENDURADA: Array[Texture2D] = [
	preload("res://assets/art/lume_gancho_pendurada_1_placeholder.png"),
	preload("res://assets/art/lume_gancho_pendurada_2_placeholder.png")]
## gancho (Gemini, 24/12): 3 quadros de lancar e 3 de puxada (assets/art/gancho/lume_lancar_puxada_*), e o balanco
## pendurada com 11 posicoes da esquerda para a direita (lume_balanco_*); a pose sai do angulo do pendulo.
## Para ter mais quadros e so acrescentar arquivos nas listas e ajustar GANCHO_LANCAR / GANCHO_BALANCO.
const TEX_GANCHO_LP: Array[Texture2D] = [
	preload("res://assets/art/gancho/lume_lp_01_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_02_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_03_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_04_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_05_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_06_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_07_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_08_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_09_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_10_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_11_placeholder.png"),
	preload("res://assets/art/gancho/lume_lp_12_placeholder.png")]
const GANCHO_LANCAR := 3         # os primeiros quadros de TEX_GANCHO_LP sao do lancar; o resto, da puxada
const TEX_GANCHO_BALANCO: Array[Texture2D] = [
	preload("res://assets/art/gancho/lume_balanco_01_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_02_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_03_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_04_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_05_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_06_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_07_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_08_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_09_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_10_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_11_placeholder.png"),
	preload("res://assets/art/gancho/lume_balanco_12_placeholder.png")]
const PHI_BALANCO: Array[float] = [-0.159, -0.164, -0.167, -0.173, -0.167, -0.156, -0.166, -0.167, -0.162, -0.167, -0.165, -0.167]  # eixo pega-cabeca de cada pose (rad, medido nos desenhos)
const PHI_GIRO: Array[float] = [-1.100, -0.120, -0.292, -0.231]
const SWING_A := 0.14             # balanco visual leve e permanente (so no desenho, a fisica nao muda), rad
const SWING_W := 2.9              # rad/s (periodo ~2,2 s)
const BALANCO_OMEGA := 5.5        # sqrt(BALANCO_FORCA) do gancho: escala da velocidade para a fase do pendulo
## giro (Gemini, 25/12): ao chegar no no, o corpo vira de cabeca para baixo em 4 quadros ate a primeira pose do balanco
const TEX_GANCHO_GIRO: Array[Texture2D] = [
	preload("res://assets/art/gancho/lume_giro_01_placeholder.png"),
	preload("res://assets/art/gancho/lume_giro_02_placeholder.png"),
	preload("res://assets/art/gancho/lume_giro_03_placeholder.png"),
	preload("res://assets/art/gancho/lume_giro_04_placeholder.png")]
const GIRO_T := 0.30
const ESCALA_GANCHO_LP := 0.50       # cabeca e corpo do mesmo tamanho dos quadros de pulo e caminhada (olho 5 px)
const ESCALA_BALANCO := 0.26
const BALANCO_PEGA_Y := 30.0         # px do quadro do balanco: as pontas dos pes (centro x do quadro)
# ondas do Assobio (recortadas da pose de assobio): aparecem em qualquer pose em movimento
const TEX_ONDAS: Texture2D = preload("res://assets/art/lume_ondas_placeholder.png")
const ESCALAR_PASSOS := 5.0      # puxadas por segundo subindo ou descendo o cipo
const BASE_SCALE := Vector2(1.3, 1.3)
const INCLINA_DECLIVE := 0.75   # fracao da inclinacao do chao que o corpo acompanha
# A Lume evoluida (pedido do Jean, 22/12): depois de vencer o Boitata ela se descobre na ave branca dos ecos, com o corpo
# e o tamanho da garca e tudo o que e dela (olho, crista, cajado e lamparina). Quadros em assets/art/garca, um para
# cada quadro da Lume; a colisao nao muda. Mais forca: a bicada vale 2 e alcanca mais (pescoco longo).
const OFFSET_GARCA := -100.0     # os quadros da garca tem 400x400 e o pe no mesmo lugar do pe da Lume
const FORCA_GARCA := 2
const ALCANCE_GARCA := 70.0
const CAIXA_GARCA := 1.4
var garca := false
var _garca_tex := {}
const ALTURA_SPRITE := -23.0    # pes 3 px dentro da superficie (Pes.AFUNDA); antes eram 9 px, parecia afundar
const SHADER_PARADA: Shader = preload("res://assets/art/lume_parada_placeholder.gdshader")

# sons placeholder (regra 4: trocar na semana 7)
const SOM_PULO: AudioStream = preload("res://assets/audio/pulo_placeholder.wav")
const SOM_ASSOBIO: AudioStream = preload("res://assets/audio/assobio_placeholder.wav")
const SOM_DANO: AudioStream = preload("res://assets/audio/dano_placeholder.wav")
var _sons := {}

var _walk_t := 0.0
var _corrida_t := 0.0
var _andando_t := 0.0
var _no_ar := false
var _mat_parada: ShaderMaterial
var _inclina := 0.0
var _assobio_anim_t := 0.0
var _dano_anim_t := 0.0
var _cmd_apertar: StringName = &""     # comando guardado pelo tedio, a apertar no proximo quadro
var _cmd_acao: StringName = &""
var _cmd_segurando := false
var _cmd_soltar := 0.0
var _tedio := Tedio.new()        # parada e sem apertar nada: olha a tela, fica brava, pega fogo (scripts/player/tedio.gd)

# cena encenada (final da luta): a Lume anda ate cena_x sozinha e nao leva dano
var cena := false
var cena_x := 0.0
var cena_textura: Texture2D = null
var _attack_anim_t := 0.0
var _escalar_t := 0.0
var _balanco_t := 0.0
var _giro_t := 0.0
var _sway_t := 0.0
var _vis_gancho := false
var _era_pend := false
var _flip_pend := false   # lado fixo enquanto pendurada
var _tex_gancho := ""      # fase do gancho cujo desenho esta em uso (escala e rotacao seguem o desenho, nao a fase)
var eixo_visual := 0.0    # eixo pega-cabeca desenhado (rad, 0 = reto para baixo); medido pelo teste de continuidade
var _sway := 0.0          # balanco visual de repouso, em rad
var _sway_v := 0.0
var _giro_k := 0
var _balanco_idx := 0.0   # pose (0..12) do ciclo do balanco, pela fase do pendulo
var _fade: Sprite2D      # segundo quadro por cima, com transparencia: mistura entre poses do gancho
var _rot_puxao := 0.0
var _nado_t := 0.0
var _ondas: Sprite2D

func _ready() -> void:
	add_to_group("player")
	floor_max_angle = deg_to_rad(57.0)   # anda nas raizes inclinadas do mangue
	floor_constant_speed = true           # subida e descida na mesma velocidade do chao plano
	attack_box.body_entered.connect(_on_attack_hit)
	attack_shape.disabled = true
	_last_safe = global_position
	sprite.scale = BASE_SCALE
	sprite.position.y = ALTURA_SPRITE
	if GameState.data.get("planar", false):
		can_planar = true
	can_gancho = GameState.data.get("gancho", false)
	gancho = Node2D.new()
	gancho.name = "Gancho"
	gancho.set_script(preload("res://scripts/player/gancho.gd"))
	add_child(gancho)
	can_mergulho = GameState.data.get("mergulho", false)
	garca = GameState.data.get("garca", false)
	can_brasa = GameState.data.get("brasa", false)
	nado = Node2D.new()
	nado.name = "Nado"
	nado.set_script(preload("res://scripts/player/nado.gd"))
	add_child(nado)
	brasa = Node2D.new()
	brasa.name = "Brasa"
	brasa.set_script(preload("res://scripts/player/brasa.gd"))
	add_child(brasa)
	pista = preload("res://scripts/player/pista.gd").new()
	add_child(pista)
	max_light = GameState.luz_maxima()
	light = max_light
	light_changed.emit(light, max_light)
	_ondas = Sprite2D.new()
	_ondas.name = "Ondas"
	_ondas.texture = TEX_ONDAS
	_ondas.visible = false
	sprite.add_child(_ondas)
	_fade = Sprite2D.new()
	_fade.visible = false
	sprite.add_child(_fade)
	_mat_parada = ShaderMaterial.new()
	_mat_parada.shader = SHADER_PARADA
	for nome in ["pio_suave", "pio_alto", "pio_desesperado", "baforada"]:   # sons do tedio (scripts/player/tedio.gd)
		var pt := AudioStreamPlayer.new()
		pt.name = "Som_" + nome
		pt.bus = "Efeitos"
		pt.stream = load("res://assets/audio/sons/tedio_%s_placeholder.wav" % nome)
		add_child(pt)
		_sons[nome] = pt
	_tedio.som.connect(_on_tedio_som)
	for nome in ["pulo", "assobio", "dano"]:
		var p := AudioStreamPlayer.new()
		p.name = "Som_" + nome
		p.bus = "Efeitos"
		p.stream = {"pulo": SOM_PULO, "assobio": SOM_ASSOBIO, "dano": SOM_DANO}[nome]
		add_child(p)
		_sons[nome] = p
	Suave.corpo(self)

func _on_tedio_som(nome: String, volume_db: float, pitch: float) -> void:
	var pt: AudioStreamPlayer = _sons.get(nome)
	if pt:
		pt.volume_db = volume_db
		pt.pitch_scale = pitch
		pt.play()

func _tocar(nome: String) -> void:
	var p: AudioStreamPlayer = _sons.get(nome)
	if p:
		p.play()

func _physics_process(delta: float) -> void:
	_timers(delta)
	if cena:
		_andar_em_cena(delta)
		return
	if position.y > kill_y:
		_caiu_no_vao()
	nado.atualizar_folego(delta)
	brasa.atualizar(delta)
	if can_brasa and not _tedio.travado() and Input.is_action_just_pressed("brasa"):
		brasa.acender()
	gancho.atualizar_mira()
	if gancho.ativo():
		gancho.mover(delta)
		move_and_slide()
		_update_visual(delta)
		return
	if nado.ativo():
		_state = "move"
		nado.mover(delta)
		move_and_slide()
		_update_visual(delta)
		return
	match _state:
		"move":
			_move(delta)
		"dodge":
			_dodge(delta)
		"climb":
			_climb(delta)
	var y_antes := global_position.y
	var no_chao := is_on_floor()
	var plano := no_chao and get_floor_normal().y < -0.97
	var no_declive := no_chao and get_floor_normal().y < -0.5   # chao plano ou barranco inclinado
	if _state == "move" and plano and velocity.y >= 0.0:
		_subir_degrau(delta)
	move_and_slide()
	# degrau baixo para baixo: desce andando, e o corpo acompanha sem tranco
	if _state == "move" and no_declive and not is_on_floor() and velocity.y >= 0.0 and na_agua == 0:
		var antes := floor_snap_length
		floor_snap_length = DEGRAU
		apply_floor_snap()
		floor_snap_length = antes
		if is_on_floor() and global_position.y - y_antes > 8.0:
			_degrau -= global_position.y - y_antes
	_update_visual(delta)

## Degrau baixo no caminho (emenda de sala, pedra, raiz): a Lume sobe andando, sem pular.
func _subir_degrau(delta: float) -> void:
	if absf(velocity.x) < 20.0:
		return
	var passo := Vector2(signf(velocity.x) * 3.0 + velocity.x * delta, 0.0)
	var bate := move_and_collide(passo, true)
	if bate == null or not bate.get_collider() is StaticBody2D or absf(bate.get_normal().x) < 0.92:
		return
	for h in range(6, int(DEGRAU) + 1, 4):
		var sobe := Vector2(0.0, -float(h))
		if test_move(global_transform, sobe):
			return
		if not test_move(global_transform.translated(sobe), passo):
			global_position += sobe
			_degrau += float(h)
			return

func _andar_em_cena(delta: float) -> void:
	velocity.x = clampf((cena_x - global_position.x) * 6.0, -SPEED, SPEED)
	velocity.y += GRAVITY * delta
	if absf(velocity.x) <= 20.0:
		velocity.x = 0.0
		facing = 1
	else:
		facing = signi(velocity.x)
	move_and_slide()
	_update_visual(delta)

func _timers(delta: float) -> void:
	_relogio += delta
	_coyote = maxf(0.0, _coyote - delta)
	_buffer = maxf(0.0, _buffer - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_whistle_cd = maxf(0.0, _whistle_cd - delta)
	_invuln = maxf(0.0, _invuln - delta)
	_safe_t += delta
	if is_on_floor() and _safe_t > 0.4 and na_agua == 0 and not _chao_inseguro():
		_safe_t = 0.0
		_last_safe = global_position

## Chao que nao serve de volta depois de cair na agua (baiacu inchado, que murcha).
func _chao_inseguro() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is Node and (c as Node).is_in_group("chao_inseguro"):
			return true
	return false

func _input_dir() -> float:
	return Input.get_axis("move_left", "move_right")

## Corrida: quem anda sem parar para o mesmo lado ganha velocidade, sem botao. Virar, parar, bater numa
## parede ou levar dano recomeca a conta; o pulo nao. No ar o que passa de SPEED se perde como no gancho,
## entao os vaos continuam do mesmo tamanho (no maximo ~25 px a mais).
func _corrida(dir: float, delta: float) -> bool:
	if signf(velocity.x) != dir or absf(velocity.x) < SPEED * 0.9:
		_corrida_t = 0.0
	_corrida_t += delta
	return _corrida_t > CORRIDA_ESPERA

func _move(delta: float) -> void:
	if _tedio.travado():      # retorno do tedio: ela se acalma antes de voltar ao jogo
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		if is_on_floor():
			_coyote = COYOTE
		else:
			velocity.y += GRAVITY * delta
		return
	var dir := _input_dir()
	if dir != 0.0:
		facing = signi(dir)
		if not is_on_floor() and absf(velocity.x) > SPEED and signf(velocity.x) == dir:
			# embalo no ar (soltar do gancho): mantem a velocidade e perde aos poucos
			velocity.x = move_toward(velocity.x, dir * SPEED, EMBALO_PERDA * delta)
		elif is_on_floor() and _corrida(dir, delta):
			velocity.x = move_toward(velocity.x, dir * SPEED * (1.0 + GameState.corrida()), CORRIDA_ACEL * delta)
		else:
			velocity.x = move_toward(velocity.x, dir * SPEED, ACCEL * delta)
	else:
		_corrida_t = 0.0
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if is_on_floor():
		_coyote = COYOTE
	else:
		velocity.y += GRAVITY * delta

	# Planar: segurar o pulo no ar abre as asas e amortece a queda.
	# (a gravidade sempre age; o planar so limita a velocidade da descida)
	if is_planando() and velocity.y > GLIDE_FALL:
		velocity.y = GLIDE_FALL

	if Input.is_action_just_pressed("jump"):
		_buffer = BUFFER
	if _buffer > 0.0 and _coyote > 0.0:
		_pular()
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= JUMP_CUT

	if Input.is_action_just_pressed("dodge") and _dodge_cd <= 0.0:
		_state = "dodge"
		_dodge_t = DODGE_TIME
		_dodge_cd = DODGE_CD
		_invuln = maxf(_invuln, DODGE_TIME + DODGE_FOLGA)
		velocity = Vector2(facing * DODGE_SPEED, 0.0)

	if Input.is_action_just_pressed("attack") and _attack_cd <= 0.0:
		_atacar()
	if Input.is_action_just_pressed("whistle") and _whistle_cd <= 0.0:
		_assobiar()
	if can_gancho and Input.is_action_just_pressed("gancho") and gancho.lancar():
		_state = "move"
		return

	if _in_vine and (Input.is_action_pressed("move_down") or (Input.is_action_pressed("move_up") and not _no_alto_do_cipo())):
		_state = "climb"
		velocity = Vector2.ZERO

## Poe a Lume num lugar (continuar o jogo, porta, renascer): ali vira o chao seguro, e a queda
## so volta a contar quando a sala nova ajustar kill_y. Sem isso, ao continuar num Pouso abaixo
## de y 1400 (Boca da Fenda) ela "caia" no mesmo quadro e voltava ao canto (0, 0) do mapa.
func colocar_em(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	if nado != null:
		nado.largar()
	_last_safe = pos
	kill_y = INF

func _pular() -> void:
	_buffer = 0.0
	_coyote = 0.0
	velocity.y = -JUMP_VEL
	sprite.scale = BASE_SCALE * Vector2(0.9, 1.12)
	_tocar("pulo")

func _dodge(delta: float) -> void:
	_dodge_t -= delta
	velocity.y = 0.0
	if _dodge_t <= 0.0:
		_state = "move"

## De pe no galho de onde o cipo pende (subir nao faz nada; descer agarra o cipo).
func _no_alto_do_cipo() -> bool:
	return _vine != null and is_on_floor() \
			and global_position.y - 20.0 <= _vine.global_position.y - float(_vine.get("altura")) / 2.0

## Descendo do galho: a Lume atravessa o galho de onde o cipo pende (so ele, e so ate passar).
func _descer_do_galho() -> void:
	var fundo: float = _vine.global_position.y + float(_vine.get("altura")) / 2.0
	if fundo < global_position.y + 120.0:
		return   # o chao no pe do cipo
	for i in get_slide_collision_count():
		var corpo := get_slide_collision(i).get_collider() as PhysicsBody2D
		if corpo == null or get_slide_collision(i).get_normal().y > -0.5:
			continue
		add_collision_exception_with(corpo)
		get_tree().create_timer(0.7, false).timeout.connect(func():
			if is_instance_valid(corpo):
				remove_collision_exception_with(corpo))

## No cipo (pedido do Jean, 19/12): presa ao eixo do cipo, sem andar para os lados (esquerda e
## direita so viram o corpo); no alto, sobe sozinha para a plataforma de cima, sem pular.
func _climb(delta: float) -> void:
	if not _in_vine:
		_state = "move"
		return
	var dir := _input_dir()
	var vdir := Input.get_axis("move_up", "move_down")
	if dir != 0.0:
		facing = signi(dir)
	velocity = Vector2(0.0, vdir * CLIMB_SPEED)
	if _vine != null and absf(global_position.x - _vine.global_position.x) > 80.0:
		_vine = null   # foi levada para longe do cipo (porta, volta ao pouso): solta
	if _vine != null:
		global_position.x = move_toward(global_position.x, _vine.global_position.x, 900.0 * delta)
		var topo: float = _vine.global_position.y - float(_vine.get("altura")) / 2.0
		if vdir > 0.0 and is_on_floor():
			_descer_do_galho()
		# as maos chegaram ao alto do cipo, ou a cabeca encostou no galho de onde ele pende
		if vdir < 0.0 and (global_position.y - 20.0 <= topo or is_on_ceiling()):
			if _subir_na_plataforma(topo):
				return
			velocity.y = 0.0   # cipo sem plataforma em cima: para no alto
	if Input.is_action_just_pressed("jump"):
		_state = "move"
		_pular()

## Procura o chao logo acima ou na altura do alto do cipo e poe a Lume em pe nele.
func _subir_na_plataforma(topo: float) -> bool:
	# primeiro bem em cima do cipo, depois para o lado em que ela olha, depois o outro
	for dx in [0.0, 70.0, 140.0, 210.0, -70.0, -140.0, -210.0]:
		var x: float = global_position.x + dx * facing
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, topo - 120.0), Vector2(x, topo + 40.0), 1)
		q.exclude = [get_rid()]
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		if r.is_empty() or (r["normal"] as Vector2).y > -0.5:
			continue
		_pisar_do_cipo(Vector2(x, (r["position"] as Vector2).y - 27.0))
		return true
	return false

## Do alto do cipo para a plataforma: um impulso curto em arco (0,25 s), sem pular.
func _pisar_do_cipo(pos: Vector2) -> void:
	velocity = Vector2.ZERO
	_state = "subindo"
	var de := global_position
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float):
		global_position = de.lerp(pos, k) + Vector2(0.0, -28.0 * sin(k * PI)), 0.0, 1.0, 0.25)
	t.tween_callback(func():
		_state = "move"
		_safe_t = 0.0
		_last_safe = global_position)

func is_planando() -> bool:
	return can_planar and not is_on_floor() and Input.is_action_pressed("jump") and velocity.y >= GLIDE_FALL * 0.5

func _atacar() -> void:
	_attack_cd = ATTACK_CD
	_acertados.clear()
	attack_box.position.x = (ALCANCE_GARCA if garca else 44.0) * facing
	attack_box.scale = Vector2.ONE * (CAIXA_GARCA if garca else 1.0)
	attack_shape.disabled = false
	get_tree().create_timer(ATTACK_TIME).timeout.connect(func(): attack_shape.disabled = true)
	# animacao do bico + pequeno impulso visual
	_attack_anim_t = ATTACK_TIME + 0.10
	sprite.scale = Vector2(BASE_SCALE.x * 1.2, BASE_SCALE.y * 0.85)

func _assobiar() -> void:
	_whistle_cd = whistle_recarga
	_assobio_anim_t = 0.35
	var pulse := pulse_scene.instantiate()
	pulse.global_position = global_position
	get_parent().add_child(pulse)
	_tocar("assobio")
	assobiou.emit()

## A bicada: 1, ou FORCA_GARCA depois da evolucao.
func forca_bicada() -> int:
	return FORCA_GARCA if garca else 1

## Na luta do Boitata ela se descobre na ave branca dos ecos. Fica assim (salvo).
func evoluir() -> void:
	garca = true
	GameState.data["garca"] = true

## O quadro da garca que corresponde a um quadro da Lume (o mesmo nome em assets/art/garca).
func _garca_de(tex: Texture2D) -> Texture2D:
	if tex == null:
		return tex
	if not _garca_tex.has(tex):
		var n := tex.resource_path.get_file().get_basename().trim_prefix("lume_").trim_suffix("_placeholder")
		var c := "res://assets/art/garca/garca_%s_placeholder.png" % n
		_garca_tex[tex] = load(c) if ResourceLoader.exists(c) else tex
	return _garca_tex[tex]

func _on_attack_hit(body: Node) -> void:
	_bicar(body)

## Regra do dano (docs/01): quem alcanca primeiro leva a vantagem.
## O bicho bicado fica PROTEGIDA s sem ferir a Lume; os outros ferem normalmente.
func _bicar(body: Node) -> void:
	if _acertados.has(body) or not body.is_in_group("inimigos") or not body.has_method("levar_dano"):
		return
	_acertados[body] = true
	_protegida[body] = _agora() + PROTEGIDA
	var pega: bool = not body.has_method("pode_levar_bicada") or body.pode_levar_bicada()
	body.levar_dano(forca_bicada(), global_position)
	if pega:
		Impacto.bicada(body, global_position, body.get("_dying") == true)
	else:   # casco, bola, teto: o bico resvala (so a faisca, sem pausa)
		Impacto.faiscas(get_parent(), (body as Node2D).global_position.lerp(global_position, 0.4), Impacto.COR_BICADA, 4, 160.0)

## Tempo de jogo (nao o do relogio): a pausa do impacto (Impacto.pausa) desacelera o jogo,
## e a protecao de quem bicou primeiro tem que andar junto com o recuo do bicho.
func _agora() -> float:
	return _relogio

func _bico_saindo() -> bool:
	return not attack_shape.disabled

## O bicho nao fere se acabou de ser bicado, ou se o bico esta saindo e alcanca ele
## agora (empate no mesmo quadro: a bicada ganha).
func protegida_de(bicho: Node) -> bool:
	if bicho == null or not is_instance_valid(bicho):
		return false
	if bicho.get("fere_sempre") == true:
		return false
	if _protegida.get(bicho, 0.0) > _agora():
		return true
	if _bico_saindo() and bicho is Node2D:
		var d: Vector2 = (bicho as Node2D).global_position - global_position
		if signf(d.x) == facing and absf(d.x) <= ALCANCE_BICO + 30.0 and absf(d.y) <= 50.0:
			_bicar(bicho)
			return true
	return false

## fonte: o bicho que encostou (null para dano sem dono). Devolve se a luz caiu.
func levar_dano(qtd: int, de: Vector2, fonte: Node = null) -> bool:
	if cena or _invuln > 0.0 or _state == "dodge":
		return false
	if fonte != null and protegida_de(fonte):
		return false
	# quem foi tocado primeiro perde a bicada que estava saindo
	attack_shape.set_deferred("disabled", true)
	light = maxi(0, light - qtd)
	light_changed.emit(light, max_light)
	_invuln = 1.0
	_dano_anim_t = 0.25
	_tedio.cancelar()
	_tocar("dano")
	Impacto.dano(self)
	velocity = (global_position - de).normalized() * Vector2(320.0, 260.0)
	if light <= 0:
		_morrer()
	return true

## Regra do canto (docs/01): a nota do canto estrangeiro apaga luz so por um tempo.
## A luz volta sozinha depois de `segundos`, se a Lume nao morrer antes.
func apagar_luz(qtd: int, de: Vector2, segundos: float) -> void:
	if not levar_dano(qtd, de) or light <= 0:
		return
	_anel_apagando()
	var id := _vida_id
	await get_tree().create_timer(segundos, false).timeout
	if id != _vida_id or not is_inside_tree():
		return
	light = mini(max_light, light + qtd)
	light_changed.emit(light, max_light)

## O canto "engole" a luz: um anel violeta fecha em volta dela e o brilho encolhe.
func _anel_apagando() -> void:
	var anel := Line2D.new()
	for i in range(33):
		anel.add_point(Vector2.from_angle(TAU * i / 32.0) * 120.0)
	anel.width = 8.0
	anel.default_color = Color(0.7, 0.45, 1.0, 0.9)
	add_child(anel)
	var t := anel.create_tween()
	t.tween_property(anel, "scale", Vector2(0.2, 0.2), 0.45).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(anel, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	t.tween_callback(anel.queue_free)

## Altura do som do proximo Assobio (a luta responde no mesmo tom das notas).
func afinar(tom := 1.0) -> void:
	_sons["assobio"].pitch_scale = tom

## Uma pena completou a conta: a lamparina ganha uma chama e enche, com um clarao.
func ganhar_chama() -> void:
	max_light = GameState.luz_maxima()
	_vida_id += 1
	light = max_light
	light_changed.emit(light, max_light)
	var t := glow.create_tween()
	glow.scale = Vector2.ONE * 3.2
	glow.modulate.a = 1.0
	t.tween_property(glow, "scale", Vector2.ONE * 1.8, 0.8).set_ease(Tween.EASE_OUT)

func restaurar_luz() -> void:
	_morta = false
	_vida_id += 1
	light = max_light
	light_changed.emit(light, max_light)

## Baiacu inchado (area 2): pisar nele joga a Lume para cima.
func quicar(vel: float) -> void:
	velocity.y = -vel
	_coyote = 0.0
	sprite.scale = BASE_SCALE * Vector2(0.85, 1.18)
	_tocar("pulo")

## Agua funda (area 2): o mesmo que cair num vao, volta ao ultimo chao seguro e apaga 1 de luz.
func cair_na_agua(volta := Vector2.INF) -> void:
	if cena:
		return
	if volta != Vector2.INF:
		_last_safe = volta
	_caiu_no_vao()

func _caiu_no_vao() -> void:
	if _morta:
		return
	light = maxi(0, light - 1)
	light_changed.emit(light, max_light)
	_tocar("dano")
	# volta ao ultimo chao seguro mesmo morrendo: fora do vao, a queda nao se repete
	# a cada quadro enquanto o jogo espera para renascer no Pouso
	if gancho != null and gancho.ativo():
		gancho.soltar(false)
	global_position = _last_safe
	velocity = Vector2.ZERO
	if light <= 0:
		_morrer()
		return
	_invuln = 1.0

## Com o Mergulho a agua funda vira caminho. Devolve false sem o poder (vale a regra antiga).
func entrar_na_agua(agua: Area2D) -> bool:
	if not can_mergulho or cena:
		return false
	if gancho.ativo():
		gancho.soltar(false)
	nado.entrar(agua)
	return true

func sair_da_agua() -> void:
	nado.largar_superficie()
	sprite.scale = BASE_SCALE * Vector2(0.9, 1.12)
	_tocar("pulo")

## Acabou o ar debaixo da agua.
func perder_folego() -> void:
	nado.largar()
	_caiu_no_vao()

## A Brasa gasta a luz da lamparina por um tempo. Nunca apaga a ultima chama.
func gastar_luz(qtd: int, segundos: float) -> bool:
	if _morta or light <= qtd:
		return false
	light -= qtd
	light_changed.emit(light, max_light)
	_devolver_luz(qtd, segundos)
	return true

func _devolver_luz(qtd: int, segundos: float) -> void:
	var id := _vida_id
	await get_tree().create_timer(segundos, false).timeout
	if id != _vida_id or not is_inside_tree():
		return
	light = mini(max_light, light + qtd)
	light_changed.emit(light, max_light)

## Avisa a morte uma vez so; restaurar_luz() libera de novo.
func _morrer() -> void:
	if _morta:
		return
	_morta = true
	_vida_id += 1
	morreu.emit()

func entrar_vine(v: Node2D = null) -> void:
	_in_vine = true
	if v != null:
		_vine = v
		if not _vines.has(v):
			_vines.append(v)

## Dois cipos perto um do outro: sair de um nao solta o outro.
func sair_vine(v: Node2D = null) -> void:
	_vines.erase(v)
	_vines = _vines.filter(func(c): return is_instance_valid(c))
	if v != null and not _vines.is_empty():
		_vine = _vines.back()
		return
	_vines.clear()
	_in_vine = false
	_vine = null
	if _state == "climb":
		_state = "move"

## No barranco o corpo acompanha a inclinacao do chao (gira em torno dos pes), sem tranco.
func _inclinar_no_declive(delta: float) -> void:
	var alvo := 0.0
	if _state == "move" and is_on_floor() and not (nado != null and nado.ativo()) and (gancho == null or gancho.fase == ""):
		var nx := get_floor_normal().x
		if absf(nx) < 0.75:
			alvo = asin(nx) * INCLINA_DECLIVE
	_inclina = lerpf(_inclina, alvo, minf(1.0, delta * 12.0))
	if absf(_inclina) > 0.01:
		sprite.rotation = _inclina
		sprite.position = sprite.position.rotated(_inclina)

## Mostra o quadro mais proximo da posicao fracionaria u da lista (ini..ini+n-1).
func _misturar(lista: Array[Texture2D], u: float, ini: int = 0, n: int = -1) -> void:
	var cnt: int = lista.size() - ini if n < 0 else n
	var uu: float = clampf(u, 0.0, float(cnt - 1))
	var i: int = mini(int(uu), maxi(cnt - 2, 0))
	var f: float = uu - float(i)
	if f > 0.98 and i + 1 < cnt:
		i += 1
		f = 0.0
	sprite.texture = lista[ini + i + (1 if f >= 0.5 and i + 1 < cnt else 0)]   # troca seca: sem mistura (ficava semitransparente)

## Depois da baforada do tedio, executa o comando que o jogador mandou (ele estava guardado durante a trava).
func _repetir_comando(delta: float) -> void:
	if _cmd_soltar > 0.0:           # toque curto: solta de novo depois de um instante
		_cmd_soltar -= delta
		if _cmd_soltar <= 0.0:
			Input.action_release(_cmd_acao)
	if _cmd_apertar != &"":         # um quadro depois de soltar: vira "apertou agora"
		Input.action_press(_cmd_apertar)
		if not _cmd_segurando:
			_cmd_acao = _cmd_apertar
			_cmd_soltar = 0.12
		_cmd_apertar = &""
	var c := _tedio.pegar_comando()
	if c != &"":
		_cmd_segurando = _tedio.liberado_segurando
		Input.action_release(c)
		_cmd_apertar = c

func _update_visual(delta: float) -> void:
	# pendurada: o lado fica o mesmo com que ela chegou (o balanco para tras e para frente e da rotacao);
	# so ao soltar o lado volta a seguir o facing
	var em_pend: bool = gancho != null and gancho.fase == "pendurada"
	if em_pend and not _era_pend:
		_flip_pend = sprite.flip_h if _tex_gancho == "puxando" else facing < 0
	_era_pend = em_pend
	sprite.flip_h = _flip_pend if em_pend else facing < 0
	# amassa um pouco ao pousar; o estica do pulo esta em _pular
	if is_on_floor() and _no_ar:
		sprite.scale = BASE_SCALE * Vector2(1.12, 0.88)
	_no_ar = not is_on_floor()
	sprite.scale = sprite.scale.move_toward(BASE_SCALE, delta * 2.0)
	# animacao por estado: bico > chao (anda/parada) > planar > subida > queda
	_attack_anim_t = maxf(0.0, _attack_anim_t - delta)
	_assobio_anim_t = maxf(0.0, _assobio_anim_t - delta)
	_dano_anim_t = maxf(0.0, _dano_anim_t - delta)
	_fade.visible = false
	sprite.self_modulate.a = 1.0
	_tex_gancho = ""
	var quieta: bool = is_on_floor() and (absf(velocity.x) <= 20.0 or _tedio.estagio == Tedio.Estagio.FOGO or _tedio.travado()) and not cena and not garca and _state == "move" \
			and _attack_anim_t <= 0.0 and _assobio_anim_t <= 0.0 and _dano_anim_t <= 0.0 \
			and (gancho == null or gancho.fase == "") and not (nado != null and nado.ativo())
	_tedio.atualizar(delta, quieta, _tedio.algum_botao())
	if _tedio.travado():     # a direcao apertada para voltar nao anda ate a baforada acabar
		velocity.x = 0.0
	_repetir_comando(delta)
	if cena and cena_textura != null and absf(velocity.x) <= 20.0:
		sprite.texture = cena_textura
	elif _dano_anim_t > 0.0:
		sprite.texture = TEX_DANO
	elif _state == "climb" or _state == "subindo":
		var quadros: Array[Texture2D] = TEX_DESCER if velocity.y > 1.0 else TEX_SUBIR
		sprite.texture = quadros[int(_escalar_t) % quadros.size()]
	elif gancho != null and gancho.fase == "lancando":
		_tex_gancho = "lancando"
		_misturar(TEX_GANCHO_LP, gancho._t / gancho.LANCAR_T * float(GANCHO_LANCAR - 1), 0, GANCHO_LANCAR)
		_giro_t = 0.0
	elif gancho != null and gancho.fase == "puxando":
		_tex_gancho = "puxando"
		_giro_t = 0.0
		_balanco_t += delta      # puxada: do corpo em diagonal ate chegar de cabeca para baixo, com as patas abertas
		var resto := TEX_GANCHO_LP.size() - GANCHO_LANCAR
		var falta: float = (gancho.alvo.global_position + gancho.PENDURADA - global_position).length()
		var tot: float = maxf((gancho.alvo.global_position + gancho.PENDURADA - gancho.ponto_partida).length(), 1.0)
		_misturar(TEX_GANCHO_LP, (1.0 - falta / tot) * float(resto - 1), GANCHO_LANCAR, resto)
	elif gancho != null and gancho.fase == "pendurada":
		_tex_gancho = "pendurada"
		_balanco_t += delta
		# a pose vem do angulo do pendulo: de um lado ao outro, sem tempo proprio
		var lado := -1.0 if _flip_pend else 1.0
		# balanco visual de repouso: some quando o balanco de verdade pega embalo
		_sway_t += delta
		var peso: float = 1.0 - clampf(maxf(absf(gancho.angulo), absf(gancho.giro) / BALANCO_OMEGA) / 0.25, 0.0, 1.0)
		_sway = SWING_A * peso * sin(_sway_t * SWING_W)
		_sway_v = SWING_A * peso * SWING_W * cos(_sway_t * SWING_W)
		if _giro_t < GIRO_T:
			_giro_t += delta
			_misturar(TEX_GANCHO_GIRO, _giro_t / GIRO_T * float(TEX_GANCHO_GIRO.size() - 1))
			_giro_k = clampi(int(_giro_t / GIRO_T * float(TEX_GANCHO_GIRO.size())), 0, TEX_GANCHO_GIRO.size() - 1)
		else:
			# o corpo gira por codigo (angulo do pendulo); as 12 poses (asas, cauda, lanterna) acompanham a fase do
			# pendulo: centro indo para a direita, ponta direita, centro indo para a esquerda, ponta esquerda
			var al: float = (gancho.angulo + _sway) * lado
			var vel: float = (gancho.giro + _sway_v) * lado / BALANCO_OMEGA
			if al * al + vel * vel > 0.0036:
				_balanco_idx = fposmod((PI * 0.5 - atan2(vel, al)) / TAU * float(TEX_GANCHO_BALANCO.size()), float(TEX_GANCHO_BALANCO.size()))
			sprite.texture = TEX_GANCHO_BALANCO[int(_balanco_idx) % TEX_GANCHO_BALANCO.size()]
	elif _assobio_anim_t > 0.0 and is_on_floor() and absf(velocity.x) <= 20.0:
		sprite.texture = TEX_ASSOBIO   # parada: a pose de assobio inteira
	elif _state == "dodge":
		var prog := 1.0 - (_dodge_t / DODGE_TIME)
		sprite.texture = TEX_DODGE[clampi(int(prog * TEX_DODGE.size()), 0, TEX_DODGE.size() - 1)]
	elif _attack_anim_t > 0.0:
		sprite.texture = TEX_PECK
	elif nado != null and nado.ativo():
		# nadando: as batidas da esquiva, devagar (arte propria quando houver)
		_nado_t += delta * (2.0 + velocity.length() / 60.0)
		# na superficie tambem bate as asas: parada na pose de pe, parecia em pe sobre a agua (Jean, 24/12)
		sprite.texture = TEX_NADO[int(_nado_t) % TEX_NADO.size()]
	elif is_on_floor():
		if absf(velocity.x) > 20.0:
			_andando_t += delta
			if _andando_t < ARRANQUE:
				sprite.texture = TEX_ARRANQUE
			else:
				# o passo acompanha a velocidade, para o pe nao patinar
				_walk_t += delta * QUADROS_POR_S * clampf(absf(velocity.x) / SPEED, 0.5, 1.5)
				sprite.texture = TEX_WALK[int(_walk_t) % TEX_WALK.size()]
		else:
			_walk_t = 0.0
			_andando_t = 0.0
			var tedio_tex := _tedio.textura()
			sprite.texture = tedio_tex if tedio_tex != null else TEX_IDLE
	elif is_planando():
		sprite.texture = TEX_GLIDE
	elif velocity.y < 0.0:
		sprite.texture = TEX_JUMP
	else:
		sprite.texture = TEX_FALL
	var base_tex := sprite.texture     # o quadro da Lume; na forma de garca, o mesmo quadro da garca
	if garca:
		sprite.texture = _garca_de(base_tex)
	sprite.offset.y = OFFSET_GARCA if garca else 0.0
	# no cipo: cada puxada sobe o corpo e inclina um pouco, de um lado e do outro
	sprite.rotation = 0.0
	_degrau = move_toward(_degrau, 0.0, delta * maxf(180.0, absf(_degrau) * 12.0))
	# saiu do desenho do gancho (soltar, pular, dano): escala e rotacao voltam no mesmo quadro da troca de textura
	if _vis_gancho and _tex_gancho == "":
		sprite.scale = BASE_SCALE
		sprite.rotation = 0.0
	_vis_gancho = _tex_gancho != ""
	sprite.position = Vector2(0.0, ALTURA_SPRITE + _degrau)
	_inclinar_no_declive(delta)
	glow.position = _glow_pos0
	if _tedio.ativo():     # movimento por codigo do tedio (pulos do fogo, etc.): pes fixos no chao ao achatar
		sprite.scale = BASE_SCALE * _tedio.mov_esc
		var mov := _tedio.mov_pos + Vector2(0.0, -Tedio.PES_QUADRO * BASE_SCALE.y * (_tedio.mov_esc.y - 1.0))
		sprite.position += mov
		glow.position += mov
		sprite.rotation += _tedio.mov_rot * (-1.0 if sprite.flip_h else 1.0)
	if _state == "climb":
		if absf(velocity.y) > 1.0 or absf(velocity.x) > 1.0:
			_escalar_t += delta * ESCALAR_PASSOS
		# o eixo de agarrar (pes) esta no centro do quadro: ele cai em cima do cipo, sem balanco de codigo
		sprite.position.x = 0.0
	elif _tex_gancho == "puxando":
		# o corpo aponta para onde a raiz puxa
		var v := velocity
		if absf(v.x) > 20.0:
			sprite.flip_h = v.x < 0.0
		# a diagonal esta desenhada nos quadros (cerca de 30 graus); o resto vira por codigo, suave, com a direcao do puxao
		var alvo_rot: float = 0.0
		if v.length() > 40.0:
			alvo_rot = clampf(atan2(v.y, absf(v.x)) + 0.5, -0.7, 0.7) * (-1.0 if sprite.flip_h else 1.0)
		_rot_puxao = lerp_angle(_rot_puxao, alvo_rot, minf(1.0, delta * 14.0))
		sprite.rotation = _rot_puxao
		sprite.scale = BASE_SCALE * ESCALA_GANCHO_LP
	elif _tex_gancho == "lancando":
		_rot_puxao = 0.0
		sprite.rotation = 0.0
		sprite.scale = BASE_SCALE * ESCALA_GANCHO_LP
	elif _tex_gancho == "pendurada":
		# a Lume gira como pendulo em volta do no; o quadro ja vem inclinado, e as pontas dos pes
		# ficam na raiz (GARRA_PENDURADA), logo abaixo do no
		sprite.scale = BASE_SCALE * ESCALA_BALANCO
		var tex_h := float(sprite.texture.get_height())
		var pega: Vector2 = (gancho.GARRA_PENDURADA - gancho.PENDURADA).rotated(-gancho.angulo)
		# giro continuo: o quadro mais proximo ja vem inclinado; o que falta para o angulo do pendulo gira por codigo,
		# em volta da pega (as pontas dos pes)
		# o eixo pega-cabeca de cada desenho vem inclinado (PHI_*): a rotacao compensa, e o eixo do corpo segue o pendulo
		var inv: float = -1.0 if sprite.flip_h else 1.0
		var rot: float
		if _giro_t >= GIRO_T:
			var phi_b: float = PHI_BALANCO[int(_balanco_idx) % PHI_BALANCO.size()] * inv
			rot = -(gancho.angulo + _sway) - phi_b
			eixo_visual = rot + phi_b
		else:
			# o eixo do corpo sobe em rampa do primeiro quadro do giro ate o eixo do pendulo; a rotacao absorve a
			# inclinacao propria de cada desenho (PHI_GIRO)
			var w: float = clampf(_giro_t / GIRO_T, 0.0, 1.0)
			var eixo: float = lerpf(PHI_GIRO[0] * inv, -(gancho.angulo + _sway), w)
			rot = eixo - PHI_GIRO[_giro_k] * inv
			eixo_visual = eixo
		sprite.rotation = rot
		var do_centro := Vector2(0.0, (tex_h * 0.5 - BALANCO_PEGA_Y) * sprite.scale.y)
		sprite.position = pega + do_centro.rotated(rot)
	# cantando em movimento (andando, no ar, planando, no cipo): a pose do movimento continua
	# e as ondas saem do bico
	var cantando_movendo := _assobio_anim_t > 0.0 and base_tex != TEX_ASSOBIO
	_ondas.visible = cantando_movendo
	if cantando_movendo:
		_ondas.flip_h = sprite.flip_h
		var k := 1.0 - _assobio_anim_t / 0.35
		_ondas.position.x = facing * 10.0 * k
		_ondas.modulate.a = 1.0 - k * 0.6
	# a lamparina enfraquece: o brilho acompanha a luz
	var frac := float(light) / float(max_light)
	glow.scale = glow.scale.move_toward(Vector2.ONE * lerpf(0.25, 1.8, frac), delta * 3.0)
	glow.modulate.a = lerpf(0.08, 0.6, frac) * pista.brilho()
	var cor_luz := _tedio.cor_brilho(Time.get_ticks_msec() / 1000.0)   # vermelha brava, laranja no fogo
	glow.modulate = Color(cor_luz.r, cor_luz.g, cor_luz.b, glow.modulate.a)
	# parada, ela respira e a chama tremula (o brilho em volta acompanha)
	var parada := base_tex == TEX_IDLE
	sprite.material = _mat_parada if parada and not garca else null   # o respirar e medido no desenho da Lume
	if parada:
		var t := Time.get_ticks_msec() / 1000.0
		glow.modulate.a *= 1.0 + 0.10 * sin(t * 7.3) + 0.06 * sin(t * 13.1 + 1.7)
	if _tedio.estagio == Tedio.Estagio.FOGO:     # a chama da lamparina tremula forte
		var tf := Time.get_ticks_msec() / 1000.0
		glow.modulate.a *= 1.0 + 0.22 * sin(tf * 31.0) + 0.12 * sin(tf * 17.0 + 1.3)
	# pisca quando invulneravel
	sprite.modulate.a = 0.45 if _invuln > 0.0 and int(_invuln * 12.0) % 2 == 0 else 1.0
