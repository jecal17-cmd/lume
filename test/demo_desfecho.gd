extends Node2D
## Demonstracao (nao e teste): a Lume bica um sapo e um besouro ate derrubar.
## Grava com: godot --rendering-driver opengl3 --write-movie /tmp/x.png res://test/demo_desfecho.tscn
const CHAO := 700.0
var player
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.16, 0.18))
	var chao := Polygon2D.new()
	chao.polygon = PackedVector2Array([Vector2(-500, CHAO), Vector2(3000, CHAO), Vector2(3000, CHAO + 400), Vector2(-500, CHAO + 400)])
	chao.texture = load("res://assets/art/tile_chao.png")
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var uv := PackedVector2Array()
	for q in chao.polygon: uv.append(q - Vector2(0, CHAO))
	chao.uv = uv
	add_child(chao)
	var sb := StaticBody2D.new(); var cs := CollisionShape2D.new(); var r := RectangleShape2D.new()
	r.size = Vector2(3500, 400); cs.shape = r; sb.add_child(cs); sb.position = Vector2(1250, CHAO + 200); add_child(sb)
	var cam := Camera2D.new(); cam.position = Vector2(760, 560); cam.zoom = Vector2(1.6, 1.6); add_child(cam); cam.make_current()
	player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(560, CHAO - 50); add_child(player)
	var sapo = load("res://scripts/enemies/sapo.gd").new(); sapo.position = Vector2(700, CHAO - 40); add_child(sapo)
	var bes = load("res://scenes/enemies/beetle.tscn").instantiate(); bes.position = Vector2(1000, CHAO - 40); bes.patrol_left = -1; bes.patrol_right = 1; add_child(bes)
	await _q(30)
	for i in 3:
		player.facing = 1; player._attack_cd = 0.0; player._invuln = 0.0
		player.global_position.x = sapo.global_position.x - 70 if is_instance_valid(sapo) else player.global_position.x
		player._atacar()
		await _q(28)
	await _q(30)
	player.global_position.x = 900
	for i in 2:
		player.facing = 1; player._attack_cd = 0.0; player._invuln = 0.0
		if is_instance_valid(bes): player.global_position.x = bes.global_position.x - 70
		player._atacar()
		await _q(28)
	await _q(140)
	get_tree().quit()
func _q(n):
	for i in n: await get_tree().physics_frame
