extends Node2D
## Monta o jogo: fundo em parallax, nivel (Raizes), jogador e HUD.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const MUSICA: AudioStreamOggVorbis = preload("res://assets/audio/musica_raizes_placeholder.ogg")  # placeholder (regra 4)

var player: Player
var spawn_pos := Vector2.ZERO
var _mat_fundo: ShaderMaterial

func _ready() -> void:
	_montar_fundo()
	var level = Node2D.new()
	level.name = "Raizes"
	level.set_script(preload("res://scripts/levels/level_builder.gd"))
	add_child(level)
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	var spawn = level.chamar_ponto_spawn()
	spawn_pos = spawn
	var ck: String = GameState.data.get("checkpoint_id", "")
	if ck != "" and GameState.continue_game():
		player.global_position = GameState.get_checkpoint_pos()
	else:
		player.global_position = spawn
	player.morreu.connect(_ao_morrer)
	var hud = HUD_SCENE.instantiate()
	add_child(hud)
	player.light_changed.connect(hud.atualizar_luz)
	hud.atualizar_luz(player.light, player.max_light)
	level.definir_alvo(player)
	_tocar_musica()
	_fade_entrada()

func _process(_delta: float) -> void:
	# as flores do fundo reacendem perto da lamparina; menos luz, menos brasa
	if player == null or _mat_fundo == null:
		return
	var tela := get_viewport_rect().size
	_mat_fundo.set_shader_parameter("lampada", player.get_global_transform_with_canvas().origin / tela)
	_mat_fundo.set_shader_parameter("raio", 0.1 + 0.22 * player.light / float(player.max_light))
	_mat_fundo.set_shader_parameter("aspecto", tela.x / tela.y)

func _tocar_musica() -> void:
	# ambiencia das Raizes em loop (o arquivo ja vem com a emenda cruzada)
	var m := AudioStreamPlayer.new()
	m.name = "Musica"
	m.stream = MUSICA
	m.stream.loop = true
	m.volume_db = -6.0
	m.bus = "Musica"
	add_child(m)
	m.play()

func _fade_entrada() -> void:
	# entra no jogo vindo do preto, com calma
	var camada := CanvasLayer.new()
	camada.layer = 30
	add_child(camada)
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(r)
	var t := create_tween()
	t.tween_property(r, "modulate:a", 0.0, 1.1)
	t.tween_callback(camada.queue_free)

func _ao_morrer() -> void:
	await get_tree().create_timer(0.6).timeout
	# renasce no ultimo Pouso, mantendo itens e ecos
	var ck: String = GameState.data.get("checkpoint_id", "")
	player.global_position = GameState.get_checkpoint_pos() if ck != "" else spawn_pos
	player.velocity = Vector2.ZERO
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
