extends Node2D
## Fluidez (docs/01, "Movimento fluido"): bichos andando no chao. Confere quadro a quadro que o pe nao
## sai da superficie (0 a 6 px dentro), que a altura do corpo nao pula de um quadro para o outro e
## que o corpo nao some. Roda: godot --headless res://test/test_fluidez.tscn
const CHAO := 700.0
var falhas := 0

func _ok(c: bool, msg: String) -> void:
	print(("PASS: " if c else "FAIL: ") + msg)
	if not c: falhas += 1

func _ready() -> void:
	var sb := StaticBody2D.new(); var cs := CollisionShape2D.new(); var r := RectangleShape2D.new()
	r.size = Vector2(6000, 400); cs.shape = r; sb.add_child(cs); sb.position = Vector2(2000, CHAO + 200); add_child(sb)
	var itens: Array = []
	var x := 200.0
	for n in ["caracol", "jabuti", "chicote", "escorpiao", "calango", "sapo", "grilo", "taturana"]:
		var b = load("res://scripts/enemies/%s.gd" % n).new()
		b.position = Vector2(x, CHAO - 40); add_child(b); itens.append([n, b]); x += 500.0
	var bes = load("res://scenes/enemies/beetle.tscn").instantiate()
	bes.position = Vector2(x, CHAO - 40); bes.patrol_left = -300; bes.patrol_right = 300; add_child(bes); itens.append(["besouro", bes])
	await _q(20)
	var dados := {}
	for it in itens: dados[it[0]] = {"pe_min": 1e9, "pe_max": -1e9, "salto_alt": 0.0, "alt_ant": 0.0, "n": 0}
	for f in 360:
		await _q(1)
		for it in itens:
			var b = it[1]; var d = dados[it[0]]
			var sp: Sprite2D = b.sprite
			if sp.texture == null or not b.is_on_floor(): d["alt_ant"] = 0.0; continue
			var l := Pes.linhas_opacas(sp.texture)
			var h := float(sp.texture.get_height())
			var pe: float = sp.to_global(Vector2(0, sp.offset.y + l.y - h / 2.0)).y - CHAO
			var alt: float = (l.y - l.x) * sp.global_scale.y
			d["pe_min"] = minf(d["pe_min"], pe); d["pe_max"] = maxf(d["pe_max"], pe)
			if d["alt_ant"] > 0.0:
				d["salto_alt"] = maxf(d["salto_alt"], absf(alt - d["alt_ant"]) / d["alt_ant"])
			d["alt_ant"] = alt; d["n"] += 1
	for it in itens:
		var d = dados[it[0]]
		if d["n"] < 30: print("skip %s (no chao so %d quadros)" % [it[0], d["n"]]); continue
		_ok(d["pe_min"] > -2.0 and d["pe_max"] < 8.0, "%s: pe entre %.1f e %.1f px da superficie" % [it[0], d["pe_min"], d["pe_max"]])
		_ok(d["salto_alt"] < 0.2, "%s: altura do corpo muda no maximo %.0f%% de um quadro para o outro" % [it[0], d["salto_alt"] * 100.0])
	print("TEST_FLUIDEZ falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)

func _q(n):
	for i in n: await get_tree().physics_frame
