extends Control
## Vinheta Bentevi Apps (a mesma dos outros apps; arte no repositorio feira-viva).
## Inteira na primeira abertura do dia, 1,5 s nas outras. Um toque pula.

const VIDEO := preload("res://assets/video/vinheta_bentevi.ogv")
const FINAL := preload("res://assets/art/vinheta_bentevi_final.png")
const TITULO := "res://scenes/ui/title.tscn"
const REGISTRO := "user://vinheta.txt"   # dia da ultima vinheta inteira
const CURTA := 1.5

var _saiu := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color("fef5d8")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	var moldura := AspectRatioContainer.new()
	moldura.ratio = 16.0 / 9.0
	moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hoje := Time.get_date_string_from_system()
	if FileAccess.get_file_as_string(REGISTRO) != hoje:
		var f := FileAccess.open(REGISTRO, FileAccess.WRITE)
		if f:
			f.store_string(hoje)
		var v := VideoStreamPlayer.new()
		v.stream = VIDEO
		v.expand = true
		v.bus = "Efeitos"
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.finished.connect(_ir)
		moldura.add_child(v)
		v.play()
	else:
		var img := TextureRect.new()
		img.texture = FINAL
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		moldura.add_child(img)
		get_tree().create_timer(CURTA).timeout.connect(_ir)

func _unhandled_input(event: InputEvent) -> void:
	var toque: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	if toque or event.is_action_pressed("jump") or event.is_action_pressed("attack") \
			or event.is_action_pressed("whistle") or event.is_action_pressed("pause"):
		_ir()

func _ir() -> void:
	if _saiu or not is_inside_tree():
		return
	_saiu = true
	get_tree().change_scene_to_file.call_deferred(TITULO)
