extends Node2D
## Luta do soco-boi no Ninhal (docs/07, "Chefe: o soco-boi"). Ensina o gancho como fuga e o soltar
## com impulso para atacar de cima. Ele nao morre e nao e mau: ve a lamparina e pensa que e fogo.
## 1. O bote: aviso de 0,4 s e um bote reto ate a Lume; se erra, o bico fica preso 2 s (hora de bicar).
##    Tres bicadas, uma por ciclo.
## 2. A mare: ele bate as asas e o chao vira agua funda. So restam os nos e as raizes altas; ele anda
##    na agua e da botes nos nos. Depois de cada bote ele bate as asas e uma onda cobre as raizes: so quem
##    esta pendurada num no escapa. Perto do ninho ele empurra a Lume com o vento. Tres acertos na cabeca presa.
## 3. Final: cansado no ninho. A Lume assobia baixinho perto dele (cobrindo a chama); as flores do
##    ninhal reacendem, os guaras acordam vermelhos, ele tenta cantar e nada sai. "Quem calou o mangue?"
## Morrer na luta volta ao Pouso 4 e a luta recomeca do zero. Valores para afinar jogando.

const SOCO := preload("res://scripts/enemies/soco_boi.gd")
const AGUA := preload("res://scripts/objects/agua_funda.gd")
const TEX_GUARA_DORME := preload("res://assets/art/mangue_guara_dormindo_placeholder.png")
const TEX_GUARA_VIVO := preload("res://assets/art/mangue_guara_acordado_placeholder.png")
const TEX_FLOR := preload("res://assets/art/mangue_flor_acesa_placeholder.png")
const TEX_ESCORA := preload("res://assets/art/mangue_escora_placeholder.png")

const AVISO := 0.4
const BOTE_T := 0.18
const PRESO := 2.0
const PAUSA_FASE1 := Vector2(1.1, 1.7)   # s parado como um galho entre um bote e outro
const PAUSA_FASE2 := Vector2(0.9, 1.4)
const ACERTOS := 3
const MARE_SOBE := 2.5          # s
const BOIA := 130.0             # quanto ele sobe com a mare
const VEL_NA_AGUA := 140.0
const ONDA_AVISO := 1.3         # s: a agua recua e ele bate as asas
const ONDA_VEL := 640.0
const ONDA_TOPO := 2584.0 - 2900.0   # a crista acima da mare: cobre a raiz alta, passa rente aos nos
const VENTO_ESPERA := 0.7       # s que ele deixa a Lume no ninho durante a mare
const VEL_NA_LAMA := 220.0
const PERTO_BOTE := 600.0       # na fase 1 ele chega ate aqui da Lume antes do bote
const FOLGA_PAREDE := 260.0     # o corpo dele nao passa da beira da arena
const PERTO_DO_NINHO := 260.0   # o Assobio do final vale ate aqui
const BARREIRA := Vector2(48, 320)

var arena_esq := 71040.0
var arena_dir := 72960.0
var piso_y := 3140.0
var soco_pos := Vector2(72100, 3140)
var ninho := Vector2(72650, 2650)     # pes dele no ninho
var mare_y := 2900.0
var ninho_frente := Vector2.INF       # canto da beira da frente do ninho: passa na frente dele deitado
var ninho_pintado := false            # o ninho e os ovos ja estao na pintura da sala
var pos_guaras: Array = []            # layout "guaras": onde eles dormem (nas copas do fundo)
var escala_guara := 0.55
var pos_flores: Array = []            # layout "flores": os botoes pintados que reacendem
var refugio := Vector2(71250, 2620)   # raiz alta: volta segura quando a mare sobe

var estado := "espera"   # espera | fase1 | fase2 | final | curado
var acertos := 0
var _gen := 0
var _player: Node2D
var _soco: Node2D
var _agua: Area2D
var _barreira: StaticBody2D
var _guaras: Array = []        # [pos, aceso]
var _flores: Array = []
var _luz_final := 0.0
var _halo := _fazer_halo()    # brilho macio das flores acesas
var _assobiou_perto := false
var _beira: Sprite2D            # beira da frente do ninho
var _vaga: Node2D               # a onda que esta passando
var _avisou_onda := false
var _avisou_ninho := false
var _no_ninho_t := 0.0
var _rearmar := 0.0            # depois de morrer, espera a Lume renascer no Pouso

static func _fazer_halo() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 0.62, 0.28, 0.42), Color(1, 0.55, 0.22, 0.16), Color(1, 0.5, 0.2, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 96
	t.height = 96
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func _ready() -> void:
	_soco = SOCO.new()
	_soco.position = soco_pos
	add_child(_soco)
	_soco.bicado.connect(_ao_bicar)
	_soco.ferindo(false)
	_agua = AGUA.new()
	_agua.tamanho = Vector2(arena_dir - arena_esq, piso_y + 200.0 - mare_y)
	_agua.position = Vector2(arena_esq, piso_y + 400.0)   # escondida abaixo do chao ate a mare
	add_child(_agua)
	if ninho_frente != Vector2.INF:
		_beira = Sprite2D.new()
		_beira.texture = preload("res://assets/art/soco/ninho_frente_placeholder.png")
		_beira.centered = false
		_beira.position = ninho_frente
		_beira.visible = false
		add_child(_beira)
	for g in pos_guaras:
		_guaras.append(Vector2(g[0], g[1]))
	for fl in pos_flores:
		_flores.append(Vector2(fl[0], fl[1]))
	if pos_guaras.is_empty():
		for i in 5:
			_guaras.append(Vector2(ninho.x - 160.0 + i * 70.0, ninho.y - 150.0 - (i % 2) * 30.0))
	if pos_flores.is_empty():
		for i in 9:
			_flores.append(Vector2(arena_esq + 120.0 + i * 200.0, piso_y - 6.0))
	if GameState.data.get("mangue_curado", false):
		_mostrar_curado()

func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player.morreu.connect(_ao_morrer)
		_player.assobiou.connect(_ao_assobiar)
	_rearmar = maxf(0.0, _rearmar - _delta)
	if estado == "espera" and _rearmar <= 0.0 and _player.global_position.x > arena_esq + 260.0 \
			and _player.global_position.y > piso_y - 600.0:
		_iniciar()
	if estado in ["fase1", "fase2"]:
		_soco.olhar_para(_player.global_position.x)
	queue_redraw()

func _agora_gen(g: int) -> bool:
	return g == _gen and is_inside_tree()

func _esperar(s: float, g: int) -> bool:
	await get_tree().create_timer(s, false).timeout
	return _agora_gen(g)

func _progresso(fase: int, feitos: int) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("luta_progresso"):
		hud.luta_progresso(fase, feitos, "Bique o bico preso" if fase == 1 else "A onda cobre as raízes: fique num nó")

# ---------- inicio e reinicio ----------
func _iniciar() -> void:
	_gen += 1
	var g := _gen
	estado = "fase1"
	acertos = 0
	_fechar(true)
	_progresso(1, 0)
	if not await _esperar(0.8, g):
		return
	_fase1(g)

func _ao_morrer() -> void:
	if estado != "fase1" and estado != "fase2":
		return
	_gen += 1
	estado = "espera"
	_rearmar = 2.0
	_progresso(0, 0)
	_fechar(false)
	_baixar_mare(0.1)
	if _vaga != null and is_instance_valid(_vaga):
		_vaga.queue_free()
	_vaga = null
	_soco.vulneravel = false
	_soco.ferindo(false)
	_soco.pose = "parado"
	_soco.position = soco_pos
	_soco.descansar_cabeca()

func _fechar(sim: bool) -> void:
	var nivel := get_parent()
	if _barreira != null:
		_barreira.queue_free()
		_barreira = null
	if not sim:
		if nivel.has_method("soltar_camera"):
			nivel.soltar_camera()
		return
	if nivel.has_method("travar_camera"):
		nivel.travar_camera(arena_esq)
	# raizes de escora fecham a passagem da esquerda durante a luta
	_barreira = StaticBody2D.new()
	_barreira.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = BARREIRA
	cs.shape = r
	cs.position = Vector2(BARREIRA.x / 2.0, -BARREIRA.y / 2.0)
	_barreira.add_child(cs)
	var arte := Sprite2D.new()
	arte.texture = TEX_ESCORA
	arte.centered = false
	arte.offset = Vector2(-TEX_ESCORA.get_width() / 2.0, -TEX_ESCORA.get_height())
	arte.position = Vector2(BARREIRA.x / 2.0, 14.0)
	arte.modulate = Color(0.6, 0.74, 0.74)
	arte.scale = Vector2(1.0, 0.05)      # as raizes crescem do chao
	arte.create_tween().tween_property(arte, "scale:y", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_barreira.add_child(arte)
	_barreira.position = Vector2(arena_esq, piso_y)
	add_child(_barreira)

# ---------- fase 1: o bote ----------
func _fase1(g: int) -> void:
	while estado == "fase1":
		# da uns passos na lama ate perto da Lume e fica imovel como um galho
		while absf(_player.global_position.x - _soco.position.x) > PERTO_BOTE:
			await get_tree().physics_frame
			if not _agora_gen(g):
				return
			var alvo := clampf(_player.global_position.x, arena_esq + FOLGA_PAREDE, arena_dir - FOLGA_PAREDE)
			_soco.position.x = move_toward(_soco.position.x, alvo, VEL_NA_LAMA * get_physics_process_delta_time())
			_soco.descansar_cabeca()
			if absf(alvo - _soco.position.x) < 2.0:
				break
		if not await _esperar(randf_range(PAUSA_FASE1.x, PAUSA_FASE1.y), g):
			return
		if not await _bote(g):
			break
	if estado == "fase2" and _agora_gen(g):
		_fase2(g)

## Aviso, bote reto ate onde a Lume estava; errou, o bico fica preso. Devolve false se a luta parou.
func _bote(g: int) -> bool:
	_soco.recolher()
	var alvo: Vector2 = _player.global_position
	if not await _esperar(AVISO, g):
		return false
	var de: Vector2 = _soco.cabeca_global()
	var ate: Vector2 = _soco.ponta_do_bote(alvo)
	_soco.pose = "bote"
	_soco.acertou_lume = false
	_soco.ferindo(true)
	var t := 0.0
	var acertou := false
	while t < BOTE_T:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return false
		t += get_physics_process_delta_time()
		_soco.mover_cabeca_para(de.lerp(ate, clampf(t / BOTE_T, 0.0, 1.0)))
	await get_tree().physics_frame
	acertou = _soco.acertou_lume
	_soco.ferindo(false)
	if acertou:
		_soco.pose = "parado"
		if not await _esperar(0.3, g):
			return false
		_soco.descansar_cabeca()
		return true
	# errou: o bico prende na lama, numa raiz ou num no vazio
	_soco.pose = "preso"
	_soco.vulneravel = true
	var fase := estado
	var n := acertos
	var espera := 0.0
	while espera < PRESO and acertos == n and estado == fase:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return false
		espera += get_physics_process_delta_time()
	if estado != fase:
		return false    # a bicada que faltava mudou a luta: quem segue e o _ao_bicar
	_soco.vulneravel = false
	_soco.pose = "parado"
	_soco.descansar_cabeca()
	return true

func _ao_bicar() -> void:
	acertos += 1
	_soco.pose = "parado"
	_soco.descansar_cabeca()
	_progresso(1 if estado == "fase1" else 2, acertos)
	if acertos < ACERTOS:
		return
	acertos = 0
	if estado == "fase1":
		estado = "fase2"
		_progresso(2, 0)
	elif estado == "fase2":
		_final(_gen)

# ---------- fase 2: a mare ----------
func _fase2(g: int) -> void:
	# ele bate as asas e a mare sobe; quem ficar no chao volta a raiz alta
	_soco.pose = "asas"
	_agua.volta = refugio
	_subir_mare()
	if not await _esperar(MARE_SOBE + 0.4, g):
		return
	_soco.pose = "parado"
	while estado == "fase2":
		# anda na agua ate debaixo da Lume
		var t := 0.0
		var pausa := randf_range(PAUSA_FASE2.x, PAUSA_FASE2.y)
		while t < pausa:
			await get_tree().physics_frame
			if not _agora_gen(g):
				return
			var d := get_physics_process_delta_time()
			t += d
			var x := clampf(_player.global_position.x - 420.0 * _soco.olhando, arena_esq + FOLGA_PAREDE, arena_dir - FOLGA_PAREDE)
			_soco.position.x = move_toward(_soco.position.x, x, VEL_NA_AGUA * d)
			_soco.descansar_cabeca()
			_guardar_ninho(d)
		if not await _bote(g):
			return
		if estado != "fase2" or not await _onda(g):
			return

## A mare e o perigo (pedido do Jean, 20/12): a agua recua, ele bate as asas e a onda varre as raizes.
func _onda(g: int) -> bool:
	_soco.pose = "asas"
	var recua := create_tween()
	recua.tween_property(_agua, "position:y", mare_y + 36.0, ONDA_AVISO * 0.7).set_trans(Tween.TRANS_SINE)
	recua.tween_property(_agua, "position:y", mare_y, ONDA_AVISO * 0.5)
	Impacto.tremer(get_viewport(), 3.0, ONDA_AVISO)
	Sons.tocar(self, "gancho", -2.0)
	if not _avisou_onda:
		_avisou_onda = true
		get_tree().call_group("hud", "mostrar_mensagem", "A onda vai cobrir as raízes! Segure {gancho} e fique num nó.")
	var o := preload("res://scripts/objects/onda.gd").new()
	o.altura = -ONDA_TOPO
	o.fundo = piso_y - mare_y
	o.position = Vector2(ninho.x - 420.0, mare_y)
	o.z_index = 2
	o.pegou.connect(func():
		Impacto.faiscas(get_parent(), _player.global_position, Color(0.8, 0.92, 0.95, 0.9), 16, 260.0)
		_player.cair_na_agua(refugio))
	add_child(o)
	Suave.corpo(o)
	_vaga = o
	o.create_tween().tween_property(o, "k", 1.0, ONDA_AVISO).set_trans(Tween.TRANS_SINE)
	if not await _esperar(ONDA_AVISO, g):
		return false
	while o.position.x > arena_esq - 320.0:
		await get_tree().physics_frame
		if not _agora_gen(g):
			return false
		o.position.x -= ONDA_VEL * get_physics_process_delta_time()
		o.k = clampf((o.position.x - arena_esq + 320.0) / 260.0, 0.0, 1.0)
		o.conferir(_player)
	o.queue_free()
	_vaga = null
	_soco.pose = "parado"
	_soco.descansar_cabeca()
	return true

## Durante a mare ele nao deixa a Lume ficar no ninho nem na raiz que leva a ele: o vento das asas a empurra.
func _guardar_ninho(d: float) -> void:
	if _player.is_on_floor() and _player.global_position.x > ninho.x - 560.0:
		_no_ninho_t += d
	else:
		_no_ninho_t = 0.0
	if _no_ninho_t < VENTO_ESPERA:
		return
	_no_ninho_t = 0.0
	_soco.sopro = 0.7
	_player.velocity = Vector2(-900.0, -420.0)
	Impacto.faiscas(get_parent(), _player.global_position + Vector2(40, 0), Color(0.8, 0.88, 0.85, 0.7), 14, 320.0)
	Impacto.tremer(get_viewport(), 3.0, 0.2)
	if not _avisou_ninho:
		_avisou_ninho = true
		get_tree().call_group("hud", "mostrar_mensagem", "Ele não deixa ninguém perto dos ovos.")

func _subir_mare() -> void:
	_agua.position.y = piso_y + 20.0
	create_tween().tween_property(_agua, "position:y", mare_y, MARE_SOBE).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_soco, "position:y", piso_y - BOIA, MARE_SOBE)   # boia: a agua so cobre as pernas

func _baixar_mare(tempo: float) -> void:
	var t := create_tween()
	t.tween_property(_agua, "position:y", piso_y + 20.0, tempo)
	t.tween_callback(func(): _agua.position.y = piso_y + 400.0)

# ---------- final ----------
func _final(g: int) -> void:
	estado = "final"
	_progresso(0, 0)
	_soco.vulneravel = false
	_soco.ferindo(false)
	_baixar_mare(2.0)
	# ele cansa e volta para o ninho
	_soco.pose = "cansado"
	var voo := create_tween()
	voo.tween_property(_soco, "position", ninho, 1.2).set_trans(Tween.TRANS_SINE)
	voo.tween_callback(_no_ninho)
	if not await _esperar(2.2, g):
		return
	_fechar(false)
	get_tree().call_group("hud", "mostrar_mensagem", "Cubra a chama e assobie baixinho {whistle}, perto do ninho.")

func _ao_assobiar() -> void:
	if estado != "final" or _assobiou_perto:
		return
	if _player.global_position.distance_to(ninho) > PERTO_DO_NINHO + 200.0:
		return
	_assobiou_perto = true
	_cena_final(_gen)

func _cena_final(g: int) -> void:
	# a Lume cobre a chama com a asa: a luz fica baixa e nao queima
	_player.cena = true
	_player.cena_x = _player.global_position.x
	_player.cena_textura = _player.TEX_ASSOBIO
	var glow: Sprite2D = _player.glow
	var t := create_tween()
	t.tween_property(glow, "modulate:a", 0.25, 0.6)
	if not await _esperar(1.2, g):
		return
	# ele ve que aquela luz nao queima e baixa o pescoco
	_soco.pose = "dormindo"
	if not await _esperar(1.2, g):
		return
	# a Lume encosta a lamparina nas flores: elas reacendem, e os guaras acordam vermelhos
	create_tween().tween_property(self, "_luz_final", 1.0, 2.5)
	t = create_tween()
	t.tween_property(glow, "modulate:a", 1.0, 0.6)
	if not await _esperar(2.8, g):
		return
	# ele abre o bico para cantar, e nada sai
	_soco.pose = "cantando"
	_soco.olhando = -1.0
	_soco.descansar_cabeca()
	if not await _esperar(1.8, g):
		return
	_soco.pose = "dormindo"
	GameState.data["mangue_curado"] = true
	GameState.save_game()
	_player.cena = false
	_player.cena_textura = null
	estado = "curado"
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	var ilustra := "res://assets/art/cena_final_mangue_placeholder.png"
	if ResourceLoader.exists(ilustra):
		hud.mostrar_lembranca([], load(ilustra))
		await hud.lembranca_fechada
	hud.mostrar_final("Quem calou o mangue?")

## De volta depois da luta: flores acesas, guaras vermelhos, o soco dormindo no ninho.
func _mostrar_curado() -> void:
	estado = "curado"
	_luz_final = 1.0
	_soco.position = ninho
	_soco.pose = "dormindo"
	_no_ninho()

## Deitado, ele fica dentro do ninho: a beira da frente passa por cima dele.
func _no_ninho() -> void:
	if _beira != null:
		_beira.visible = true

func _draw() -> void:
	# ninho e ovos, guaras e flores (provisorio, ate a pintura e a arte dos objetos)
	if not ninho_pintado:
		draw_arc(ninho + Vector2(0, -6), 70.0, 0.1, PI - 0.1, 16, Color(0.35, 0.25, 0.15), 10.0)
		for i in 3:
			draw_circle(ninho + Vector2(-26 + i * 26, -20), 10.0, Color(0.85, 0.8, 0.7))
	# guaras nas copas do fundo: cinzentos dormindo; com a luz, acordam vermelhos um a um
	var nevoa := Color(0.72, 0.84, 0.9)
	for i in _guaras.size():
		var k := clampf(_luz_final * (_guaras.size() + 1) - i, 0.0, 1.0)
		var lado := 1.0 if i % 2 == 0 else -1.0
		draw_set_transform(_guaras[i], 0.0, Vector2(escala_guara * lado, escala_guara))
		if k < 1.0:
			draw_texture(TEX_GUARA_DORME, Vector2(-TEX_GUARA_DORME.get_width() / 2.0, -TEX_GUARA_DORME.get_height()), Color(nevoa, 1.0 - k))
		if k > 0.0:
			draw_texture(TEX_GUARA_VIVO, Vector2(-TEX_GUARA_VIVO.get_width() / 2.0, -TEX_GUARA_VIVO.get_height()), Color(1, 1, 1, k))
		draw_set_transform(Vector2.ZERO)
	# flores: os botoes cinzentos sao da pintura; acesas, a flor aberta entra no lugar do botao
	if _luz_final > 0.0:
		for i in _flores.size():
			var k := clampf(_luz_final * (_flores.size() + 2) / 2.0 - i * 0.5, 0.0, 1.0)
			if k <= 0.0:
				continue
			var pulso := 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.002 + i)
			var raio := 78.0 * pulso * k
			draw_texture_rect(_halo, Rect2(_flores[i] - Vector2(raio, raio), Vector2(raio, raio) * 2.0), false)
			draw_set_transform(_flores[i], 0.0, Vector2(0.62, 0.62) * (0.6 + 0.4 * k))
			draw_texture(TEX_FLOR, Vector2(-TEX_FLOR.get_width() * 0.52, -TEX_FLOR.get_height() * 0.32), Color(1, 1, 1, k))
			draw_set_transform(Vector2.ZERO)
