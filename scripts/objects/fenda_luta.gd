extends Node2D
## Luta da Fenda (mini-chefe, semana 6). Ver docs/02-prototipo.md.
## Um rouxinol pequeno esta preso na Fenda. Quando a Lume bica as raizes para solta-lo,
## o semelhante (rouxinol adulto) desce e enfrenta a Lume. Curar, nao destruir.
## Fase 1: ondas de notas do canto apagam luz; quando ele cansa, 3 bicadas.
## Fase 2: contracanto. Ele canta N notas no ritmo e a Lume repete com o Assobio (3 afinacoes).
## Final: o Assobio solta a presa e a Lume explica por gestos, no proprio jogo (sem texto).
## O canto da presa NAO volta nesta luta. Morrer reinicia a luta do zero.

signal resposta_terminou(acertou: bool)

# presa e dormindo animados: quadros tirados de videos do Gemini (assets/art/rouxinol/<nome>_NN_placeholder.png).
# Sem quadros (a presa ainda nao tem video), fica o desenho parado.
const QUADROS_FPS := 12.0
const TEX_PRESO := preload("res://assets/art/rouxinol_preso_placeholder.png")
const TEX_SOLTO := preload("res://assets/art/rouxinol_preso_solto_placeholder.png")
# a ponta da asa da presa solta e uma peca a parte (tools/rouxinol_asa.py): gira no ombro para bater de verdade
const TEX_ASA := preload("res://assets/art/rouxinol_preso_solto_asa_placeholder.png")
const ASA_OMBRO := Vector2(5.0, -64.0)      # ombro, em px da arte, a partir dos pes
const ASA_PIVO := Vector2(-4.0, -19.0)      # o mesmo ponto dentro da peca da asa
const TEX_NOTA := preload("res://assets/art/nota_canto_placeholder.png")
const TEX_RAIZES := preload("res://assets/art/raizes_penduradas_placeholder.png")
const BARREIRA_LARGURA := 48.0
const BARREIRA_ALTURA := 300.0   # mais alta que o pulo
const TEX_CENA_FINAL := preload("res://assets/art/cena_final_fenda_placeholder.png")
const VIDEO_BOITATA: VideoStream = preload("res://assets/video/flashback_boitata_placeholder.ogv")
const TEX_POLEIRO_RAIZ := preload("res://assets/art/poleiro_raiz_placeholder.png")
const TEX_POLEIRO_GALHO := preload("res://assets/art/poleiro_alto_placeholder.png")
const TEX_ICONE_BICO := preload("res://assets/art/btn_attack.png")
const PRESA_SCRIPT := preload("res://scripts/objects/presa_fenda.gd")
const ESCALA_PRESA := 1.45       # ~140 px de altura
const CHEFE_SCRIPT := preload("res://scripts/enemies/rouxinol_chefe.gd")
const NOTA_SCRIPT := preload("res://scripts/objects/nota_canto.gd")

# posicoes (vindas de data/raizes_layout.json, chave "fenda")
var presa_pos := Vector2(15200, 980)
var chefe_pos := Vector2(14980, 980)
var arena_esq := 13440.0
var arena_dir := 15360.0
var piso_y := 980.0
var poleiros := {}       # "raiz", "chao", "galho" -> posicao dos pes dele

# guarda: ele fica entre a Lume e a presa
const ALERTA_PRESA := 340.0     # Lume a menos disso da presa: ele salta para bloquear
const RECARGA_BLOQUEIO := 1.0

# fase 1
const NOTA_VEL := 380.0
const ONDAS_POR_CICLO := 3
const NOTAS_POR_ONDA := 3
const INTERVALO_NOTA := 0.85
const AVISO_NOTA := 0.4          # pose antes de cada nota (dentro do intervalo)
const TEMPO_CANSADO := 3.0
const BICADAS := 3
const ALTURA_BAIXA := 30.0      # acima do piso: pular por cima
const ALTURA_ALTA := 42.0       # acima do piso: na altura da cabeca (Jean, 19/12): esquivar ou pular na hora
# fase 2 (BATIDA - TOLERANCIA >= RECARGA_CONTRACANTO)
const BATIDA := 1.0
const TOLERANCIA := 0.3
const ESPERA_RESPOSTA := 4.0     # a primeira afinacao nao tem limite
const RECARGA_CONTRACANTO := 0.5
const SEQUENCIAS := [1, 2, 3]
const TONS := [1.0, 1.25, 1.5]   # altura de cada nota; o Assobio responde igual
const SOM_NOTA: AudioStream = preload("res://assets/audio/assobio_placeholder.wav")
const SOM_BATIDAS: AudioStream = preload("res://assets/audio/batidas_placeholder.wav")   # a presa se debatendo, sem canto

var estado := "espera"   # espera | chegada | fase1 | cansado | fase2 | fase2_vez | final | curado
var acertos := 0
var afinacao := 0

var _gen := 0            # cada (re)inicio invalida as esperas antigas
var _player: Node2D
var _chefe: StaticBody2D
var _presa: Sprite2D
var _asa_presa: Sprite2D
var _bate_asa := false
var _fase_asa := 0.0
var _presa_presa := true      # enquanto presa nas raizes, anima os quadros de "preso"
var _quadros_preso: Array[Texture2D] = []
var _quadros_dormindo: Array[Texture2D] = []
var _dormindo: Sprite2D
var _t_anim := 0.0
var _alvo_presa: StaticBody2D
var _pedra: StaticBody2D
var _batidas: AudioStreamPlayer2D
var _icone: Sprite2D
var _barreira: StaticBody2D
var _luzes: Array[Polygon2D] = []
var _vagas: Array[Sprite2D] = []
var _som_nota: AudioStreamPlayer
var _resp_n := 0
var _resp_alvo := 0
var _resp_inicio := 0.0
var _resp_ultima := 0.0
var _rearmar_em := 0.0
var _relogio := 0.0          # segundos de jogo rodando (para na pausa)
var _bicado := false
var _bloqueio_em := 0.0

func _ready() -> void:
	add_to_group("fenda_luta")
	_presa = Sprite2D.new()
	_presa.centered = false
	_presa.position = presa_pos
	add_child(_presa)
	_quadros_preso = _carregar_quadros("preso", TEX_PRESO)
	_quadros_dormindo = _carregar_quadros("dormindo", null)
	_textura_pes(_presa, _quadros_preso[0])
	_presa.scale = Vector2.ONE * ESCALA_PRESA
	_asa_presa = Sprite2D.new()
	_asa_presa.texture = TEX_ASA
	_asa_presa.centered = false
	_asa_presa.offset = ASA_PIVO
	_asa_presa.position = ASA_OMBRO
	_asa_presa.visible = false
	_presa.add_child(_asa_presa)
	_alvo_presa = PRESA_SCRIPT.new()
	_alvo_presa.position = presa_pos
	add_child(_alvo_presa)
	_alvo_presa.bicada.connect(_ao_bicar_presa)
	_montar_pedra_da_presa()
	# icone do botao de bicar, em vez de texto, quando a Lume chega perto
	_icone = Sprite2D.new()
	_icone.texture = TEX_ICONE_BICO
	_icone.scale = Vector2.ONE * (56.0 / TEX_ICONE_BICO.get_width())
	_icone.position = presa_pos + Vector2(0, -200)
	_icone.z_index = 3
	_icone.visible = false
	add_child(_icone)
	_montar_poleiros()
	_som_nota = AudioStreamPlayer.new()
	_som_nota.stream = SOM_NOTA
	_som_nota.bus = "Efeitos"
	add_child(_som_nota)
	_chefe = CHEFE_SCRIPT.new()
	_chefe.position = chefe_pos
	_chefe.visible = false
	add_child(_chefe)
	_chefe.golpeado.connect(_ao_golpear)
	for i in range(3):
		var l := _circulo(9.0, Color(0.35, 0.35, 0.4, 0.8))
		l.position = Vector2((i - 1) * 30.0, -300.0)
		_chefe.add_child(l)
		l.visible = false
		_luzes.append(l)
	if GameState.data.get("fenda_curada", false):
		_mostrar_curado()
	else:
		_montar_batidas()

## Da descida da sala 7 ja se ouve raiz, madeira e pedra batendo: e a presa tentando se soltar.
func _montar_batidas() -> void:
	_batidas = AudioStreamPlayer2D.new()
	_batidas.stream = SOM_BATIDAS
	_batidas.bus = "Efeitos"
	_batidas.position = presa_pos + Vector2(0, -80)
	_batidas.max_distance = 3000.0
	_batidas.attenuation = 0.8
	_batidas.volume_db = -3.0
	_batidas.finished.connect(func():
		if _batidas != null and estado == "espera":
			get_tree().create_timer(randf_range(0.6, 2.0), false).timeout.connect(func():
				if _batidas != null and estado == "espera":
					_batidas.play()))
	add_child(_batidas)
	_batidas.play()

func _calar_batidas() -> void:
	if _batidas != null:
		_batidas.stop()
		_batidas.queue_free()
		_batidas = null

func _physics_process(delta: float) -> void:
	_relogio += delta
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player.morreu.connect(_ao_morrer)
		_player.assobiou.connect(_ao_assobiar)
	var agora := _agora()
	_icone.visible = estado == "espera" and _player.global_position.distance_to(presa_pos) < 380.0
	match estado:
		"fase2_vez":
			if _resp_n == 0 and afinacao > 0 and agora - _resp_inicio > ESPERA_RESPOSTA:
				_fim_resposta(false)
			elif _resp_n > 0 and agora - _resp_ultima > BATIDA + TOLERANCIA:
				_fim_resposta(false)
	if _chefe.visible and estado != "curado" and estado != "final":
		_chefe.olhar_para(_player.global_position.x)
	if estado == "fase1":
		_bloquear_presa()
	# durante a luta o corpo dele e solido; ao pousar, fica entre a Lume e a presa
	if _chefe.visible and estado in ["chegada", "fase1", "cansado", "fase2", "fase2_vez"]:
		var pousando: bool = estado == "chegada" or _chefe.saltando
		_chefe.afastar(_player, delta, -1.0 if pousando else 0.0)
	# vagas do contracanto: voam do bico dele ate em cima da Lume e a acompanham
	for i in range(_vagas.size()):
		var vaga := _vagas[i]
		var lugar := _player.global_position + Vector2((i - (_resp_alvo - 1) / 2.0) * 60.0, -140.0)
		vaga.global_position = (vaga.get_meta("de") as Vector2).lerp(lugar, vaga.get_meta("t"))

# ---------- inicio e reinicio ----------
func _iniciar() -> void:
	_calar_batidas()
	_gen += 1
	var g := _gen
	estado = "chegada"
	acertos = 0
	afinacao = 0
	_chefe.vulneravel = false
	# as raizes estalam, a presa pia sem som e um grito responde de longe
	_estalar_raizes(6)
	var treme := create_tween().set_loops(5)
	treme.tween_property(_presa, "position:x", presa_pos.x + 6.0, 0.05)
	treme.tween_property(_presa, "position:x", presa_pos.x - 6.0, 0.05)
	treme.finished.connect(func(): _presa.position.x = presa_pos.x)
	if not await _esperar(0.7, g):
		return
	_som_nota.pitch_scale = 0.6
	_som_nota.play()
	if not await _esperar(0.5, g):
		return
	_chefe.visible = true
	_chefe.position = Vector2(arena_dir - 80.0, -120.0)
	# mergulha e pousa entre a Lume e a presa, de asas abertas
	_chefe.saltar(chefe_pos, "ameaca", 1.4, 0.0)
	if not await _esperar(1.5, g):
		return
	_fechar_sala(true)   # so agora as raizes fecham a saida
	if not await _esperar(0.7, g):
		return
	_fase1(g)

## Penas no topo da tela: mostram que a luta e cansar e afinar, nao tirar vida.
func _progresso(fase: int, feitos: int) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("luta_progresso"):
		hud.luta_progresso(fase, feitos)

func _ao_bicar_presa() -> void:
	if estado == "espera" and _agora() >= _rearmar_em:
		_iniciar()

func _ao_morrer() -> void:
	if estado == "espera" or estado == "final" or estado == "curado":
		return
	_gen += 1
	estado = "espera"
	_progresso(0, 0)
	_rearmar_em = _agora() + 2.0
	_limpar_notas()
	_limpar_vagas()
	_modo_contracanto(false)
	_fechar_sala(false)
	_chefe.parar_salto()
	_chefe.vulneravel = false
	_chefe.visible = false
	for l in _luzes:
		l.visible = false
	if _batidas == null:
		_montar_batidas()

# ---------- fase 1 ----------
func _fase1(g: int) -> void:
	estado = "fase1"
	_progresso(1, 0)
	while true:
		for o in range(ONDAS_POR_CICLO):
			# cada onda sai de um poleiro diferente
			_chefe.saltar(_outro_poleiro())
			if not await _pousar(g):
				return
			if not await _onda(g):
				return
			if not await _esperar(0.9, g):
				return
		# cansado: desce ao chao, ao alcance do bico
		estado = "cansado"
		var chao: Vector2 = poleiros["chao"]
		if _player.global_position.x > chao.x - 140.0:
			chao = _ponto_de_bloqueio()
		_chefe.saltar(chao, "cansado")
		if not await _pousar(g):
			return
		_bicado = false
		_chefe.vulneravel = true
		var fim := TEMPO_CANSADO
		while fim > 0.0 and not _bicado:
			if not await _esperar(0.05, g):
				return
			fim -= 0.05
		_chefe.vulneravel = false
		estado = "fase1"
		if _bicado:
			# a bicada o faz recuar para um poleiro
			_chefe.saltar(_outro_poleiro())
			if not await _pousar(g):
				return
		else:
			_chefe.pose("idle")
		if not await _esperar(0.6, g):
			return

func _pousar(g: int) -> bool:
	while _chefe.saltando:
		if not await _esperar(0.05, g):
			return false
	return g == _gen

func _outro_poleiro() -> Vector2:
	var livres: Array[Vector2] = []
	var p := _player.global_position
	for pos: Vector2 in poleiros.values():
		# nao repete o atual nem pousa em cima da Lume
		var em_cima: bool = pos.y >= piso_y and absf(pos.x - p.x) < 220.0
		if pos.distance_to(_chefe.position) > 60.0 and not em_cima:
			livres.append(pos)
	return livres.pick_random() if not livres.is_empty() else poleiros["galho"]

func _ponto_de_bloqueio() -> Vector2:
	var x := clampf(_player.global_position.x + 230.0, poleiros["chao"].x, presa_pos.x - 170.0)
	return Vector2(x, piso_y)

func _bloquear_presa() -> void:
	# a Lume corre para a presa: ele salta para o meio
	var x := _player.global_position.x
	if _chefe.saltando or x < presa_pos.x - ALERTA_PRESA or _agora() < _bloqueio_em:
		return
	var ja_no_meio := is_equal_approx(_chefe.position.y, piso_y) and _chefe.position.x > x
	if ja_no_meio:
		return
	_bloqueio_em = _agora() + RECARGA_BLOQUEIO
	_chefe.saltar(_ponto_de_bloqueio())

func _onda(g: int) -> bool:
	var padrao := [randi() % 2, randi() % 2, randi() % 2]
	for alta in padrao:
		if not await _pousar(g):
			return false
		# aviso: peito baixo = nota rasteira (pule); cabeca erguida = nota alta (fique)
		_chefe.pose("canto" if alta == 1 else "carga_baixa")
		if not await _esperar(AVISO_NOTA, g) or not await _pousar(g):
			return false
		_soltar_nota(alta == 1)
		if not await _esperar(INTERVALO_NOTA - AVISO_NOTA, g):
			return false
	_chefe.pose("idle")
	return true

func _soltar_nota(alta: bool) -> void:
	var dir := -1.0 if _player.global_position.x < _chefe.global_position.x else 1.0
	var n: Area2D = NOTA_SCRIPT.new()
	n.direcao = dir
	n.velocidade = NOTA_VEL
	n.alta = alta
	n.limite_esq = arena_esq
	n.limite_dir = arena_dir
	# sai do bico e desce ate a altura dela
	n.altura = piso_y - (ALTURA_ALTA if alta else ALTURA_BAIXA)
	n.position = Vector2(_chefe.global_position.x + dir * 110.0, minf(_chefe.boca().y, n.altura))
	if is_equal_approx(_chefe.position.y, piso_y):
		n.position.y = n.altura
	add_child(n)

func _ao_golpear() -> void:
	if estado != "cansado":
		return
	acertos += 1
	_progresso(1, acertos)
	_bicado = true
	_chefe.vulneravel = false
	if acertos >= BICADAS:
		_gen += 1
		_chefe.vulneravel = false
		_fase2(_gen)

# ---------- fase 2: contracanto ----------
func _fase2(g: int) -> void:
	estado = "fase2"
	_progresso(2, 0)
	_limpar_notas()
	# vai para o galho alto, ao lado da presa
	_chefe.saltar(poleiros["galho"], "ouvindo")
	for l in _luzes:
		l.visible = true
	if not await _pousar(g):
		return
	if not await _esperar(1.0, g):
		return
	_modo_contracanto(true)
	while afinacao < SEQUENCIAS.size():
		var n: int = SEQUENCIAS[afinacao]
		# ele canta n notas no ritmo
		estado = "fase2"
		_chefe.pose("canto")
		_limpar_vagas()
		_resp_alvo = n
		for i in range(n):
			_enviar_vaga(i)
			if not await _esperar(BATIDA, g):
				return
		# a vez da Lume
		_chefe.pose("ouvindo")
		_resp_n = 0
		_player.afinar(TONS[0])
		_resp_inicio = _agora()
		estado = "fase2_vez"
		var acertou: bool = await resposta_terminou
		if g != _gen:
			return
		if not await _esperar(0.5, g):
			return
		_limpar_vagas()
		if acertou:
			_luzes[afinacao].color = Color(1.0, 0.85, 0.45)
			afinacao += 1
			_progresso(2, afinacao)
			_player.afinar()
			if not await _esperar(0.8, g):
				return
		else:
			# errou o ritmo: o canto volta a machucar e a afinacao se repete
			estado = "fase2"
			if not await _onda(g):
				return
			if not await _esperar(1.0, g):
				return
	_final(g)

func _ao_assobiar() -> void:
	if estado != "fase2_vez":
		return
	var agora := _agora()
	if _resp_n > 0 and absf(agora - _resp_ultima - BATIDA) > TOLERANCIA:
		_fim_resposta(false)
		return
	_resp_ultima = agora
	if _resp_n < _vagas.size():
		_vagas[_resp_n].modulate = Color(0.7, 1.8, 1.0)
	_chefe.inclinar()
	_nota_ritmo(_player.global_position + Vector2(0, -60), Color(0.65, 1.0, 0.75))
	_resp_n += 1
	if _resp_n < _resp_alvo:
		_player.afinar(TONS[_resp_n])
	if _resp_n >= _resp_alvo:
		_fim_resposta(true)

func _fim_resposta(acertou: bool) -> void:
	if estado != "fase2_vez":
		return
	estado = "fase2"
	if not acertou:
		for v in _vagas:
			v.modulate = Color(1.8, 0.45, 0.45)
	resposta_terminou.emit(acertou)

# ---------- final ----------
func _final(g: int) -> void:
	estado = "final"
	_progresso(0, 0)
	_limpar_notas()
	_modo_contracanto(false)
	GameState.data["fenda_curada"] = true
	GameState.save_game()
	# daqui em diante a Lume so assiste e gesticula
	var chao: float = poleiros["chao"].x
	_player.cena = true
	_player.cena_textura = null
	_player.cena_x = chao - 260.0
	# o terceiro Assobio solta as raizes
	_alvo_presa.collision_layer = 0
	_pedra.collision_layer = 0
	_estalar_raizes(14)
	var t := create_tween()
	t.tween_property(_presa, "modulate", Color(1.8, 1.8, 1.6), 0.4)
	t.tween_callback(func():
		_presa_presa = false
		_textura_pes(_presa, TEX_SOLTO))
	t.tween_property(_presa, "modulate", Color.WHITE, 0.5)
	_chefe.saltar(poleiros["chao"], "ouvindo")
	if not await _esperar(1.0, g):
		return
	# a presa agacha, decola das raizes, voa em arco ate o semelhante e pousa com dois saltinhos
	_chefe.olhar_para(presa_pos.x)
	_voar_presa(presa_pos, Vector2(chao + 170.0, piso_y))
	if not await _esperar(2.1, g):
		return
	# gesto 1: a Lume ergue a lamparina
	_chefe.olhar_para(_player.global_position.x)
	_player.cena_textura = _player.TEX_ASSOBIO
	if not await _esperar(1.2, g):
		return
	# gesto 2: uma nota que sobrou passa, e a chama encolhe
	var sobra := Sprite2D.new()
	sobra.texture = TEX_NOTA
	sobra.z_index = 3
	sobra.position = Vector2(arena_esq + 60.0, piso_y - 190.0)
	add_child(sobra)
	var voo := create_tween()
	voo.tween_property(sobra, "position", _player.global_position + Vector2(40, -20), 1.4)
	voo.tween_property(sobra, "modulate:a", 0.0, 0.3)
	voo.tween_callback(sobra.queue_free)
	if not await _esperar(1.4, g):
		return
	_player.light = 1
	_player.light_changed.emit(1, _player.max_light)
	_player._anel_apagando()
	if not await _esperar(1.4, g):
		return
	# o semelhante entende: olha a chama e baixa as asas
	_chefe.inclinar()
	if not await _esperar(0.6, g):
		return
	# ele fica esperando o canto voltar: atento, nao esgotado (docs: o semelhante FICA)
	_chefe.pose("ouvindo")
	if not await _esperar(1.8, g):
		return
	_player.restaurar_luz()
	_player.cena = false
	_player.cena_textura = null
	_fechar_sala(false)
	estado = "curado"
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	# a lembranca de quem roubou o canto, e entao a ilustracao e a pergunta
	hud.mostrar_lembranca([], null, VIDEO_BOITATA)
	await hud.lembranca_fechada
	hud.mostrar_lembranca([], TEX_CENA_FINAL)
	await hud.lembranca_fechada
	hud.mostrar_final()

## De volta a sala depois da luta: os dois dormem no galho alto.
func _mostrar_curado() -> void:
	_calar_batidas()
	estado = "curado"
	_presa.visible = false
	_alvo_presa.collision_layer = 0
	_pedra.collision_layer = 0
	_chefe.collision_layer = 0
	if GameState.data.get("final_feito", false):   # foram para casa
		return
	# canto de baixo a direita fica fixo no galho; os quadros variam de tamanho por dentro
	_dormindo = Sprite2D.new()
	_dormindo.centered = false
	_dormindo.position = Vector2(arena_dir - 10.0, poleiros["galho"].y + 12.0)
	add_child(_dormindo)
	_quadro_dormindo(_quadros_dormindo[0])
	if GameState.data.get("bolha_canto", false):   # a Lume trouxe o canto de volta (docs/15)
		var fim := Node2D.new()
		fim.name = "FendaFinal"
		fim.set_script(preload("res://scripts/objects/fenda_final.gd"))
		fim.luta = self
		add_child(fim)

## Voo da presa solta: agacha, bate as asas, sobe e desce num arco (nariz acompanha a trajetoria),
## cada batida balanca o corpo, e pousa freando e dois saltinhos de passaro.
func _voar_presa(de: Vector2, para: Vector2) -> void:
	var lado := signf(de.x - para.x)          # +1: voa para a esquerda (a arte olha para la)
	_asa_presa.visible = true
	var t := create_tween()
	# agacha
	t.tween_property(_presa, "scale", Vector2(1.08, 0.86) * ESCALA_PRESA, 0.16)
	t.tween_callback(func(): _bate_asa = true)
	# decolagem e voo
	t.tween_method(_quadro_voo_presa.bind(de, para, lado), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# freia com as asas abertas, o corpo endireita
	t.tween_property(_presa, "rotation", deg_to_rad(-14.0) * lado, 0.12)
	t.tween_property(_presa, "scale", Vector2(0.92, 1.1) * ESCALA_PRESA, 0.08)
	t.tween_callback(func(): _bate_asa = false)
	t.tween_property(_presa, "rotation", 0.0, 0.1)
	t.tween_property(_presa, "scale", Vector2(1.1, 0.84) * ESCALA_PRESA, 0.07)
	t.tween_property(_presa, "scale", Vector2.ONE * ESCALA_PRESA, 0.1)
	# dois saltinhos curtos
	for _i in 2:
		t.tween_property(_presa, "position:y", para.y - 16.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(_presa, "position:y", para.y, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.12)

func _quadro_voo_presa(k: float, de: Vector2, para: Vector2, lado: float) -> void:
	var p := de.lerp(para, k)
	p.y -= sin(k * PI) * 120.0 + sin(k * PI * 9.0) * 5.0 * sin(k * PI)    # arco + sobe e desce a cada batida
	_presa.position = p
	_presa.rotation = deg_to_rad(26.0 * cos(k * PI)) * lado               # nariz sobe, depois desce
	var esticar := 1.0 + 0.05 * sin(k * PI * 9.0)
	_presa.scale = Vector2(1.0 / esticar, esticar) * ESCALA_PRESA

# ---------- utilitarios ----------
## A pedra onde a presa esta e solida: a Lume para nela em vez de passar por tras.
func _montar_pedra_da_presa() -> void:
	_pedra = StaticBody2D.new()
	_pedra.collision_layer = 1
	_pedra.collision_mask = 0
	var esq := presa_pos.x - 55.0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(arena_dir - esq, 130.0)
	cs.shape = r
	cs.position = Vector2(esq + r.size.x / 2.0, presa_pos.y - 65.0)
	_pedra.add_child(cs)
	add_child(_pedra)

func _montar_poleiros() -> void:
	var raiz := Sprite2D.new()
	raiz.texture = TEX_POLEIRO_RAIZ
	raiz.centered = false
	# os pes entram no chao (atras da borda) e o topo, onde ele pousa, fica onde estava
	var h := float(TEX_POLEIRO_RAIZ.get_height())
	var enterra := h * 0.25
	raiz.scale = Vector2.ONE * (h + enterra) / h
	raiz.z_index = -1
	raiz.position = Vector2(poleiros["raiz"].x - TEX_POLEIRO_RAIZ.get_width() * raiz.scale.x / 2.0, piso_y - h)
	add_child(raiz)
	# o galho sai da parede da Fenda, a direita
	var galho := Sprite2D.new()
	galho.texture = TEX_POLEIRO_GALHO
	galho.centered = false
	galho.flip_h = true
	galho.scale = Vector2(1.4, 1.4)
	galho.position = Vector2(arena_dir - TEX_POLEIRO_GALHO.get_width() * 1.4, poleiros["galho"].y - 103.0)   # superficie do galho nos pes dele
	add_child(galho)

## Relogio da luta: so anda com o jogo rodando. Com o relogio real, pausar na
## vez da Lume (ou o celular pausar sozinho ao sair do app) contava como erro
## de ritmo ao voltar.
func _agora() -> float:
	return _relogio

func _esperar(seg: float, g: int) -> bool:
	# timer que respeita a pausa do jogo
	await get_tree().create_timer(seg, false).timeout
	return g == _gen and is_inside_tree()

func _textura_pes(s: Sprite2D, tex: Texture2D) -> void:
	s.texture = tex
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())

func _quadro_dormindo(tex: Texture2D) -> void:
	_dormindo.texture = tex
	_dormindo.offset = Vector2(-tex.get_width(), -tex.get_height())

func _carregar_quadros(nome: String, sem_video: Texture2D) -> Array[Texture2D]:
	var lista: Array[Texture2D] = []
	var i := 1
	while ResourceLoader.exists("res://assets/art/rouxinol/%s_%02d_placeholder.png" % [nome, i]):
		lista.append(load("res://assets/art/rouxinol/%s_%02d_placeholder.png" % [nome, i]))
		i += 1
	if lista.is_empty() and sem_video != null:
		lista.append(sem_video)
	return lista

## Presa e dormindo: um ciclo que fecha em si mesmo, no lugar do desenho parado.
func _process(delta: float) -> void:
	_t_anim += delta
	var q := int(_t_anim * QUADROS_FPS)
	if _presa_presa and _presa.visible:
		_textura_pes(_presa, _quadros_preso[q % _quadros_preso.size()])
	if _asa_presa.visible:
		# batida: sobe rapido, desce um pouco mais devagar; parada, a asa repousa fechada
		if _bate_asa:
			_fase_asa += delta * 52.0
			_asa_presa.rotation = deg_to_rad(-12.0 - 38.0 * sin(_fase_asa) + 12.0 * sin(_fase_asa * 2.0))
		else:
			_asa_presa.rotation = lerp_angle(_asa_presa.rotation, 0.0, minf(delta * 14.0, 1.0))
	if _dormindo != null:
		_quadro_dormindo(_quadros_dormindo[q % _quadros_dormindo.size()])

## Lascas de raiz voando (placeholder em codigo).
func _estalar_raizes(qtd: int) -> void:
	for i in range(qtd):
		var l := Polygon2D.new()
		l.polygon = PackedVector2Array([Vector2(-10, -2), Vector2(10, -3), Vector2(8, 3), Vector2(-9, 2)])
		l.color = Color(0.45, 0.32, 0.22)
		l.position = presa_pos + Vector2(randf_range(-50, 50), randf_range(-110, -20))
		l.z_index = 2
		add_child(l)
		var t := l.create_tween()
		t.tween_property(l, "position", l.position + Vector2(randf_range(-90, 90), randf_range(30, 120)), 0.6).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(l, "rotation", randf_range(-5, 5), 0.6)
		t.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
		t.tween_callback(l.queue_free)

func _circulo(raio: float, cor: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a), sin(a)) * raio)
	p.polygon = pts
	p.color = cor
	return p

func _nota_ritmo(pos: Vector2, cor: Color) -> void:
	# nota visual (sem dano): sobe e some
	var s := Sprite2D.new()
	s.texture = TEX_NOTA
	s.scale = Vector2(0.5, 0.5)
	s.modulate = cor
	s.global_position = pos
	add_child(s)
	var t := create_tween()
	t.tween_property(s, "position:y", pos.y - 70.0, 0.8)
	t.parallel().tween_property(s, "modulate:a", 0.0, 0.8)
	t.tween_callback(s.queue_free)

## Uma nota dele (com o seu tom) voa ate a Lume e vira uma vaga a preencher.
func _enviar_vaga(i: int) -> void:
	var v := Sprite2D.new()
	v.texture = TEX_NOTA
	v.scale = Vector2(0.65, 0.65)
	v.modulate = Color(0.75, 0.7, 0.9, 0.85)
	v.z_index = 2
	v.set_meta("de", _chefe.boca())
	v.set_meta("t", 0.0)
	v.global_position = _chefe.boca()
	add_child(v)
	_vagas.append(v)
	v.create_tween().tween_method(func(t: float): v.set_meta("t", t), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_som_nota.pitch_scale = TONS[i]
	_som_nota.play()

func _modo_contracanto(ligado: bool) -> void:
	_player.whistle_recarga = RECARGA_CONTRACANTO if ligado else _player.WHISTLE_CD
	_player.afinar()

func _limpar_vagas() -> void:
	for v in _vagas:
		v.queue_free()
	_vagas.clear()

func _limpar_notas() -> void:
	for n in get_tree().get_nodes_in_group("notas_canto"):
		n.queue_free()

func _fechar_sala(fechar: bool) -> void:
	if _barreira != null:
		_recolher_raizes(_barreira)
		_barreira = null
	if not fechar:
		get_parent().soltar_camera()
		return
	get_parent().travar_camera(arena_esq)
	# raizes brotam do chao e fecham a passagem da esquerda durante a luta
	_barreira = StaticBody2D.new()
	_barreira.collision_layer = 1
	_barreira.collision_mask = 0
	_barreira.position = Vector2(arena_esq, piso_y)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(BARREIRA_LARGURA, BARREIRA_ALTURA)
	cs.shape = r
	cs.position = Vector2(BARREIRA_LARGURA / 2.0, -BARREIRA_ALTURA / 2.0)
	_barreira.add_child(cs)
	var escala := (BARREIRA_ALTURA + 30.0) / TEX_RAIZES.get_height()
	for i in 3:
		var s := Sprite2D.new()
		s.texture = TEX_RAIZES
		s.flip_v = true            # as raizes penduradas, de cabeca para baixo: crescem do chao
		s.flip_h = i == 1
		s.centered = false
		s.offset = Vector2(-TEX_RAIZES.get_width() / 2.0, -TEX_RAIZES.get_height())
		s.position = Vector2(BARREIRA_LARGURA / 2.0 + (i - 1) * 34.0, 24.0)   # base atras da borda do chao
		s.z_index = -1
		var alvo := escala * (1.0 - absf(i - 1) * 0.15)
		s.scale = Vector2(alvo, 0.0)
		_barreira.add_child(s)
		var t := s.create_tween()
		t.tween_interval(i * 0.08)
		t.tween_property(s, "scale:y", alvo, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# depois balancam de leve, vivas
		var lado := 1.0 if i % 2 == 0 else -1.0
		var balanco := s.create_tween().set_loops()
		balanco.tween_property(s, "rotation", 0.035 * lado, 1.4 + i * 0.3).set_trans(Tween.TRANS_SINE)
		balanco.tween_property(s, "rotation", -0.035 * lado, 1.4 + i * 0.3).set_trans(Tween.TRANS_SINE)
	add_child(_barreira)
	_estalar_raizes(4)

## A passagem abre na hora; o desenho volta para dentro da terra.
func _recolher_raizes(barreira: StaticBody2D) -> void:
	barreira.collision_layer = 0
	var t := barreira.create_tween().set_parallel()
	for s in barreira.get_children():
		if s is Sprite2D:
			t.tween_property(s, "scale:y", 0.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(barreira.queue_free)
