extends Node2D
## Demonstracao (nao e teste): bichos andando e pulando lado a lado, para conferir a fluidez (docs/01).
## Grava com: xvfb-run -a godot --rendering-driver opengl3 --write-movie /tmp/x.avi --fixed-fps 60 res://test/demo_fluidez.tscn
const CHAO := 700.0
var cam: Camera2D
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.1, 0.16, 0.18))
	var chao := Polygon2D.new()
	chao.polygon = PackedVector2Array([Vector2(-500, CHAO), Vector2(4000, CHAO), Vector2(4000, CHAO + 400), Vector2(-500, CHAO + 400)])
	chao.texture = load("res://assets/art/tile_chao.png")
	chao.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var uv := PackedVector2Array()
	for q in chao.polygon: uv.append(q - Vector2(0, CHAO))
	chao.uv = uv
	add_child(chao)
	var sb := StaticBody2D.new(); var cs := CollisionShape2D.new(); var r := RectangleShape2D.new()
	r.size = Vector2(4500, 400); cs.shape = r; sb.add_child(cs); sb.position = Vector2(1750, CHAO + 200); add_child(sb)
	cam = Camera2D.new(); cam.position = Vector2(200, 560); cam.zoom = Vector2(2.0, 2.0); add_child(cam); cam.make_current()
	var lista := ["caracol", "jabuti", "chicote", "escorpiao", "calango", "grilo", "sapo", "taturana"]
	var x := 200.0
	for n in lista:
		var b = load("res://scripts/enemies/%s.gd" % n).new()
		b.position = Vector2(x, CHAO - 40)
		add_child(b)
		x += 380.0
	var lume = load("res://scenes/player/player.tscn").instantiate()
	lume.position = Vector2(-300, CHAO - 50); add_child(lume)
	lume._invuln = 999.0
	await _q(30)
	for i in 900:
		cam.position.x = lerpf(200.0, x - 380.0, float(i) / 900.0)
		await _q(1)
	get_tree().quit()
func _q(n):
	for i in n: await get_tree().physics_frame
