extends Node2D
## Monta o jogo: fundo em parallax, nivel da area atual (data/areas.json), jogador e HUD.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const MUSICA_PADRAO := "res://assets/audio/musica_raizes_placeholder.ogg"  # placeholder (regra 4)
const FADE_AREA := 0.45   # s de preto ao passar de uma area para outra

const Geometria = preload("res://scripts/systems/geometria.gd")

var player: Player
var editor: Node        # editor de geometria (docs/20): ver e mexer nas colisoes pelo celular
var nivel: Node2D
var spawn_pos := Vector2.ZERO
var _mat_fundo: ShaderMaterial
var _musica_atual := ""
var _trocando := false
var _manha := false              # final feito: a floresta acordou

func _ready() -> void:
	add_to_group("jogo")
	_montar_fundo()
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	Geometria.aplicar_formas(player, "lume", Geometria.formas_todas())   # corpo da Lume editado no editor de geometria
	editor = preload("res://scripts/ui/editor_geometria.gd").new()
	editor.name = "EditorGeometria"
	add_child(editor)
	editor.iniciar(self)
	_montar_nivel()
	var ck: String = GameState.data.get("checkpoint_id", "")
	if ck != "" and GameState.continue_game() and GameState.data.get("checkpoint_area", "") == GameState.area():
		player.colocar_em(GameState.get_checkpoint_pos())
	else:
		player.colocar_em(spawn_pos)
	player.morreu.connect(_ao_morrer)
	var hud = HUD_SCENE.instantiate()
	add_child(hud)
	player.light_changed.connect(hud.atualizar_luz)
	hud.atualizar_luz(player.light, player.max_light)
	nivel.definir_alvo(player)
	_tocar_musica()
	_fade_entrada()
	if GameState.data.get("final_feito", false):
		amanhecer(0.0)
	if GameState.data.get("bolha_canto", false) and not GameState.data.get("final_feito", false):
		seguir_bolha(player.global_position)

## Depois do final a floresta fica acesa: luz quente por cima de tudo e todas as flores em brasa.
func amanhecer(dur: float) -> void:
	if get_node_or_null("Manha") != null:
		return
	_manha = true
	var camada := CanvasLayer.new()
	camada.name = "Manha"
	camada.layer = 2
	add_child(camada)
	var r := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1.0, 0.72, 0.4, 0.42), Color(1.0, 0.85, 0.55, 0.16)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	r.material = m
	camada.add_child(r)
	if dur > 0.0:
		r.modulate.a = 0.0
		create_tween().tween_property(r, "modulate:a", 1.0, dur)

## A bolha que nao abre acompanha a Lume por todas as areas ate a Fenda (docs/15).
func seguir_bolha(de: Vector2) -> void:
	var b := Area2D.new()
	b.set_script(preload("res://scripts/objects/bolha_canto.gd"))
	b.seguindo = true
	add_child.call_deferred(b)
	b.position = de

## Monta o nivel da area atual (GameState.area()) a partir do layout dela (data/areas.json).
func _montar_nivel() -> void:
	var info := GameState.info_area()
	if info.is_empty():   # area desconhecida (save antigo ou dado errado): volta as Raizes
		GameState.data["area"] = GameState.AREA_INICIAL
		info = GameState.info_area()
	nivel = Node2D.new()
	nivel.name = "Nivel"
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	nivel.caminho_layout = info.get("layout", "res://data/raizes_layout.json")
	add_child(nivel)
	move_child(nivel, player.get_index())   # o nivel fica atras da Lume
	spawn_pos = nivel.chamar_ponto_spawn()

## Passa para outra area (porta de area, ou renascer num Pouso de outra area):
## escurece, desmonta o nivel, monta o da area nova e poe a Lume em pos.
func trocar_area(area: String, pos: Vector2) -> void:
	if _trocando or GameState.info_area(area).is_empty():
		return
	_trocando = true
	editor.fechar()
	var camada := _cortina()
	var r: ColorRect = camada.get_child(0)
	r.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(r, "modulate:a", 1.0, FADE_AREA)
	await t.finished
	GameState.set_area(area)
	if nivel.camera != null:
		nivel.camera.queue_free()
	remove_child(nivel)
	nivel.queue_free()
	_montar_nivel()
	player.colocar_em(pos)
	nivel.definir_alvo(player)
	_tocar_musica()
	var t2 := create_tween()
	t2.tween_property(r, "modulate:a", 0.0, FADE_AREA)
	t2.tween_callback(camada.queue_free)
	_trocando = false

func _process(_delta: float) -> void:
	# as flores do fundo reacendem perto da lamparina; menos luz, menos brasa
	if player == null or _mat_fundo == null:
		return
	var tela := get_viewport_rect().size
	_mat_fundo.set_shader_parameter("lampada", player.get_global_transform_with_canvas().origin / tela)
	_mat_fundo.set_shader_parameter("raio", 3.0 if _manha else 0.1 + 0.22 * player.light / float(player.max_light))
	_mat_fundo.set_shader_parameter("aspecto", tela.x / tela.y)

func _tocar_musica() -> void:
	# musica da area em loop (o arquivo ja vem com a emenda cruzada); area sem musica fica em silencio
	var caminho: String = GameState.info_area().get("musica", MUSICA_PADRAO)
	var m: AudioStreamPlayer = get_node_or_null("Musica")
	if m == null:
		m = AudioStreamPlayer.new()
		m.name = "Musica"
		m.volume_db = -6.0
		m.bus = "Musica"
		add_child(m)
	var tr := get_node_or_null("Trilha")
	if tr == null:
		tr = preload("res://scripts/systems/trilha.gd").new()
		tr.name = "Trilha"
		add_child(tr)
	tr.entrar_area()
	var ar := get_node_or_null("Ambiente")
	if ar == null:
		ar = preload("res://scripts/systems/ambiente.gd").new()
		ar.name = "Ambiente"
		add_child(ar)
	ar.entrar_area()
	var pf := get_node_or_null("Profundidade")
	if pf == null:
		pf = preload("res://scripts/systems/profundidade.gd").new()
		pf.name = "Profundidade"
		add_child(pf)
	pf.entrar_area()
	if caminho == _musica_atual and m.playing:
		return
	_musica_atual = caminho
	m.stop()
	if caminho == "":
		m.stream = null
		return
	m.stream = load(caminho)
	m.stream.loop = true
	m.play()

func _cortina() -> CanvasLayer:
	var camada := CanvasLayer.new()
	camada.layer = 30
	add_child(camada)
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(r)
	return camada

func _fade_entrada() -> void:
	# entra no jogo vindo do preto, com calma
	var camada := _cortina()
	var r: ColorRect = camada.get_child(0)
	var t := create_tween()
	t.tween_property(r, "modulate:a", 0.0, 1.1)
	t.tween_callback(camada.queue_free)

func _ao_morrer() -> void:
	await get_tree().create_timer(0.6).timeout
	# renasce no ultimo Pouso, mantendo itens e ecos (o Pouso pode ser de outra area)
	var ck: String = GameState.data.get("checkpoint_id", "")
	var area_ck: String = GameState.data.get("checkpoint_area", GameState.area())
	if ck != "" and area_ck != GameState.area():
		await trocar_area(area_ck, GameState.get_checkpoint_pos())
	player.colocar_em(GameState.get_checkpoint_pos() if ck != "" else spawn_pos)
	player.restaurar_luz()
	player._invuln = 1.5

func _montar_fundo() -> void:
	var pb := ParallaxBackground.new()
	pb.scroll_base_scale = Vector2(1, 1)
	add_child(pb)
	_mat_fundo = ShaderMaterial.new()
	_mat_fundo.shader = preload("res://assets/art/flores_apagadas.gdshader")
	# 4 camadas: ceu com a Lua (mais distante) -> penhascos/cachoeiras ->
	# silhuetas de mata -> cortina de cipos em primeiro plano.
	# Cada uma se move numa velocidade diferente, dando profundidade real.
	var camadas := [
		{"tex": "res://assets/art/bg_sky.png", "escala_mov": Vector2(0.06, 0.6)},
		{"tex": "res://assets/art/bg_far.png", "escala_mov": Vector2(0.22, 0.75)},
		{"tex": "res://assets/art/bg_mid.png", "escala_mov": Vector2(0.5, 0.9)},
		{"tex": "res://assets/art/bg_near.png", "escala_mov": Vector2(0.85, 1.0)},
	]
	for cfg in camadas:
		var layer := ParallaxLayer.new()
		layer.motion_scale = cfg["escala_mov"]
		# Espelha a textura a cada 2 tiles (normal + invertida) para
		# esconder a emenda entre repeticoes.
		layer.motion_mirroring = Vector2(3840, 0)
		var s := Sprite2D.new()
		s.texture = load(cfg["tex"])
		s.centered = false
		s.scale = Vector2(2.0, 2.2)
		s.material = _mat_fundo
		layer.add_child(s)
		var s2 := Sprite2D.new()
		s2.texture = s.texture
		s2.centered = false
		s2.position.x = 3840
		s2.scale = Vector2(-2.0, 2.2)
		s2.material = _mat_fundo
		layer.add_child(s2)
		pb.add_child(layer)
