extends CanvasLayer
## HUD: luz da lamparina, nome da sala, mensagens, controles de toque,
## pausa (continuar, registro, mapa, sair) e a tela final.

const Dados = preload("res://scripts/systems/dados.gd")
const PENA := preload("res://assets/art/pena_placeholder.png")
const PENA_DOURADA := preload("res://assets/art/pena_dourada_placeholder.png")
const APAGADA := Color(0.75, 0.75, 0.85, 0.45)   # pena que ainda falta: visivel, mas sem brilho

signal lembranca_fechada
signal creditos_fechados

var _chamas: Array[TextureRect] = []
var _msg: RichTextLabel
var _sala: Label
var _banner: Label
var _banner_tween: Tween = null
var _lembranca: Control = null
var _lembranca_ms := 0
var _toque: Control
var _pausa: Control
var _pausa_lista: RichTextLabel
var _pausa_titulo: Label
var _pausa_btn: Button
var _mapa: Control
var _so_mapa: Array = []          # controles que so aparecem com o mapa aberto
var _so_registro: Array = []
var _final: Control
var _creditos: Control
var _creditos_ms := 0
var _final_img: TextureRect
var _final_pergunta: Label
var _usando_toque := false
var _na_porta := false
var _no_cipo := false
var _na_agua := false
var direcional: Control
var _caixa_luz: Control
const QUADRO_S := 2.6             # s de cada quadro de uma lembranca em quadros
var _pulso_chama: Tween
var _luta: HBoxContainer = null
var _luta_legenda: Label
var _luta_marcas: Array[TextureRect] = []
var _luta_fase := 0
var _margem := Vector3.ZERO   # esquerda, topo, direita: recorte de camera e cantos

func _ready() -> void:
	add_to_group("hud")
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(_posicionar_toque)
	get_viewport().size_changed.connect(_aplicar_area_segura)
	_montar_luz()
	_montar_labels()
	_montar_toque()
	_montar_pausa()
	_montar_final()
	_aplicar_area_segura()
	_mostrar_toque(DisplayServer.is_touchscreen_available())

func _unhandled_input(event: InputEvent) -> void:
	if _lembranca != null and Time.get_ticks_msec() - _lembranca_ms > 1200:
		if event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("whistle") or event.is_action_pressed("pause"):
			_fechar_lembranca()
			get_viewport().set_input_as_handled()
			return
	if _creditos != null:
		if Time.get_ticks_msec() - _creditos_ms > 1000 and (event.is_action_pressed("jump") or event.is_action_pressed("attack") or event.is_action_pressed("pause")):
			fechar_creditos()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed:
		if not _usando_toque:
			_mostrar_toque(true)
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		if _usando_toque and not DisplayServer.is_touchscreen_available():
			_mostrar_toque(false)
	# com uma lembranca na tela a pausa nao abre: a lembranca fecha sozinha e
	# despausaria o jogo com o menu ainda aberto
	if event.is_action_pressed("mapa") and not _final.visible and _lembranca == null:
		if _pausa.visible and not _mapa.visible:
			_pausa_mapa()
		else:
			_alternar_pausa()
			if _pausa.visible:
				_pausa_mapa()
	if event.is_action_pressed("pause") and not _final.visible and _lembranca == null:
		_alternar_pausa()

## "Voltar" do Android: fecha a lembranca, abre ou fecha a pausa; nunca fecha o jogo direto.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		# saiu do app: volta na pausa (menu, lembranca e final ja param o jogo)
		if _pausa != null and not get_tree().paused:
			_alternar_pausa()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _creditos != null:
			fechar_creditos()
		elif _lembranca != null:
			_fechar_lembranca()
		elif _final.visible:
			_pausa_sair()
		else:
			_alternar_pausa()

## Afasta a luz, o nome da sala e os botoes do recorte da camera do celular.
func _aplicar_area_segura() -> void:
	_margem = Vector3.ZERO
	if OS.has_feature("mobile"):   # no computador a "area segura" desconta a barra de tarefas
		var janela := Vector2(DisplayServer.window_get_size())
		var segura := Rect2(DisplayServer.get_display_safe_area())
		var escala := get_viewport().get_visible_rect().size.x / janela.x
		_margem = Vector3(maxf(0.0, segura.position.x), maxf(0.0, segura.position.y),
			maxf(0.0, janela.x - segura.end.x)) * escala
	_caixa_luz.position = Vector2(48.0 + _margem.x, 36.0 + _margem.y)
	_sala.position = Vector2(48.0 + _margem.x, 100.0 + _margem.y)
	_posicionar_toque()

func _mostrar_toque(mostrar: bool) -> void:
	_usando_toque = mostrar
	_toque.visible = mostrar
	get_tree().call_group("nivel", "definir_folga", mostrar)

# ---------- luz ----------
func _montar_luz() -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(48, 36)
	_caixa_luz = box
	box.add_theme_constant_override("separation", 10)
	add_child(box)

## Uma chama por ponto de luz maxima (as penas aumentam de 5 ate 10).
func atualizar_luz(valor: int, maximo: int) -> void:
	while _chamas.size() < maximo:
		var tr := TextureRect.new()
		tr.texture = preload("res://assets/art/flame_icon.png")
		tr.custom_minimum_size = Vector2(44, 44)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_caixa_luz.add_child(tr)
		_chamas.append(tr)
	for i in range(_chamas.size()):
		_chamas[i].modulate = Color.WHITE if i < valor else Color(0.25, 0.25, 0.25, 0.5)
	_ultima_chama(valor == 1 and maximo > 1)

## Ultima chama: ela pulsa devagar, para o perigo se ver sem ler numero.
func _ultima_chama(sim: bool) -> void:
	if _pulso_chama != null:
		_pulso_chama.kill()
		_pulso_chama = null
	if _chamas.is_empty():
		return
	_chamas[0].pivot_offset = Vector2(22, 22)
	_chamas[0].scale = Vector2.ONE
	if sim:
		_pulso_chama = create_tween().set_loops()
		_pulso_chama.tween_property(_chamas[0], "scale", Vector2.ONE * 1.3, 0.45).set_trans(Tween.TRANS_SINE)
		_pulso_chama.tween_property(_chamas[0], "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)

# ---------- progresso da luta da Fenda ----------
## Ele nao tem vida: a luta e cansar (3 bicadas) e depois afinar (3 respostas).
## fase 0 esconde; 1 = penas das bicadas; 2 = penas douradas das afinacoes.
## legenda: texto da fase (a Fenda usa o padrao; o soco-boi passa o dele).
func luta_progresso(fase: int, feitos: int, legenda := "") -> void:
	if _luta == null:
		_montar_luta()
	_luta.visible = fase > 0
	if fase == 0:
		_luta_fase = 0
		return
	if fase != _luta_fase:
		_luta_fase = fase
		_luta_legenda.text = legenda if legenda != "" else ("Bique quando ele cansar" if fase == 1 else "Responda o canto no ritmo")
		var tex: Texture2D = PENA if fase == 1 else PENA_DOURADA
		for m in _luta_marcas:
			m.texture = tex
	for i in _luta_marcas.size():
		var m := _luta_marcas[i]
		var acesa := i < feitos
		var antes := m.modulate.a > 0.9
		m.modulate = Color.WHITE if acesa else APAGADA
		if acesa and not antes:
			m.pivot_offset = m.size / 2.0
			m.scale = Vector2.ONE * 1.6
			create_tween().tween_property(m, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)

func _montar_luta() -> void:
	# uma linha so (legenda + penas), entre o nome da sala e a faixa de mensagens
	_luta = HBoxContainer.new()
	_luta.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_luta.offset_left = -400.0
	_luta.offset_right = 400.0
	_luta.offset_top = 96.0
	_luta.offset_bottom = 172.0
	_luta.alignment = BoxContainer.ALIGNMENT_CENTER
	_luta.add_theme_constant_override("separation", 14)
	_luta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_luta)
	_luta_legenda = Label.new()
	_luta_legenda.add_theme_font_size_override("font_size", 30)
	_luta_legenda.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	_contorno(_luta_legenda)
	_luta.add_child(_luta_legenda)
	var linha := _luta
	for i in 3:
		var m := TextureRect.new()
		m.custom_minimum_size = Vector2(72, 72)
		m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		m.texture = PENA
		m.modulate = APAGADA
		linha.add_child(m)
		_luta_marcas.append(m)

# ---------- labels ----------
func _montar_labels() -> void:
	_sala = Label.new()
	_sala.position = Vector2(48, 100)
	_sala.add_theme_font_size_override("font_size", 30)
	_sala.add_theme_color_override("font_color", Color(0.8, 0.95, 0.85, 0.9))
	_contorno(_sala)
	add_child(_sala)
	_msg = RichTextLabel.new()   # aceita os icones dos botoes no meio do texto
	_msg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_msg.offset_top = 180.0
	_msg.offset_bottom = 290.0
	_msg.bbcode_enabled = true
	_msg.scroll_active = false
	_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_msg.add_theme_font_size_override("normal_font_size", 34)
	_msg.add_theme_color_override("default_color", Color(1.0, 0.95, 0.75))
	_contorno(_msg)
	_msg.modulate.a = 0.0
	add_child(_msg)
	# faixa pequena com o nome da sala, no topo, com fade: nunca em cima da acao
	_banner = Label.new()
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)   # centrado em qualquer tela
	_banner.offset_top = 36.0
	_banner.offset_bottom = 90.0
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 38)
	_banner.add_theme_color_override("font_color", Color(0.85, 0.95, 0.88))
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_banner.add_theme_constant_override("shadow_offset_x", 3)
	_banner.add_theme_constant_override("shadow_offset_y", 3)
	_banner.modulate.a = 0.0
	add_child(_banner)

## Contorno escuro: o texto continua legivel mesmo sobre trechos claros do fundo.
func _contorno(c: Control) -> void:
	c.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	c.add_theme_constant_override("outline_size", 8)

func mostrar_sala(nome: String) -> void:
	_sala.text = nome
	_banner.text = nome
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.3)
	_banner_tween.tween_interval(2.0)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)

func _icone_botao(acao: String) -> String:
	var c := "res://assets/art/btn_%s.png" % acao
	return c if ResourceLoader.exists(c) else "res://assets/art/btn_%s_placeholder.png" % acao

func _com_icones(texto: String) -> String:
	for acao in ["whistle", "attack", "dodge", "gancho", "mergulho", "brasa"]:
		texto = texto.replace("{%s}" % acao, "[img=center width=56]%s[/img]" % _icone_botao(acao))
	return texto

## "{whistle}", "{attack}", "{dodge}", "{gancho}" no texto viram o icone do botao: nada de nome de tecla.
func mostrar_mensagem(texto: String) -> void:
	_msg.text = "[center]%s[/center]" % _com_icones(texto)
	var t := create_tween()
	_msg.modulate.a = 1.0
	t.tween_interval(3.0)
	t.tween_property(_msg, "modulate:a", 0.0, 0.8)

# ---------- lembranca (fade estilo Nine Sols) ----------
## Com video, ele toma o lugar da ilustracao e a lembranca fecha quando ele acaba. Sem video, `nome` procura
## os quadros assets/art/lembranca_<nome>_N_placeholder.jpg, que passam um dentro do outro. Sem arte, so o texto.
func mostrar_lembranca(linhas: Array, textura: Texture2D = null, video: VideoStream = null, nome := "") -> void:
	if _lembranca != null:
		return
	_lembranca = Control.new()
	_lembranca.process_mode = Node.PROCESS_MODE_ALWAYS
	_lembranca.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_lembranca)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.03, 0.0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lembranca.add_child(fundo)
	var arte: Control
	var tempo := 8.0
	var tocador: VideoStreamPlayer = null
	if video != null:
		var moldura := AspectRatioContainer.new()   # sem esticar em tela larga de celular
		moldura.ratio = 16.0 / 9.0
		moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
		tocador = VideoStreamPlayer.new()
		tocador.stream = video
		tocador.expand = true
		tocador.bus = "Efeitos"
		tocador.finished.connect(_fechar_lembranca)
		tocador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moldura.add_child(tocador)
		arte = moldura
	else:
		arte = Control.new()
		arte.set_anchors_preset(Control.PRESET_FULL_RECT)
		var quadros: Array = quadros_da_lembranca(nome) if textura == null else [textura]
		if quadros.size() > 1:
			tempo = QUADRO_S * quadros.size() + 2.0
		for i in quadros.size():
			arte.add_child(_quadro_lembranca(quadros[i], i))
	arte.modulate.a = 0.0
	_lembranca.add_child(arte)
	var texto := RichTextLabel.new()
	texto.name = "Texto"
	texto.bbcode_enabled = true
	texto.scroll_active = false
	texto.text = "[center]%s[/center]" % _com_icones("\n".join(linhas))
	texto.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	texto.add_theme_constant_override("shadow_offset_x", 3)
	texto.add_theme_constant_override("shadow_offset_y", 3)
	texto.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	texto.offset_top = -260.0
	texto.offset_bottom = -40.0
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.add_theme_font_size_override("normal_font_size", 40)
	texto.add_theme_color_override("default_color", Color(1.0, 0.9, 0.7))
	texto.modulate.a = 0.0
	_lembranca.add_child(texto)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lembranca.add_child(_dica_pular())
	fundo.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and Time.get_ticks_msec() - _lembranca_ms > 1200:
			_fechar_lembranca())
	get_tree().paused = true
	_lembranca_ms = Time.get_ticks_msec()
	if tocador != null:
		_abaixar_musica(true)
		tocador.play()
	var t := create_tween()
	t.tween_property(fundo, "color:a", 0.94, 0.8)
	t.parallel().tween_property(arte, "modulate:a", 1.0, 1.4).set_delay(0.2)
	t.parallel().tween_property(texto, "modulate:a", 1.0, 1.0).set_delay(0.6)
	if tocador == null:
		t.tween_interval(tempo)
		t.tween_callback(_fechar_lembranca)

static func quadros_da_lembranca(nome: String) -> Array:
	var r := []
	while nome != "":
		var c := "res://assets/art/lembranca_%s_%d_placeholder.jpg" % [nome, r.size() + 1]
		if not ResourceLoader.exists(c):
			break
		r.append(load(c))
	return r

## Um quadro da lembranca: entra por cima do anterior e se aproxima devagar.
func _quadro_lembranca(tex: Texture2D, i: int) -> TextureRect:
	var imagem := TextureRect.new()
	imagem.texture = tex
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagem.set_anchors_preset(Control.PRESET_CENTER)
	imagem.offset_left = -600.0
	imagem.offset_right = 600.0
	imagem.offset_top = -410.0
	imagem.offset_bottom = 265.0
	imagem.pivot_offset = Vector2(600.0, 337.0)
	var t := create_tween().bind_node(imagem)
	if i > 0:
		imagem.modulate.a = 0.0
		t.tween_interval(QUADRO_S * i)
		t.tween_property(imagem, "modulate:a", 1.0, 0.9)
	t.parallel().tween_property(imagem, "scale", Vector2.ONE * 1.05, QUADRO_S + 2.0)
	return imagem

## Aviso discreto de que a lembranca pode ser pulada.
func _dica_pular() -> RichTextLabel:
	var d := RichTextLabel.new()
	d.name = "DicaPular"
	d.bbcode_enabled = true
	d.fit_content = true
	d.scroll_active = false
	d.autowrap_mode = TextServer.AUTOWRAP_OFF
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.add_theme_font_size_override("normal_font_size", 34)
	_contorno(d)
	d.text = "Toque para pular" if _usando_toque else "[img=center width=56]res://assets/art/btn_jump.png[/img] pular"
	d.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	d.offset_left = -420.0
	d.offset_right = -60.0
	d.offset_top = 40.0
	d.modulate.a = 0.0
	d.ready.connect(func(): d.create_tween().tween_property(d, "modulate:a", 0.75, 0.6).set_delay(1.2))
	return d

func _fechar_lembranca() -> void:
	if _lembranca == null:
		return
	var l := _lembranca
	_lembranca = null
	for v in l.find_children("*", "VideoStreamPlayer", true, false):
		v.stop()
	_abaixar_musica(false)
	get_tree().paused = _pausa.visible   # nunca solta o jogo por tras do menu de pausa
	var t := create_tween()
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)
	lembranca_fechada.emit()

func _abaixar_musica(abaixar: bool) -> void:
	var m := get_parent().get_node_or_null("Musica") as AudioStreamPlayer
	if m != null:
		m.volume_db = -30.0 if abaixar else -6.0
	var tr := get_parent().get_node_or_null("Trilha") as AudioStreamPlayer
	if tr != null:
		tr.volume_db = -30.0 if abaixar else -2.0

# ---------- toque ----------
const TOQUE_ALPHA := 0.32
var _botoes: Array[Dictionary] = []

func _botao_toque(acao: String, ancora: String, tamanho := 170.0, rotulo := "", icone := "") -> void:
	var b := TouchScreenButton.new()
	b.action = acao
	b.texture_normal = preload("res://assets/art/btn_circle.png")
	b.texture_pressed = preload("res://assets/art/btn_circle_pressed.png")
	b.modulate.a = TOQUE_ALPHA
	b.scale = Vector2.ONE * (tamanho / 128.0)
	b.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	_toque.add_child(b)
	var l: Label = null
	if rotulo != "":
		l = Label.new()
		l.text = rotulo
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
		_toque.add_child(l)
	var ic: Sprite2D = null
	if icone != "":
		ic = Sprite2D.new()
		ic.texture = load(icone)
		ic.modulate.a = 0.9
		_toque.add_child(ic)
	_botoes.append({"node": b, "label": l, "icon": ic, "ancora": ancora, "tamanho": tamanho})

func _montar_toque() -> void:
	_toque = Control.new()
	_toque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toque)
	# esquerda: o direcional (andar, subir e descer num polegar so; scripts/ui/direcional.gd)
	direcional = preload("res://scripts/ui/direcional.gd").new()
	_toque.add_child(direcional)
	# direita (pedido do Jean, 20/12): tudo em arco em volta do pulo, ao alcance de um polegar.
	# Perto do pulo o que se usa junto com ele (bicar, gancho, esquiva); os cantos ficam no arco de fora.
	# ancora "dirc": centro do botao a partir do canto inferior direito
	_botao_toque("jump", "dirc:-165:-200", 210.0, "", "res://assets/art/btn_jump.png")
	_botao_toque("attack", "dirc:-405:-165", 170.0, "", "res://assets/art/btn_attack.png")
	_botao_toque("gancho", "dirc:-185:-435", 160.0, "", _icone_botao("gancho"))   # o polegar desliza dele ao pulo
	_botao_toque("dodge", "dirc:-390:-395", 150.0, "", "res://assets/art/btn_dodge.png")
	_botao_toque("whistle", "dirc:-620:-150", 140.0, "", "res://assets/art/btn_whistle.png")
	_botao_toque("mergulho", "dirc:-600:-365", 140.0, "", _icone_botao("mergulho"))
	_botao_toque("brasa", "dirc:-370:-610", 140.0, "", _icone_botao("brasa"))
	_botao_toque("pause", "topdir:-170:30", 140.0, "||")
	_atualizar_verticais()
	_posicionar_toque()

func mostrar_gancho(_sim := true) -> void:
	_atualizar_verticais()

func botao_porta(perto: bool) -> void:
	_na_porta = perto
	_atualizar_verticais()

func botao_cipo(dentro: bool) -> void:
	_no_cipo = dentro
	_atualizar_verticais()

func botao_agua(dentro: bool) -> void:
	_na_agua = dentro
	_atualizar_verticais()

func _atualizar_verticais() -> void:
	for d in _botoes:
		var acao: String = d["node"].action
		if acao in ["gancho", "mergulho", "brasa"]:   # cada poder traz o seu botao
			var tem: bool = GameState.data.get(acao, false)
			d["node"].visible = tem
			d["icon"].visible = tem
	if direcional != null:
		# o direcional ja tem cima e baixo: as setas acendem quando servem
		direcional.mostrar_dicas(_no_cipo or _na_porta or _na_agua, _no_cipo or _na_agua)

func _posicionar_toque() -> void:
	if _toque == null:
		return
	var area := get_viewport().get_visible_rect().size
	if direcional != null:
		direcional.margem = Vector2(_margem.x, 0.0)
		direcional.queue_redraw()
	for d in _botoes:
		var partes: PackedStringArray = d["ancora"].split(":")
		var lado := partes[0]
		var dx := float(partes[1])
		var dy := float(partes[2])
		var tam: float = d["tamanho"]
		var pos := Vector2.ZERO
		match lado:
			"esq":
				pos = Vector2(dx + _margem.x, area.y + dy)
			"dir":
				pos = Vector2(area.x + dx - _margem.z, area.y + dy)
			"topdir":
				pos = Vector2(area.x + dx - _margem.z, dy + _margem.y)
			"dirc":
				pos = Vector2(area.x + dx - _margem.z - tam / 2.0, area.y + dy - tam / 2.0)
		d["node"].position = pos
		if d["label"] != null:
			d["label"].position = pos + Vector2(tam / 2.0 - 34.0, tam / 2.0 - 20.0)
		if d.get("icon") != null:
			d["icon"].position = pos + Vector2(tam / 2.0, tam / 2.0)
			var ts: Vector2 = d["icon"].texture.get_size()
			d["icon"].scale = Vector2.ONE * ((tam * 0.52) / maxf(ts.x, ts.y))

## Area de 1920x1080 sempre no meio, para telas mais largas que 16:9.
func _painel_central(pai: Control) -> Control:
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -960.0
	p.offset_right = 960.0
	p.offset_top = -540.0
	p.offset_bottom = 540.0
	pai.add_child(p)
	return p

# ---------- pausa ----------
func _montar_pausa() -> void:
	_pausa = Control.new()
	_pausa.visible = false
	_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pausa)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pausa.add_child(fundo)
	var painel := _painel_central(_pausa)
	_pausa_titulo = Label.new()
	_pausa_titulo.text = "Pausa"
	_pausa_titulo.position = Vector2(0, 120)
	_pausa_titulo.size = Vector2(1920, 70)
	_pausa_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pausa_titulo.add_theme_font_size_override("font_size", 56)
	painel.add_child(_pausa_titulo)
	_pausa_lista = RichTextLabel.new()
	_pausa_lista.position = Vector2(360, 240)
	_pausa_lista.size = Vector2(1200, 440)
	_pausa_lista.bbcode_enabled = true
	_pausa_lista.add_theme_font_size_override("normal_font_size", 30)
	_pausa_lista.add_theme_font_size_override("bold_font_size", 36)
	painel.add_child(_pausa_lista)
	_mapa = preload("res://scripts/ui/mapa.gd").new()
	_mapa.position = Vector2(60, 200)
	_mapa.size = Vector2(1680, 560)
	painel.add_child(_mapa)
	_so_mapa = [_mapa]
	var leg := Control.new()
	leg.position = Vector2(60, 768)
	leg.size = Vector2(1680, 36)
	leg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leg.draw.connect(func(): _mapa.legenda(leg))
	_so_mapa.append(leg)
	var my := 200.0
	for par in [["+", "Aproximar", func(): _mapa.aproximar(1)], ["-", "Afastar", func(): _mapa.aproximar(-1)], ["Ir à\nLume", "Centrar", func(): _mapa.centrar()]]:
		var b := Button.new()
		b.text = par[0]
		b.tooltip_text = par[1]
		b.position = Vector2(1756, my)
		b.size = Vector2(130, 130)
		b.add_theme_font_size_override("font_size", 56 if my < 450.0 else 30)
		b.pressed.connect(par[2])
		_so_mapa.append(b)
		my += 146.0
	var cx := 60.0
	for par in [["Posição da Lume", Opcoes.mapa_posicao, func(sim: bool): Opcoes.definir_mapa(sim, Opcoes.mapa_icones)],
			["Símbolos", Opcoes.mapa_icones, func(sim: bool): Opcoes.definir_mapa(Opcoes.mapa_posicao, sim)]]:
		var cb := CheckButton.new()
		cb.text = par[0]
		cb.button_pressed = par[1]
		cb.position = Vector2(cx, 105)
		cb.custom_minimum_size = Vector2(0, 90)
		cb.add_theme_font_size_override("font_size", 30)
		cb.toggled.connect(par[2])
		_so_mapa.append(cb)
		cx += 370.0
	for no in _so_mapa:
		no.visible = false
		if no.get_parent() == null:
			painel.add_child(no)
	var tr := CheckButton.new()
	tr.name = "Tremor"
	tr.text = "Tremor da câmera"
	tr.button_pressed = Opcoes.tremor
	tr.position = Vector2(1420, 110)
	tr.custom_minimum_size = Vector2(400, 90)
	tr.add_theme_font_size_override("font_size", 30)
	tr.toggled.connect(func(sim: bool): Opcoes.definir_tremor(sim))
	painel.add_child(tr)
	_so_registro = [tr]
	_controle_volume(painel, "Música", "Musica", 360.0)
	_controle_volume(painel, "Efeitos", "Efeitos", 1000.0)
	var bx := 340.0
	for par in [["Continuar", _pausa_continuar], ["Registro", _pausa_registro], ["Mapa", _pausa_mapa], ["Geometria", _pausa_geometria], ["Salvar e ir ao título", _pausa_sair]]:
		var b := Button.new()
		b.text = par[0]
		b.position = Vector2(bx, 870)
		b.custom_minimum_size = Vector2(260, 130)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(par[1])
		painel.add_child(b)
		if _pausa_btn == null:
			_pausa_btn = b          # "Continuar": o foco do teclado e do controle comeca aqui
		bx += 280.0

func _controle_volume(painel: Control, rotulo: String, canal: String, x: float) -> void:
	var l := Label.new()
	l.text = rotulo
	l.position = Vector2(x, 735)
	l.add_theme_font_size_override("font_size", 34)
	painel.add_child(l)
	_so_registro.append(l)
	var barra := HSlider.new()
	barra.name = "Volume" + canal
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.step = 0.1
	barra.value = Opcoes.volume[canal]
	barra.position = Vector2(x + 160.0, 700)
	barra.size = Vector2(400, 130)   # area de toque alta
	barra.value_changed.connect(func(v: float): Opcoes.definir(canal, v))
	painel.add_child(barra)
	_so_registro.append(barra)

func _alternar_pausa() -> void:
	_pausa.visible = not _pausa.visible
	get_tree().paused = _pausa.visible
	if _pausa.visible:
		_pausa_registro()
		_pausa_btn.grab_focus.call_deferred()

## Mostra a geometria (colisoes, corpos, areas de dano) por cima do jogo; la dentro tem o botao Editar.
func _pausa_geometria() -> void:
	_pausa.visible = false
	get_tree().paused = false
	get_tree().call_group("editor_geometria", "abrir_ver")

func _pausa_continuar() -> void:
	_pausa.visible = false
	get_tree().paused = false

## O mapa toma a tela: volume e tremor ficam so no Registro, e a lista vira uma linha embaixo.
func _modo_mapa(sim: bool) -> void:
	for no in _so_mapa:
		no.visible = sim
	for no in _so_registro:
		no.visible = not sim
	_pausa_lista.scroll_active = not sim
	_pausa_lista.position = Vector2(60, 812) if sim else Vector2(360, 240)
	_pausa_lista.size = Vector2(1800, 48) if sim else Vector2(1200, 440)

static func _quantos(feitos: Array, todos: Dictionary, conta: Callable) -> String:
	return "%d de %d" % [feitos.filter(conta).size(), todos.keys().filter(conta).size()]

func _pausa_registro() -> void:
	_modo_mapa(false)
	_pausa_titulo.text = "Registro"
	var itens := Dados.carregar("res://data/itens.json")
	var ecos := Dados.carregar("res://data/ecos.json")
	var sem_pena := func(id): return not itens.get(id, {}).get("pena", false)
	var qualquer := func(_id): return true
	var txt := "[b]Itens: %s[/b]\n" % _quantos(GameState.data["items"], itens, sem_pena)
	if GameState.data["items"].is_empty():
		txt += "Nenhum item ainda.\n"
	for id in GameState.data["items"]:
		var it: Dictionary = itens.get(id, {})
		txt += "- %s: %s\n" % [it.get("nome", id), it.get("texto", "")]
	var faltam := GameState.penas_para_proxima()
	txt += "\nPenas: %d" % GameState.penas()
	txt += " de %d" % itens.keys().filter(func(id): return itens[id].get("pena", false)).size()
	if faltam > 0:
		txt += " (mais %d para a lamparina ganhar uma chama e a Lume correr mais)" % faltam
	txt += "\nCorrida: %d%% mais veloz que o passo (ande sem parar para ganhar embalo)" % roundi(GameState.corrida() * 100.0)
	txt += "\n\n[b]Ecos: %s[/b]\n" % _quantos(GameState.data["echoes"], ecos, qualquer)
	if GameState.data["echoes"].is_empty():
		txt += "Nenhum eco revelado ainda.\n"
	for id in GameState.data["echoes"]:
		var ec: Dictionary = ecos.get(id, {})
		txt += "- %s: %s\n" % [ec.get("nome", id), ec.get("texto", "")]
	var murais := Dados.carregar("res://data/murais.json")
	txt += "\n[b]Murais: %s[/b]\n" % _quantos(GameState.data["murais"], murais, qualquer)
	if GameState.data["murais"].is_empty():
		txt += "Nenhum mural visto ainda.\n"
	for id in GameState.data["murais"]:
		var mu: Dictionary = murais.get(id, {})
		txt += "- %s: %s\n" % [mu.get("nome", id), preload("res://scripts/objects/mural.gd").texto(mu)]
	txt += "\n[b]Poderes[/b]\n- Assobio: o canto acorda o que dorme e mostra o que se esconde.\n"
	for par in [["planar", "Planar: segure o pulo no ar."],
			["gancho", "Raiz-gancho: segure o botão para ficar pendurada no nó."],
			["mergulho", "Mergulho: nade até o fundo, enquanto houver ar."],
			["brasa", "Brasa: queima espinhos e teias. A lamparina fica mais fraca por um tempo."]]:
		if GameState.data.get(par[0], false):
			txt += "- %s\n" % par[1]
	_pausa_lista.text = txt

func _pausa_mapa() -> void:
	_modo_mapa(true)
	_pausa_titulo.text = "Mapa"
	_mapa.abrir()
	var info := GameState.info_area()
	var lay := Dados.carregar(info.get("layout", "res://data/raizes_layout.json"))
	var salas: Array = lay.get("salas", [])
	var vistas := salas.filter(func(s): return GameState.data["rooms"].has(s["id"]))
	var lume := get_tree().get_first_node_in_group("player") as Node2D
	var aqui := ""
	for s in salas:
		var r: Array = s["rect"]
		if lume != null and Rect2(r[0], r[1], r[2], r[3]).has_point(lume.global_position):
			aqui = s["nome"]
	var itens: Array = lay.get("itens", [])
	var ecos: Array = lay.get("ecos", [])
	_pausa_lista.text = "[b]%s[/b]   %s   Salas %d de %d   Itens e penas %d de %d   Ecos %d de %d   Jogo: %d%%" % [info.get("nome", "Raízes"), aqui,
		vistas.size(), salas.size(),
		itens.filter(func(it): return GameState.data["items"].has(it["id"])).size(), itens.size(),
		ecos.filter(func(e): return GameState.data["echoes"].has(e["id"])).size(), ecos.size(), _quanto_do_jogo()]

## Porcentagem do jogo: salas, itens, penas, ecos, murais, poderes e cancoes devolvidas.
static func _quanto_do_jogo() -> int:
	var feito := 0
	var tudo := 0
	for a in Dados.carregar(GameState.areas_path).values():
		var salas: Array = Dados.carregar(a["layout"]).get("salas", [])
		tudo += salas.size()
		feito += salas.filter(func(s): return GameState.data["rooms"].has(s["id"])).size()
	for par in [["items", "itens"], ["echoes", "ecos"], ["murais", "murais"]]:
		tudo += Dados.carregar("res://data/%s.json" % par[1]).size()
		feito += GameState.data[par[0]].size()
	for flag in ["planar", "gancho", "mergulho", "brasa", "fenda_curada", "mangue_curado", "grota_curada", "mata_curada",
			"mares_curada", "sertao_curado", "coracao_curado", "final_feito"]:
		tudo += 1
		feito += 1 if GameState.data[flag] else 0
	return int(100.0 * feito / maxi(tudo, 1))

func _pausa_sair() -> void:
	GameState.save_game()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/title.tscn")

# ---------- final ----------
func _montar_final() -> void:
	_final = Control.new()
	_final.visible = false
	_final.process_mode = Node.PROCESS_MODE_ALWAYS
	_final.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_final)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.05, 0.03, 0.92)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_final.add_child(fundo)
	var painel := _painel_central(_final)
	_final_img = TextureRect.new()
	_final_img.texture = preload("res://assets/art/pergunta_placeholder.png")
	_final_img.position = Vector2(928, 200)
	painel.add_child(_final_img)
	_final_pergunta = Label.new()
	_final_pergunta.position = Vector2(0, 320)
	_final_pergunta.size = Vector2(1920, 80)
	_final_pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_final_pergunta.add_theme_font_size_override("font_size", 52)
	painel.add_child(_final_pergunta)
	# a historia continua: a pergunta fica, e a Lume segue (fase 2)
	for par in [["Continuar", _final_continuar, 560.0], ["Voltar ao título", _pausa_sair, 980.0]]:
		var b := Button.new()
		b.text = par[0]
		b.position = Vector2(par[2], 560)
		b.custom_minimum_size = Vector2(380, 130)
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(par[1])
		painel.add_child(b)

## Pergunta do fim de cada area (a Fenda; "Quem calou o mangue?" no Mangue).
func mostrar_final(pergunta := "O que houve com os cantos dos animais dessa floresta?") -> void:
	_final_pergunta.text = pergunta
	_final.visible = true
	get_tree().paused = true
	_final.find_children("*", "Button", true, false)[0].grab_focus.call_deferred()

const CREDITOS := """Lume: o Canto Perdido


Criação e direção
Jean

Arte
Imagens geradas com o Gemini e dirigidas por Jean

Criaturas do folclore brasileiro
Curupira, Saci, Iara, Mapinguari, Boitatá

Feito com
Godot Engine 4.3


Para quem ainda canta baixinho.


Obrigado por ouvir."""

## Creditos depois do final (e pelo titulo). Sobem devagar; pular vale depois de 1 s.
func mostrar_creditos() -> void:
	if _creditos != null:
		return
	_creditos = Control.new()
	_creditos.process_mode = Node.PROCESS_MODE_ALWAYS
	_creditos.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_creditos)
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.04, 0.03, 0.96)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creditos.add_child(fundo)
	var t := Label.new()
	t.text = CREDITOS
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color(1.0, 0.92, 0.76))
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = get_viewport().get_visible_rect().size.y
	_creditos.add_child(t)
	_creditos.add_child(_dica_pular())
	_creditos_ms = Time.get_ticks_msec()
	fundo.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and Time.get_ticks_msec() - _creditos_ms > 1000:
			fechar_creditos())
	get_tree().paused = true
	var anda := _creditos.create_tween()
	anda.tween_property(t, "offset_top", -1450.0, 26.0)
	anda.tween_callback(fechar_creditos)

## No titulo: so os creditos, sem luz, dicas nem botoes de toque.
func so_creditos() -> void:
	for f in get_children():
		if f is CanvasItem:
			f.visible = false
	mostrar_creditos()

func fechar_creditos() -> void:
	if _creditos == null:
		return
	_creditos.queue_free()
	_creditos = null
	get_tree().paused = _pausa.visible
	creditos_fechados.emit()

func _final_continuar() -> void:
	_final.visible = false
	get_tree().paused = false
