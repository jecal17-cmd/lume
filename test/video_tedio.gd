extends Node2D
## Demonstracao (nao e teste): grava o tedio para um video. Uso (com xvfb):
## godot --rendering-driver opengl3 --write-movie /tmp/t.avi --fixed-fps 30 --resolution 960x540 res://test/video_tedio.tscn -- --ocioso=24.5 --seg=9 --retorno=6
## --ocioso=S: segundos de espera ja cumpridos (24.5 = 0,5 s antes de um estagio novo); --retorno=T: mexe no segundo T; --seg=N: duracao

func _arg(n: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return d

func _ready() -> void:
	var nivel := Node2D.new()
	nivel.set_script(preload("res://scripts/levels/level_builder.gd"))
	add_child(nivel)
	var player = load("res://scenes/player/player.tscn").instantiate()
	player.position = Vector2(200.0, 900.0)
	add_child(player)
	nivel.definir_alvo(player)
	for i in 60:
		await get_tree().physics_frame
	player._tedio.ocioso = float(_arg("ocioso", "0"))
	var quadros := int(float(_arg("seg", "8")) * 30.0)
	var retorno := int(float(_arg("retorno", "-1")) * 30.0)
	for i in quadros:
		if i == retorno:
			player._tedio.atualizar(0.001, true, true)
		await get_tree().process_frame
	get_tree().quit()
