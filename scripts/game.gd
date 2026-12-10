extends Node2D
## Monta o jogo: fundo em parallax, nivel (Raizes), jogador e HUD.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")

var player: Player
var spawn_pos := Vector2.ZERO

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
	var far := ParallaxLayer.new()
	far.motion_scale = Vector2(0.15, 0.4)
	far.motion_mirroring = Vector2(1920, 0)
	var far_s := Sprite2D.new()
	far_s.texture = preload("res://assets/art/bg_far.png")
	far_s.centered = false
	far_s.scale = Vector2(2.0, 2.2)
	far.add_child(far_s)
	pb.add_child(far)
	var mid := ParallaxLayer.new()
	mid.motion_scale = Vector2(0.45, 0.7)
	mid.motion_mirroring = Vector2(1920, 0)
	var mid_s := Sprite2D.new()
	mid_s.texture = preload("res://assets/art/bg_mid.png")
	mid_s.centered = false
	mid_s.scale = Vector2(2.0, 2.2)
	mid.add_child(mid_s)
	pb.add_child(mid)
