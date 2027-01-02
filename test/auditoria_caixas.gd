extends Node2D
## Demonstracao (nao e teste): compara o tamanho da arte de cada bicho (pixels opacos, na escala do jogo)
## com o corpo de colisao. Uso: godot --headless res://test/auditoria_caixas.tscn
func _ready() -> void:
	var dir := DirAccess.open("res://scripts/enemies")
	var nomes: Array = []
	for f in dir.get_files():
		if f.ends_with(".gd") and f not in ["bicho.gd", "desfecho.gd"]:
			nomes.append(f)
	nomes.sort()
	print("bicho | corpo WxH | arte opaca WxH (pose parada/ref) | folga x | folga y")
	for f in nomes:
		var sc = load("res://scripts/enemies/" + f)
		if sc == null or not sc.can_instantiate():
			continue
		var n = sc.new()
		if not (n is CharacterBody2D) or not n.get("tamanho"):
			n.free()
			continue
		add_child(n)
		await get_tree().process_frame
		var sp: Sprite2D = n.sprite
		if sp == null or sp.texture == null:
			print(f, " | sem arte")
		else:
			var cx: Rect2 = Pes.caixa(sp.texture)
			var w: float = cx.size.x * sp.scale.x
			var h: float = cx.size.y * sp.scale.y
			var t: Vector2 = n.tamanho
			print("%s | %dx%d | %dx%d | %+d | %+d" % [f, t.x, t.y, w, h, w - t.x, h - t.y])
		n.queue_free()
	get_tree().quit()
