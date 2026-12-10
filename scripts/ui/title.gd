extends Control
## Tela de titulo: sem texto explicativo alem do minimo. Toque ou Enter para comecar.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.07, 0.05)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var img := TextureRect.new()
	img.texture = preload("res://assets/art/lume_placeholder.png")
	img.position = Vector2(880, 200)
	img.scale = Vector2(1.6, 1.6)
	add_child(img)
	var titulo := Label.new()
	titulo.text = "Lume: o Canto Perdido"
	titulo.position = Vector2(0, 420)
	titulo.size = Vector2(1920, 90)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 72)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	add_child(titulo)
	var sub := Label.new()
	sub.text = "prototipo v0.7 - planar corrigido, sprites novos"
	sub.position = Vector2(0, 520)
	sub.size = Vector2(1920, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_color", Color(0.75, 0.9, 0.8, 0.8))
	add_child(sub)
	var by := 660.0
	if GameState.continue_game():
		_botao("Continuar", by, func(): _comecar(false))
		by += 100.0
		_botao("Novo jogo", by, func(): _comecar(true))
	else:
		_botao("Comecar", by, func(): _comecar(true))
	var dica := Label.new()
	dica.text = "Setas ou A/D movem - Z pula - X ataca - C assobia - Shift desvia - Esc pausa"
	dica.position = Vector2(0, 940)
	dica.size = Vector2(1920, 40)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_font_size_override("font_size", 24)
	dica.add_theme_color_override("font_color", Color(0.6, 0.75, 0.68, 0.6))
	add_child(dica)

func _botao(texto: String, y: float, acao: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.position = Vector2(760, y)
	b.custom_minimum_size = Vector2(400, 80)
	b.add_theme_font_size_override("font_size", 36)
	b.pressed.connect(acao)
	add_child(b)

func _comecar(novo: bool) -> void:
	if novo:
		GameState.new_game()
	else:
		GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump") or event.is_action_pressed("pause"):
		_comecar(not GameState.continue_game())
