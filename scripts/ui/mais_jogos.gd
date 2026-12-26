extends Control
## "Mais jogos", no titulo: os outros jogos da Bentevi Apps (data/jogos.json).
## O mesmo conteudo esta na Quitanda, na Rota, no Bentevi e nos tres jogos de logica: ao mudar aqui, mudar la.

signal fechado

const DADOS := "res://data/jogos.json"
const ICONES := "res://assets/art/jogos/%s.png"
const CREME := Color(1.0, 0.92, 0.65)
const VERDE := Color(0.75, 0.9, 0.8, 0.9)

static func jogos() -> Array:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(DADOS))
	return lido if lido is Array else []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.05, 0.05, 0.88)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	centro.add_child(col)
	var topo := HBoxContainer.new()
	col.add_child(topo)
	var nomes := VBoxContainer.new()
	nomes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(nomes)
	nomes.add_child(_texto("Mais jogos", 56, CREME))
	nomes.add_child(_texto("Outros jogos feitos pela Bentevi Apps.", 28, VERDE))
	var voltar := _botao("Voltar", Vector2(260, 110))
	voltar.pressed.connect(func(): fechado.emit())
	topo.add_child(voltar)
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 22)
	grade.add_theme_constant_override("v_separation", 20)
	col.add_child(grade)
	for j in jogos():
		grade.add_child(_cartao(j))
	voltar.grab_focus.call_deferred()   # o gamepad comeca no Voltar

func _cartao(j: Dictionary) -> Control:
	var caixa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.17, 0.17, 0.95)
	estilo.set_corner_radius_all(20)
	estilo.set_content_margin_all(20)
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.custom_minimum_size = Vector2(840, 0)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 24)
	caixa.add_child(linha)
	var icone := TextureRect.new()
	icone.texture = load(ICONES % j["id"])
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.custom_minimum_size = Vector2(150, 150)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(icone)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(textos)
	textos.add_child(_texto(j["nome"], 36, CREME))
	textos.add_child(_texto(j["situacao"], 24, VERDE))
	var t := _texto(j["texto"], 28, Color(0.94, 0.95, 0.9))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	textos.add_child(t)
	if j.has("loja"):
		var b := _botao("Ver na Google Play", Vector2(360, 96))
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func(): Plataforma.abrir_loja(j["loja"]))
		textos.add_child(b)
	return caixa

func _texto(t: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l

func _botao(t: String, tamanho: Vector2) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = tamanho
	b.add_theme_font_size_override("font_size", 32)
	return b
