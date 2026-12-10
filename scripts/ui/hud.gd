extends CanvasLayer
## HUD: luz da lamparina, nome da sala, mensagens, controles de toque,
## pausa (continuar, registro, mapa, sair) e a tela final.

const Dados = preload("res://scripts/systems/dados.gd")

var _chamas: Array[TextureRect] = []
var _msg: Label
var _sala: Label
var _toque: Control
var _pausa: Control
var _pausa_lista: RichTextLabel
var _pausa_titulo: Label
var _final: Control
var _usando_toque := false

func _ready() -> void:
	add_to_group("hud")
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar_luz()
	_montar_labels()
	_montar_toque()
	_montar_pausa()
	_montar_final()
	_usando_toque = DisplayServer.is_touchscreen_available()
	_toque.visible = _usando_toque

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if not _usando_toque:
			_usando_toque = true
			_toque.visible = true
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		if _usando_toque and not DisplayServer.is_touchscreen_available():
			_usando_toque = false
			_toque.visible = false
	if event.is_action_pressed("pause") and not _final.visible:
		_alternar_pausa()

# ---------- luz ----------
func _montar_luz() -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(48, 36)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	for i in range(5):
		var tr := TextureRect.new()
		tr.texture = preload("res://assets/art/flame_icon.png")
		tr.custom_minimum_size = Vector2(44, 44)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(tr)
		_chamas.append(tr)

func atualizar_luz(valor: int, _maximo: int) -> void:
	for i in range(_chamas.size()):
		_chamas[i].modulate = Color.WHITE if i < valor else Color(0.25, 0.25, 0.25, 0.5)

# ---------- labels ----------
func _montar_labels() -> void:
	_sala = Label.new()
	_sala.position = Vector2(48, 100)
	_sala.add_theme_font_size_override("font_size", 30)
	_sala.add_theme_color_override("font_color", Color(0.8, 0.95, 0.85, 0.9))
	add_child(_sala)
	_msg = Label.new()
	_msg.position = Vector2(0, 180)
	_msg.size = Vector2(1920, 60)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_size_override("font_size", 34)
	_msg.add_theme_color_override("font_color", Color(1.0, 0.95, 0.75))
	_msg.modulate.a = 0.0
	add_child(_msg)

func mostrar_sala(nome: String) -> void:
	_sala.text = nome

func mostrar_mensagem(texto: String) -> void:
	_msg.text = texto
	var t := create_tween()
	_msg.modulate.a = 1.0
	t.tween_interval(3.0)
	t.tween_property(_msg, "modulate:a", 0.0, 0.8)

# ---------- toque ----------
func _botao_toque(acao: String, pos: Vector2, tamanho := Vector2(150, 150), rotulo := "") -> void:
	var b := TouchScreenButton.new()
	b.action = acao
	b.position = pos
	b.texture_normal = preload("res://assets/art/btn_circle.png")
	b.texture_pressed = preload("res://assets/art/btn_circle_pressed.png")
	b.scale = tamanho / 128.0
	b.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY if false else TouchScreenButton.VISIBILITY_ALWAYS
	_toque.add_child(b)
	if rotulo != "":
		var l := Label.new()
		l.text = rotulo
		l.position = pos + tamanho / 2.0 - Vector2(0, 18)
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
		_toque.add_child(l)

func _montar_toque() -> void:
	_toque = Control.new()
	_toque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toque)
	_botao_toque("move_left", Vector2(60, 850), Vector2(150, 150), "<")
	_botao_toque("move_right", Vector2(250, 850), Vector2(150, 150), ">")
	_botao_toque("move_up", Vector2(155, 700), Vector2(130, 130), "^")
	_botao_toque("move_down", Vector2(155, 960), Vector2(120, 120), "v")
	_botao_toque("jump", Vector2(1700, 830), Vector2(170, 170), "pular")
	_botao_toque("attack", Vector2(1520, 900), Vector2(140, 140), "bico")
	_botao_toque("whistle", Vector2(1370, 800), Vector2(130, 130), "som")
	_botao_toque("dodge", Vector2(1560, 720), Vector2(120, 120), "desvia")

# ---------- pausa ----------
func _montar_pausa() -> void:
	_pausa = Control.new()
	_pausa.visible = false
	_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pausa)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.75)
	fundo.size = Vector2(1920, 1080)
	_pausa.add_child(fundo)
	_pausa_titulo = Label.new()
	_pausa_titulo.text = "Pausa"
	_pausa_titulo.position = Vector2(0, 120)
	_pausa_titulo.size = Vector2(1920, 70)
	_pausa_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pausa_titulo.add_theme_font_size_override("font_size", 56)
	_pausa.add_child(_pausa_titulo)
	_pausa_lista = RichTextLabel.new()
	_pausa_lista.position = Vector2(360, 240)
	_pausa_lista.size = Vector2(1200, 560)
	_pausa_lista.bbcode_enabled = true
	_pausa_lista.add_theme_font_size_override("normal_font_size", 30)
	_pausa.add_child(_pausa_lista)
	var bx := 700.0
	for par in [["Continuar", _pausa_continuar], ["Registro", _pausa_registro], ["Mapa", _pausa_mapa], ["Salvar e ir ao titulo", _pausa_sair]]:
		var b := Button.new()
		b.text = par[0]
		b.position = Vector2(bx, 840)
		b.custom_minimum_size = Vector2(260, 70)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(par[1])
		_pausa.add_child(b)
		bx += 280.0

func _alternar_pausa() -> void:
	_pausa.visible = not _pausa.visible
	get_tree().paused = _pausa.visible
	if _pausa.visible:
		_pausa_registro()

func _pausa_continuar() -> void:
	_pausa.visible = false
	get_tree().paused = false

func _pausa_registro() -> void:
	_pausa_titulo.text = "Registro"
	var itens := Dados.carregar("res://data/itens.json")
	var ecos := Dados.carregar("res://data/ecos.json")
	var txt := "[b]Itens[/b]\n"
	if GameState.data["items"].is_empty():
		txt += "Nenhum item ainda.\n"
	for id in GameState.data["items"]:
		var it: Dictionary = itens.get(id, {})
		txt += "- %s: %s\n" % [it.get("nome", id), it.get("texto", "")]
	txt += "\n[b]Ecos[/b]\n"
	if GameState.data["echoes"].is_empty():
		txt += "Nenhum eco revelado ainda.\n"
	for id in GameState.data["echoes"]:
		var ec: Dictionary = ecos.get(id, {})
		txt += "- %s: %s\n" % [ec.get("nome", id), ec.get("texto", "")]
	if GameState.data.get("planar", false):
		txt += "\n[b]Poderes[/b]\n- Planar: segure o pulo no ar."
	_pausa_lista.text = txt

func _pausa_mapa() -> void:
	_pausa_titulo.text = "Mapa"
	var f := FileAccess.open("res://data/raizes_layout.json", FileAccess.READ)
	var lay: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	var txt := "[b]Salas de Raizes[/b]\n\n"
	for sala in lay.get("salas", []):
		var vista: bool = GameState.data["rooms"].has(sala["id"])
		txt += ("[color=#cfe8d0]■[/color] %s\n" % sala["nome"]) if vista else ("[color=#555]□ %s[/color]\n" % sala["nome"])
	_pausa_lista.text = txt

func _pausa_sair() -> void:
	GameState.save_game()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/title.tscn")

# ---------- final ----------
func _montar_final() -> void:
	_final = Control.new()
	_final.visible = false
	_final.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_final)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.05, 0.03, 0.92)
	fundo.size = Vector2(1920, 1080)
	_final.add_child(fundo)
	var img := TextureRect.new()
	img.texture = preload("res://assets/art/pergunta_placeholder.png")
	img.position = Vector2(928, 200)
	img.scale = Vector2(1.0, 1.0)
	_final.add_child(img)
	var t := Label.new()
	t.text = "O que apagou as chamas da floresta?"
	t.position = Vector2(0, 320)
	t.size = Vector2(1920, 80)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 52)
	_final.add_child(t)
	var t2 := Label.new()
	t2.text = "Fim do prototipo v0.1. A luta da Fenda chega na semana 6.\nObrigado por jogar!"
	t2.position = Vector2(0, 440)
	t2.size = Vector2(1920, 120)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.add_theme_font_size_override("font_size", 34)
	_final.add_child(t2)
	var b := Button.new()
	b.text = "Voltar ao titulo"
	b.position = Vector2(810, 660)
	b.custom_minimum_size = Vector2(300, 80)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(_pausa_sair)
	_final.add_child(b)

func mostrar_final() -> void:
	_final.visible = true
	get_tree().paused = true
