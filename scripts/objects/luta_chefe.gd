extends Node2D
## Base das lutas de chefe das areas 4 em diante (docs/12): arena que fecha e abre, camera presa,
## progresso no HUD, reinicio do zero quando a Lume cai, final da area. Cada luta estende e escreve
## _preparar, _luta, _limpar e _final. Esperas sao canceladas pela geracao (_gen).

var arena_esq := 0.0
var arena_dir := 1920.0
var piso_y := 980.0
var dados: Dictionary = {}       # o bloco da luta no layout

var flag := ""                   # GameState.data[flag]: curado
var dicas := ["", ""]            # dica do HUD em cada fase
var arte_muro := ""              # arte das paredes da arena (sem ela, pedras desenhadas)
var pergunta := ""               # tela final da area
var ilustra := ""                # ilustracao da cena final
var entrada := 240.0             # quanto a Lume entra na arena antes de ela fechar

var estado := "espera"           # espera | fase1 | fase2 | ... | final | curado
var acertos := 0
var _rearmar := 0.0
var _gen := 0
var _player: Node2D
var _muros: Array = []

func _ready() -> void:
	_preparar()
	if GameState.data.get(flag, false):
		estado = "curado"
		_mostrar_curado()
	else:
		_muro(arena_dir)

## Para os filhos.
func _preparar() -> void:
	pass

func _mostrar_curado() -> void:
	pass

func _luta(_g: int) -> void:
	pass

func _limpar() -> void:
	pass

func _quadro_luta(_delta: float) -> void:
	pass

func _ao_assobiar() -> void:
	pass

func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
		_player.morreu.connect(_ao_morrer)
		_player.assobiou.connect(_ao_assobiar)
	_rearmar = maxf(0.0, _rearmar - delta)
	if estado == "espera" and _rearmar <= 0.0 and _player.global_position.x > arena_esq + entrada \
			and _player.global_position.x < arena_dir and absf(_player.global_position.y - piso_y) < 600.0:
		_iniciar()
	_quadro_luta(delta)
	queue_redraw()

func lutando() -> bool:
	return estado.begins_with("fase")

func _viva(g: int) -> bool:
	return g == _gen and is_inside_tree()

func _esperar(s: float, g: int) -> bool:
	await get_tree().create_timer(s, false).timeout
	return _viva(g)

func _quadro(g: int) -> bool:
	await get_tree().physics_frame
	return _viva(g)

func _progresso(fase: int, feitos: int) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.luta_progresso(fase, feitos, dicas[clampi(fase - 1, 0, dicas.size() - 1)])

func _iniciar() -> void:
	_gen += 1
	estado = "fase1"
	acertos = 0
	_muro(arena_esq)
	var nivel := get_parent()
	if nivel.has_method("travar_camera"):
		nivel.travar_camera(arena_esq)
	_progresso(1, 0)
	_luta(_gen)

func _ao_morrer() -> void:
	if not lutando():
		return
	_gen += 1
	estado = "espera"
	_rearmar = 2.0
	_progresso(0, 0)
	_abrir(arena_esq)
	_limpar()

## Conta uma bicada certa; ao fechar a fase, passa para a proxima ("fase1" -> "fase2" ... -> "final").
func _contar(precisa: int, fases: int) -> void:
	if not lutando():
		return
	acertos += 1
	var f := int(estado.trim_prefix("fase"))
	if acertos < precisa:
		_progresso(f, acertos)
		return
	acertos = 0
	if f >= fases:
		estado = "final"
		_progresso(0, 0)
	else:
		estado = "fase%d" % (f + 1)
		_progresso(f + 1, 0)

## O que fecha a arena: um corpo solido com a arte da area.
func _muro(x: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 420)
	cs.shape = r
	cs.position = Vector2(0, -210)
	sb.add_child(cs)
	sb.position = Vector2(x, piso_y)
	if arte_muro != "" and ResourceLoader.exists(arte_muro):
		var s := Sprite2D.new()
		s.texture = load(arte_muro)
		s.position = Vector2(0, -s.texture.get_height() / 2.0 + 10.0)
		sb.add_child(s)
	else:
		for i in 5:
			var p := Polygon2D.new()
			var w := 44.0 - i * 4.0
			p.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(-w + 8, -84), Vector2(w - 6, -80), Vector2(w, 0)])
			p.position = Vector2(sin(i * 2.1) * 8.0, -i * 80.0)
			p.color = Color(0.24, 0.27, 0.25).lightened(0.04 * (i % 3))
			sb.add_child(p)
	add_child(sb)
	sb.set_meta("x", x)
	_muros.append(sb)

func _abrir(x: float) -> void:
	for m in _muros.duplicate():
		if is_equal_approx(m.get_meta("x"), x):
			_muros.erase(m)
			m.get_child(0).set_deferred("disabled", true)
			var t := create_tween()
			t.tween_property(m, "modulate:a", 0.0, 0.5)
			t.parallel().tween_property(m, "position:y", piso_y + 60.0, 0.5)
			t.tween_callback(m.queue_free)
	var nivel := get_parent()
	if x == arena_esq and nivel.has_method("soltar_camera"):
		nivel.soltar_camera()

## Cena muda: a Lume para onde esta e o jogador assiste.
func _cena(sim: bool) -> void:
	_player.cena = sim
	if sim:
		_player.cena_x = _player.global_position.x

## Fim da luta: salva, abre a arena, mostra a ilustracao e a pergunta da area.
func _encerrar() -> void:
	GameState.data[flag] = true
	GameState.save_game()
	_cena(false)
	estado = "curado"
	_abrir(arena_esq)
	_abrir(arena_dir)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	if ilustra != "" and ResourceLoader.exists(ilustra):
		hud.mostrar_lembranca([], load(ilustra))
		await hud.lembranca_fechada
	if pergunta != "":
		hud.mostrar_final(pergunta)
