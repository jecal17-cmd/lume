extends Control
## Tela de titulo: arte de fundo gerada, layout ancorado (retrato e paisagem).
## Toque ou Enter para comecar.

var _menu: VBoxContainer
var _confirma: VBoxContainer
var _hud: Node
var _jogos: Control   # tela "Mais jogos", quando aberta
var _btn_jogos: Button

const MaisJogos := preload("res://scripts/ui/mais_jogos.gd")

func _ready() -> void:
	GameState.sair_do_teste()   # voltou do atalho de teste: restaura o save de verdade
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# arte de fundo cobrindo a tela toda, em qualquer rotacao
	var fundo := TextureRect.new()
	fundo.texture = preload("res://assets/art/title_bg.png")
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	# leve escurecida na base para o texto respirar
	var sombra := ColorRect.new()
	sombra.color = Color(0.02, 0.05, 0.04, 0.45)
	sombra.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	sombra.anchor_top = 0.55
	add_child(sombra)
	# coluna central com titulo, subtitulo e botoes
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 26)
	centro.add_child(col)
	var titulo := Label.new()
	titulo.text = "Lume: o Canto Perdido"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 84)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	titulo.add_theme_constant_override("shadow_offset_x", 4)
	titulo.add_theme_constant_override("shadow_offset_y", 4)
	col.add_child(titulo)
	var sub := Label.new()
	sub.text = "versão de teste 0.10"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color(0.75, 0.9, 0.8, 0.9))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	col.add_child(sub)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 40)
	col.add_child(esp)
	if GameState.continue_game():
		_botao(col, "Continuar", func(): _comecar(false))
		_botao(col, "Novo jogo", func(): _pedir_confirmacao(true))
	else:
		_botao(col, "Começar", func(): _comecar(true))
	_botao(col, "Créditos", _creditos)
	if OS.is_debug_build():   # so no APK de teste (debug); a build final nao tem
		_botao(col, "TESTE: ir ao Mangue (sem gravar)", func(): _teste("mangue"), 80, 28)
		_botao(col, "TESTE: ir à Grota (sem gravar)", func(): _teste("grota"), 80, 28)
	var dica := Label.new()
	dica.text = "Setas ou A/D movem - Z pula - X ataca - C assobia - Shift desvia - V gancho - B mergulho - N brasa - M mapa - Esc pausa"
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 22)
	dica.add_theme_color_override("font_color", Color(0.6, 0.75, 0.68, 0.75))
	dica.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	dica.add_theme_constant_override("shadow_offset_x", 2)
	dica.add_theme_constant_override("shadow_offset_y", 2)
	dica.visible = not DisplayServer.is_touchscreen_available()   # no celular nao ha teclas
	col.add_child(dica)
	_menu = col
	_focar(col)
	var ver := Label.new()   # qual build esta rodando (canto esquerdo: o direito e do "Mais jogos") (o Actions grava o commit em data/build.txt)
	ver.text = "build " + preload("res://scripts/systems/dados.gd").texto_build()
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.add_theme_font_size_override("font_size", 22)
	ver.add_theme_color_override("font_color", Color(0.6, 0.75, 0.68, 0.8))
	add_child(ver)
	_montar_mais_jogos()
	_confirma = VBoxContainer.new()
	_confirma.add_theme_constant_override("separation", 26)
	_confirma.visible = false
	centro.add_child(_confirma)
	var aviso := Label.new()
	aviso.text = "Começar de novo apaga o jogo salvo."
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 40)
	aviso.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	aviso.add_theme_constant_override("shadow_offset_x", 3)
	aviso.add_theme_constant_override("shadow_offset_y", 3)
	_confirma.add_child(aviso)
	_botao(_confirma, "Voltar", func(): _pedir_confirmacao(false))
	_botao(_confirma, "Apagar e começar", func(): _comecar(true))

## No titulo, o "voltar" do Android cancela a confirmacao ou sai.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _jogos != null:
			_fechar_jogos()
		elif _confirma != null and _confirma.visible:
			_pedir_confirmacao(false)
		else:
			get_tree().quit()

func _pedir_confirmacao(pedir: bool) -> void:
	_menu.visible = not pedir
	_btn_jogos.visible = not pedir
	_confirma.visible = pedir
	_focar(_confirma if pedir else _menu)

## o gamepad precisa de um botao ja focado para navegar
func _focar(col: VBoxContainer) -> void:
	var botoes := col.find_children("*", "Button", true, false)
	if not botoes.is_empty():
		botoes[0].grab_focus.call_deferred()

func _botao(col: VBoxContainer, texto: String, acao: Callable, altura := 130, fonte := 36) -> void:
	var centro := CenterContainer.new()
	col.add_child(centro)
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(520, altura)
	b.add_theme_font_size_override("font_size", fonte)
	b.pressed.connect(acao)
	centro.add_child(b)

func _creditos() -> void:
	if _hud != null:
		return
	_hud = preload("res://scenes/ui/hud.tscn").instantiate()
	add_child(_hud)
	_hud.so_creditos()
	await _hud.creditos_fechados
	_hud.queue_free()
	_hud = null
	_focar(_menu)

## Botao "Mais jogos", embaixo a direita: a coluna do menu ja ocupa a altura toda.
func _montar_mais_jogos() -> void:
	var b := Button.new()
	b.name = "MaisJogos"
	b.pressed.connect(_mais_jogos)
	add_child(b)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.set_anchors_preset(Control.PRESET_FULL_RECT)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	b.add_child(linha)
	for j in MaisJogos.jogos().slice(0, 5):
		var icone := TextureRect.new()
		icone.texture = load(MaisJogos.ICONES % j["id"])
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.custom_minimum_size = Vector2(60, 60)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(icone)
	var texto := Label.new()
	texto.text = "Mais jogos"
	texto.add_theme_font_size_override("font_size", 32)
	linha.add_child(texto)
	b.custom_minimum_size = Vector2(linha.get_combined_minimum_size().x + 48.0, 100.0)
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	b.offset_left = -70.0
	b.offset_top = -22.0
	b.offset_right = -70.0
	b.offset_bottom = -22.0
	_btn_jogos = b

func _mais_jogos() -> void:
	if _jogos != null or _hud != null:
		return
	_jogos = MaisJogos.new()
	_jogos.fechado.connect(_fechar_jogos)
	add_child(_jogos)
	_menu.visible = false
	_btn_jogos.visible = false

func _fechar_jogos() -> void:
	_jogos.queue_free()
	_jogos = null
	_menu.visible = true
	_btn_jogos.visible = true
	_focar(_menu)

func _teste(destino: String) -> void:
	GameState.entrar_no_teste(destino)
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _comecar(novo: bool) -> void:
	if novo:
		GameState.new_game()
	else:
		GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if _hud != null:
		return
	if _jogos != null:
		if event.is_action_pressed("pause"):
			_fechar_jogos()
		return
	if _confirma.visible:
		if event.is_action_pressed("pause"):
			_pedir_confirmacao(false)
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("pause"):
		_comecar(not GameState.continue_game())
