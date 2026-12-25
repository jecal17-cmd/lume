extends Node
## Editor de geometria dentro do jogo (docs/20-editor-geometria.md).
## Ver: desenha por cima da arte tudo o que colide ou fere (chao, paredes, plataformas, agua, corpo e area de dano
## da Lume e dos bichos, gatilhos). Editar: pausa o jogo e deixa mexer por toque nos retangulos e poligonos do layout
## (blocos, solidos, aguas) e no tamanho/posicao dos corpos da Lume e dos bichos. Cada mudanca e salva no aparelho
## (user://) e pode ser copiada como texto para aplicar ao jogo (tools/aplicar_geometria.py).
## Excecao consciente a regra 5 (entrada so por acoes): e uma ferramenta de desenvolvimento e precisa do ponteiro.

const Geo = preload("res://scripts/systems/geometria.gd")
const LUME_TIPO := "lume"
const ALCA := 46.0          # raio de toque das alcas, em pixels de tela
const MIN_TAM := 8.0
const ZOOM_MIN := 0.12
const ZOOM_MAX := 3.0

const C_FISICO := Color(1.0, 0.2, 0.8, 0.95)       # chao, paredes e plataformas
const C_VAZADO := Color(0.25, 1.0, 1.0, 0.95)      # plataforma que se atravessa por baixo
const C_AGUA := Color(0.3, 0.55, 1.0, 0.95)
const C_LUME := Color(0.3, 1.0, 0.4, 1.0)
const C_ATAQUE := Color(0.55, 0.95, 1.0, 1.0)
const C_CORPO := Color(1.0, 0.6, 0.15, 1.0)
const C_DANO := Color(1.0, 0.15, 0.15, 1.0)
const C_GATILHO := Color(1.0, 0.95, 0.2, 0.9)
const C_SEL := Color(1.0, 1.0, 1.0, 1.0)

var jogo: Node
var modo := 0                       # 0 fechado, 1 ver, 2 editar
var _overlay: Node2D
var _ui: CanvasLayer
var _barra_ver: Control
var _legenda: Control
var _barra_top: Control
var _barra_bot: Control
var _info: Label
var _texto: Control
var _texto_edit: TextEdit
var _btn_vazado: Button
var _btn_ponto: Button
var _btn_apagar: Button
var _btn_zerar: Button
var _zerar_ate := 0

var _itens: Array = []              # {tipo, ref, no}
var _formas: Array = []             # CollisionShape2D que nao sao do layout (Lume, bichos, gatilhos)
var _formas_ed: Dictionary = {}     # chave -> {tam, pos, orig_tam, orig_pos}
var _rescan_t := 0.0
var _sel := -1
var _sel_forma: CollisionShape2D
var _sel_ponto := -1
var _toques := {}
var _arrasto := {}
var _pinca_dist := 0.0
var _desfazer: Array = []
var _cam: Camera2D
var _cam_salva := {}
var _msg := ""

func iniciar(j: Node) -> void:
	jogo = j
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("editor_geometria")
	_formas_ed = Geo.ler(Geo.FORMAS_USER)

# ---------------------------------------------------------------- abrir e fechar

func abrir_ver() -> void:
	if jogo == null or jogo.get("nivel") == null:
		return
	if modo == 2:
		_sair_edicao()
	modo = 1
	_montar_ui()
	_montar_overlay()
	_coletar_itens()
	_escanear()
	_barra_ver.visible = true
	_legenda.visible = true
	_barra_top.visible = false
	_barra_bot.visible = false
	_info.visible = false
	_overlay.visible = true

func fechar() -> void:
	if modo == 2:
		_sair_edicao()
	modo = 0
	if _overlay != null:
		_overlay.visible = false
	if _ui != null:
		for c in [_barra_ver, _legenda, _barra_top, _barra_bot, _info, _texto]:
			c.visible = false
	_itens.clear()
	_formas.clear()
	_sel = -1
	_sel_forma = null

func abrir_edicao() -> void:
	if jogo == null or jogo.get("nivel") == null:
		return
	if modo == 0:
		abrir_ver()
	modo = 2
	_barra_ver.visible = false
	_legenda.visible = false
	_barra_top.visible = true
	_barra_bot.visible = true
	_info.visible = true
	_toques.clear()
	_arrasto.clear()
	_desfazer.clear()
	jogo.get_tree().call_group("hud", "_mostrar_toque", false)
	jogo.get_tree().call_group("hud", "set", "visible", false)
	var nivel: Node2D = jogo.nivel
	_cam = nivel.camera
	if _cam != null:
		_cam_salva = {"zoom": _cam.zoom, "l": _cam.limit_left, "r": _cam.limit_right, "t": _cam.limit_top,
			"b": _cam.limit_bottom, "suave": _cam.position_smoothing_enabled, "modo": _cam.process_mode}
		var onde := _cam.get_screen_center_position()
		_cam.process_mode = Node.PROCESS_MODE_ALWAYS
		_cam.position_smoothing_enabled = false
		_cam.limit_left = -100000000
		_cam.limit_right = 100000000
		_cam.limit_top = -100000000
		_cam.limit_bottom = 100000000
		_cam.top_level = true
		_cam.global_position = onde
		_cam.zoom = Vector2(0.6, 0.6)
	jogo.get_tree().paused = true
	_atualizar_info()

func _sair_edicao() -> void:
	_toques.clear()
	_arrasto.clear()
	if _cam != null and is_instance_valid(_cam):
		_cam.top_level = false
		_cam.position = Vector2.ZERO
		_cam.zoom = _cam_salva["zoom"]
		_cam.limit_left = _cam_salva["l"]
		_cam.limit_right = _cam_salva["r"]
		_cam.limit_top = _cam_salva["t"]
		_cam.limit_bottom = _cam_salva["b"]
		_cam.position_smoothing_enabled = _cam_salva["suave"]
		_cam.process_mode = _cam_salva["modo"]
		_cam.reset_smoothing()
	_cam = null
	jogo.get_tree().paused = false
	jogo.get_tree().call_group("hud", "set", "visible", true)
	jogo.get_tree().call_group("hud", "_mostrar_toque", DisplayServer.is_touchscreen_available())
	modo = 1
	if _barra_ver != null:
		_barra_ver.visible = true
		_legenda.visible = true
		_barra_top.visible = false
		_barra_bot.visible = false
		_info.visible = false
		_texto.visible = false

# ---------------------------------------------------------------- dados

func _coletar_itens() -> void:
	_itens.clear()
	for n in jogo.nivel.get_children():
		if not n.has_meta("geo"):
			continue
		var g: Array = n.get_meta("geo")
		var ref: Dictionary = g[1]
		if not ref.has("_orig"):
			if g[0] == "solido":
				ref["_orig"] = ref["pontos"].duplicate(true)
				ref["_vazado0"] = ref.get("vazado", false)
			else:
				ref["_orig"] = Geo.rect_de(ref).duplicate()
		_itens.append({"tipo": g[0], "ref": ref, "no": n})

func _escanear() -> void:
	_formas.clear()
	var raizes: Array = [jogo.nivel, jogo.player]
	for r in raizes:
		if r != null:
			_varrer(r)
	_rescan_t = 0.0

func _varrer(n: Node) -> void:
	for c in n.get_children():
		if c is CollisionShape2D or c is CollisionPolygon2D:
			var dono := c.get_parent()
			if dono != null and not dono.has_meta("geo") and not dono.is_in_group("fisica_da_cena"):
				_formas.append(c)
				if c is CollisionShape2D and not c.has_meta("orig_tam") and Geo.editavel(c):
					c.set_meta("orig_tam", Geo.tamanho(c))
					c.set_meta("orig_pos", c.position)
		_varrer(c)

func _raiz_de(s: Node) -> Node:
	var n := s.get_parent()
	while n != null:
		if n.is_in_group("player") or n.is_in_group("inimigos"):
			return n
		n = n.get_parent()
	return null

func _tipo_de(raiz: Node) -> String:
	if raiz.is_in_group("player"):
		return LUME_TIPO
	var sc = raiz.get_script()
	return sc.resource_path.get_file().get_basename() if sc != null else raiz.name

func _editavel(s: CollisionShape2D) -> bool:
	return Geo.editavel(s) and _raiz_de(s) != null

func _rect_item(it: Dictionary) -> Rect2:
	var r: Array = Geo.rect_de(it["ref"])
	return Rect2(r[0], r[1], r[2], r[3])

func _pts_item(it: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in it["ref"]["pontos"]:
		pts.append(Vector2(p[0], p[1]))
	return pts

func _apagado(it: Dictionary) -> bool:
	return it["ref"].get("_apagado", false)

# ---------------------------------------------------------------- estado, desfazer, salvar

func _estado(it: Dictionary) -> Dictionary:
	var ref: Dictionary = it["ref"]
	if it["tipo"] == "solido":
		return {"p": ref["pontos"].duplicate(true), "v": ref.get("vazado", false), "a": ref.get("_apagado", false)}
	return {"r": Geo.rect_de(ref).duplicate(), "a": ref.get("_apagado", false)}

func _restaurar(it: Dictionary, st: Dictionary) -> void:
	var ref: Dictionary = it["ref"]
	if it["tipo"] == "solido":
		ref["pontos"] = st["p"].duplicate(true)
		ref["vazado"] = st["v"]
	else:
		Geo.rect_em(ref, st["r"])
	if st["a"]:
		ref["_apagado"] = true
	else:
		ref.erase("_apagado")
	_sincronizar(it)

func _snap() -> void:
	var estados: Array = []
	for it in _itens:
		estados.append(_estado(it))
	_desfazer.append({"itens": estados, "formas": _formas_ed.duplicate(true)})
	if _desfazer.size() > 60:
		_desfazer.pop_front()

func desfazer() -> void:
	if _desfazer.is_empty():
		_msg = "Nada para desfazer."
		_atualizar_info()
		return
	var s: Dictionary = _desfazer.pop_back()
	for i in _itens.size():
		if i < s["itens"].size():
			_restaurar(_itens[i], s["itens"][i])
		else:   # criado depois do ponto: some
			_itens[i]["ref"]["_apagado"] = true
			_sincronizar(_itens[i])
	_formas_ed = s["formas"]
	for sh in _formas:
		if sh is CollisionShape2D and _editavel(sh) and sh.has_meta("orig_tam"):
			var k := _chave(sh)
			if _formas_ed.has(k):
				var f: Dictionary = _formas_ed[k]
				_definir_forma(sh, Vector2(f["tam"][0], f["tam"][1]), Vector2(f["pos"][0], f["pos"][1]))
			else:
				_definir_forma(sh, sh.get_meta("orig_tam"), sh.get_meta("orig_pos"))
	_salvar()
	_msg = "Desfeito."
	_atualizar_info()

func _chave(s: CollisionShape2D) -> String:
	var raiz := _raiz_de(s)
	return Geo.chave(raiz, _tipo_de(raiz), s)

func _definir_forma(s: CollisionShape2D, tam: Vector2, pos: Vector2) -> void:
	Geo.definir(s, tam, pos)

func _sincronizar(it: Dictionary) -> void:
	var ref: Dictionary = it["ref"]
	var no: Node = it["no"]
	if not is_instance_valid(no):
		return
	match it["tipo"]:
		"bloco":
			var r := _rect_item(it)
			no.position = r.position
			for c in no.get_children():
				if c is CollisionShape2D:
					c.shape.size = r.size
					c.position = r.size / 2.0
					break
		"agua":
			var r2 := _rect_item(it)
			no.position = r2.position
			no.set("tamanho", r2.size)
			for c in no.get_children():
				if c is CollisionShape2D:
					var af: float = no.get("AFUNDA") if no.get("AFUNDA") != null else 24.0
					c.shape.size = Vector2(r2.size.x, maxf(r2.size.y - af, 1.0))
					c.position = Vector2(r2.size.x / 2.0, af + (r2.size.y - af) / 2.0)
					break
			no.queue_redraw()
		"solido":
			for c in no.get_children():
				if c is CollisionPolygon2D:
					c.polygon = _pts_item(it)
					c.one_way_collision = ref.get("vazado", false)
					break
	Geo.apagar(no, ref.get("_apagado", false))

func exportar() -> Dictionary:
	var d := {"versao": 1, "area": GameState.area(), "layout": jogo.nivel.caminho_layout,
		"blocos": [], "solidos": [], "solidos_novos": [], "aguas": []}
	for it in _itens:
		var ref: Dictionary = it["ref"]
		var ap: bool = ref.get("_apagado", false)
		match it["tipo"]:
			"solido":
				if ref.get("_novo", false):
					if not ap:
						d["solidos_novos"].append({"pontos": ref["pontos"], "vazado": ref.get("vazado", false)})
					continue
				var mudou: bool = not Geo.igual(ref["pontos"], ref["_orig"]) or ref.get("vazado", false) != ref.get("_vazado0", false)
				if mudou or ap:
					var e := {"orig": ref["_orig"], "novo": null if ap else ref["pontos"]}
					if ref.get("vazado", false) != ref.get("_vazado0", false):
						e["vazado"] = ref.get("vazado", false)
						e["vazado0"] = ref.get("_vazado0", false)
					d["solidos"].append(e)
			_:
				var chave := "blocos" if it["tipo"] == "bloco" else "aguas"
				if ap or not Geo.igual(Geo.rect_de(ref), ref["_orig"]):
					d[chave].append({"orig": ref["_orig"], "novo": null if ap else Geo.rect_de(ref)})
	d["formas"] = _formas_ed
	return d

func _total_mudancas(d: Dictionary) -> int:
	return d["blocos"].size() + d["solidos"].size() + d["solidos_novos"].size() + d["aguas"].size() + d["formas"].size()

func _salvar() -> void:
	var d := exportar()
	var arq := Geo.arquivo(jogo.nivel.caminho_layout)
	var lay := {"versao": 1}
	for k in ["blocos", "solidos", "solidos_novos", "aguas"]:
		lay[k] = d[k]
	Geo.gravar(arq, lay)
	Geo.gravar(Geo.FORMAS_USER, _formas_ed)

func copiar() -> void:
	var d := exportar()
	var txt := JSON.stringify(d)
	DisplayServer.clipboard_set(txt)
	Geo.gravar("user://geometria_exportada.json", d)
	var baixados := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var extra := ""
	if baixados != "" and Geo.gravar(baixados.path_join("lume_geometria.json"), d):
		extra = " e em Downloads/lume_geometria.json"
	_msg = "Copiado: %d mudanças (%d caracteres)%s." % [_total_mudancas(d), txt.length(), extra]
	_atualizar_info()

func mostrar_texto() -> void:
	_texto_edit.text = JSON.stringify(exportar())
	_texto.visible = true

func zerar() -> void:
	var agora := Time.get_ticks_msec()
	if agora > _zerar_ate:
		_zerar_ate = agora + 3000
		_btn_zerar.text = "Toque de novo\npara zerar"
		return
	_zerar_ate = 0
	_btn_zerar.text = "Zerar"
	_snap()
	for it in _itens:
		var ref: Dictionary = it["ref"]
		if ref.get("_novo", false):
			ref["_apagado"] = true
		elif it["tipo"] == "solido":
			ref["pontos"] = ref["_orig"].duplicate(true)
			ref["vazado"] = ref.get("_vazado0", false)
			ref.erase("_apagado")
		else:
			Geo.rect_em(ref, ref["_orig"])
			ref.erase("_apagado")
		_sincronizar(it)
	for sh in _formas:
		if sh is CollisionShape2D and sh.has_meta("orig_tam") and _editavel(sh):
			_definir_forma(sh, sh.get_meta("orig_tam"), sh.get_meta("orig_pos"))
			_propagar(sh)
	_formas_ed.clear()
	_sel = -1
	_sel_forma = null
	_salvar()
	_msg = "Tudo voltou ao original."
	_atualizar_info()

# ---------------------------------------------------------------- acoes dos botoes

func nova_plataforma() -> void:
	_snap()
	var c := _cam.global_position if _cam != null else Vector2.ZERO
	var w := 400.0
	var h := 48.0
	var x := roundf(c.x - w / 2.0)
	var y := roundf(c.y - h / 2.0)
	var so := {"pontos": [[x, y], [x + w, y], [x + w, y + h], [x, y + h]], "vazado": false, "_novo": true}
	jogo.nivel.layout["solidos"].append(so)
	var sb: StaticBody2D = jogo.nivel.criar_solido(so)
	_itens.append({"tipo": "solido", "ref": so, "no": sb})
	_selecionar(_itens.size() - 1)
	_salvar()
	_msg = "Nova plataforma. Arraste os pontos para dar a forma."
	_atualizar_info()

func apagar() -> void:
	if _sel_forma != null:
		_snap()
		if _sel_forma.has_meta("orig_tam"):
			_definir_forma(_sel_forma, _sel_forma.get_meta("orig_tam"), _sel_forma.get_meta("orig_pos"))
			_formas_ed.erase(_chave(_sel_forma))
			_propagar(_sel_forma)
		_salvar()
		_msg = "Forma restaurada ao original."
	elif _sel >= 0:
		_snap()
		_itens[_sel]["ref"]["_apagado"] = true
		_sincronizar(_itens[_sel])
		_sel = -1
		_sel_ponto = -1
		_salvar()
		_msg = "Apagado (desfazer traz de volta)."
	_atualizar_info()

func alternar_vazado() -> void:
	if _sel < 0 or _itens[_sel]["tipo"] != "solido":
		return
	_snap()
	var ref: Dictionary = _itens[_sel]["ref"]
	ref["vazado"] = not ref.get("vazado", false)
	_sincronizar(_itens[_sel])
	_salvar()
	_msg = "Agora se atravessa por baixo." if ref["vazado"] else "Agora é sólido por todos os lados."
	_atualizar_info()

func apagar_ponto() -> void:
	if _sel < 0 or _sel_ponto < 0 or _itens[_sel]["tipo"] != "solido":
		return
	var ref: Dictionary = _itens[_sel]["ref"]
	if ref["pontos"].size() <= 3:
		_msg = "Um polígono precisa de 3 pontos."
		_atualizar_info()
		return
	_snap()
	ref["pontos"].remove_at(_sel_ponto)
	_sel_ponto = -1
	_sincronizar(_itens[_sel])
	_salvar()
	_atualizar_info()

func zoom(f: float) -> void:
	if _cam != null:
		_cam.zoom = (_cam.zoom * f).clamp(Vector2(ZOOM_MIN, ZOOM_MIN), Vector2(ZOOM_MAX, ZOOM_MAX))

func ir_a_lume() -> void:
	if _cam != null and jogo.player != null:
		_cam.global_position = jogo.player.global_position

# ---------------------------------------------------------------- entrada

func _input(ev: InputEvent) -> void:
	if modo != 2:
		return
	if ev.is_action_pressed("pause"):
		_sair_edicao()
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventScreenTouch:
		_toque(ev.index, ev.position, ev.pressed)
	elif ev is InputEventScreenDrag:
		_arrastar(ev.index, ev.position)
	elif not DisplayServer.is_touchscreen_available():   # teste no computador
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_toque(0, ev.position, ev.pressed)
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_arrastar(0, ev.position)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1.15)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.0 / 1.15)

func _sobre_ui(pos: Vector2) -> bool:
	for c in [_barra_top, _barra_bot, _texto]:
		if c.visible:
			for b in c.get_children() if c != _texto else [c]:
				if b is Control and b.visible and b.get_global_rect().has_point(pos):
					return true
	return false

func _mundo(pos: Vector2) -> Vector2:
	return _overlay.get_viewport().get_canvas_transform().affine_inverse() * pos

func _zoom_cam() -> float:
	return _cam.zoom.x if _cam != null else 1.0

func _toque(i: int, pos: Vector2, press: bool) -> void:
	if press:
		if _sobre_ui(pos):
			return
		_toques[i] = pos
		if _toques.size() == 2:
			_arrasto.clear()
			_pinca_dist = _dist_toques()
		elif _toques.size() == 1:
			_comecar(i, pos)
	else:
		if not _toques.has(i):
			return
		_toques.erase(i)
		if _arrasto.get("i", -1) == i:
			_terminar(pos)
		_pinca_dist = 0.0

func _dist_toques() -> float:
	var v: Array = _toques.values()
	return (v[0] as Vector2).distance_to(v[1])

func _arrastar(i: int, pos: Vector2) -> void:
	if not _toques.has(i):
		return
	var ant: Vector2 = _toques[i]
	_toques[i] = pos
	if _toques.size() >= 2:
		var d := _dist_toques()
		if _pinca_dist > 10.0 and d > 10.0:
			zoom(d / _pinca_dist)
		_pinca_dist = d
		return
	if _arrasto.get("i", -1) != i:
		return
	var m: String = _arrasto["modo"]
	if m == "tap" or m == "pan":
		if m == "tap" and pos.distance_to(_arrasto["ini_tela"]) > 16.0:
			_arrasto["modo"] = "pan"
			m = "pan"
		if m == "pan" and _cam != null:
			_cam.global_position -= (pos - ant) / _zoom_cam()
		return
	if not _arrasto.get("snap", false):
		if pos.distance_to(_arrasto["ini_tela"]) < 6.0:
			return
		_snap()
		_arrasto["snap"] = true
	_aplicar_arrasto(_mundo(pos) - _arrasto["ini"])

func _comecar(i: int, pos: Vector2) -> void:
	var p := _mundo(pos)
	var hr := ALCA / _zoom_cam()
	_arrasto = {"i": i, "modo": "pan", "ini": p, "ini_tela": pos}
	# 1. alcas da selecao
	for a in _alcas():
		if p.distance_to(a["pos"]) <= hr:
			_arrasto["modo"] = "alca"
			_arrasto["alca"] = a
			_guardar_inicio()
			if a["tipo"] == "meio":   # ponto novo no meio da aresta: ja nasce arrastavel
				_snap()
				_arrasto["snap"] = true
				var pts: Array = _itens[_sel]["ref"]["pontos"]
				pts.insert(a["idx"] + 1, [roundf(p.x), roundf(p.y)])
				_sel_ponto = a["idx"] + 1
				_arrasto["alca"] = {"tipo": "ponto", "idx": _sel_ponto, "pos": p}
				_sincronizar(_itens[_sel])
				_guardar_inicio()
			elif a["tipo"] == "ponto":
				_sel_ponto = a["idx"]
				_atualizar_info()
			return
	# 2. dentro da selecao: mover
	if _sel_forma != null and _forma_contem(_sel_forma, p):
		_arrasto["modo"] = "mover"
		_guardar_inicio()
		return
	if _sel >= 0 and _item_contem(_sel, p, hr):
		_arrasto["modo"] = "mover"
		_guardar_inicio()
		return
	_arrasto["modo"] = "tap"

func _guardar_inicio() -> void:
	if _sel_forma != null:
		_arrasto["tam0"] = Geo.tamanho(_sel_forma)
		_arrasto["pos0"] = _sel_forma.position
		_arrasto["xf0"] = _sel_forma.global_transform
	elif _sel >= 0:
		_arrasto["est0"] = _estado(_itens[_sel])

func _terminar(pos: Vector2) -> void:
	var m: String = _arrasto.get("modo", "")
	if m == "tap":
		_tocar(_mundo(pos))
	elif m == "alca" or m == "mover":
		if _arrasto.get("snap", false):
			if _sel_forma != null:
				_registrar_forma(_sel_forma)
				_propagar(_sel_forma)
			_salvar()
	_arrasto.clear()
	_atualizar_info()

## Toque simples: escolhe o que esta embaixo (formas de bichos primeiro, depois blocos e poligonos).
func _tocar(p: Vector2) -> void:
	var hr := ALCA / _zoom_cam()
	var melhor_f: CollisionShape2D = null
	var area_f := INF
	for s in _formas:
		if s is CollisionShape2D and is_instance_valid(s) and _editavel(s) and _forma_contem(s, p):
			var a := Geo.tamanho(s).x * Geo.tamanho(s).y
			if a < area_f:
				area_f = a
				melhor_f = s
	if melhor_f != null:
		_sel = -1
		_sel_ponto = -1
		_sel_forma = melhor_f
		return
	var melhor := -1
	var area_i := INF
	for k in _itens.size():
		if _apagado(_itens[k]):
			continue
		if _item_contem(k, p, hr * 0.4):
			var a2 := _area_item(_itens[k])
			if a2 < area_i:
				area_i = a2
				melhor = k
	_selecionar(melhor)

func _selecionar(k: int) -> void:
	_sel = k
	_sel_ponto = -1
	_sel_forma = null

func _area_item(it: Dictionary) -> float:
	if it["tipo"] == "solido":
		var b := Rect2()
		var pts := _pts_item(it)
		if pts.size() > 0:
			b = Rect2(pts[0], Vector2.ZERO)
			for q in pts:
				b = b.expand(q)
		return maxf(b.size.x * b.size.y, 1.0)
	var r := _rect_item(it)
	return maxf(r.size.x * r.size.y, 1.0)

func _item_contem(k: int, p: Vector2, folga: float) -> bool:
	var it: Dictionary = _itens[k]
	if it["tipo"] == "solido":
		var pts := _pts_item(it)
		if Geometry2D.is_point_in_polygon(p, pts):
			return true
		for j in pts.size():
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, pts[j], pts[(j + 1) % pts.size()])
			if q.distance_to(p) <= folga:
				return true
		return false
	return _rect_item(it).grow(folga).has_point(p)

func _forma_contem(s: CollisionShape2D, p: Vector2) -> bool:
	if not is_instance_valid(s):
		return false
	var l := s.global_transform.affine_inverse() * p
	var t := Geo.tamanho(s)
	var m := ALCA * 0.35 / _zoom_cam()
	return absf(l.x) <= t.x / 2.0 + m and absf(l.y) <= t.y / 2.0 + m

## Alcas da selecao: [{tipo, pos (mundo), ...}].
func _alcas() -> Array:
	var r: Array = []
	if _sel_forma != null and is_instance_valid(_sel_forma):
		var t := Geo.tamanho(_sel_forma)
		var xf := _sel_forma.global_transform
		r.append({"tipo": "fx", "pos": xf * Vector2(t.x / 2.0, 0)})
		r.append({"tipo": "fy", "pos": xf * Vector2(0, t.y / 2.0)})
		r.append({"tipo": "fxy", "pos": xf * Vector2(t.x / 2.0, t.y / 2.0)})
		return r
	if _sel < 0 or _apagado(_itens[_sel]):
		return r
	var it: Dictionary = _itens[_sel]
	if it["tipo"] == "solido":
		var pts := _pts_item(it)
		for j in pts.size():
			r.append({"tipo": "ponto", "idx": j, "pos": pts[j]})
		for j in pts.size():
			r.append({"tipo": "meio", "idx": j, "pos": (pts[j] + pts[(j + 1) % pts.size()]) / 2.0})
	else:
		var rc := _rect_item(it)
		for sy in [-1, 0, 1]:
			for sx in [-1, 0, 1]:
				if sx == 0 and sy == 0:
					continue
				r.append({"tipo": "borda", "sx": sx, "sy": sy,
					"pos": rc.get_center() + Vector2(sx * rc.size.x / 2.0, sy * rc.size.y / 2.0)})
	return r

func _aplicar_arrasto(delta: Vector2) -> void:
	delta = delta.round()
	var m: String = _arrasto["modo"]
	if _sel_forma != null:
		var s := _sel_forma
		var tam0: Vector2 = _arrasto["tam0"]
		var pos0: Vector2 = _arrasto["pos0"]
		var xf0: Transform2D = _arrasto["xf0"]
		if m == "mover":
			var pai := s.get_parent() as Node2D
			var loc := pai.global_transform.affine_inverse().basis_xform(delta) if pai != null else delta
			_definir_forma(s, tam0, (pos0 + loc).round())
		else:
			var ini: Vector2 = _arrasto["ini"]
			var l: Vector2 = xf0.affine_inverse() * (ini + delta)
			var t := tam0
			var a: String = _arrasto["alca"]["tipo"]
			if a == "fx" or a == "fxy":
				t.x = maxf(MIN_TAM, roundf(absf(l.x) * 2.0))
			if a == "fy" or a == "fxy":
				t.y = maxf(MIN_TAM, roundf(absf(l.y) * 2.0))
			_definir_forma(s, t, pos0)
		return
	if _sel < 0:
		return
	var it: Dictionary = _itens[_sel]
	var ref: Dictionary = it["ref"]
	var est0: Dictionary = _arrasto["est0"]
	if it["tipo"] == "solido":
		var pts0: Array = est0["p"]
		var nov: Array = []
		if m == "mover":
			for q in pts0:
				nov.append([q[0] + delta.x, q[1] + delta.y])
		else:
			nov = pts0.duplicate(true)
			var idx: int = _arrasto["alca"]["idx"]
			nov[idx] = [pts0[idx][0] + delta.x, pts0[idx][1] + delta.y]
		ref["pontos"] = nov
	else:
		var r0: Array = est0["r"]
		var rc := Rect2(r0[0], r0[1], r0[2], r0[3])
		if m == "mover":
			rc.position += delta
		else:
			var a2: Dictionary = _arrasto["alca"]
			var x0 := rc.position.x
			var y0 := rc.position.y
			var x1 := rc.end.x
			var y1 := rc.end.y
			if a2["sx"] < 0:
				x0 = minf(x0 + delta.x, x1 - MIN_TAM)
			elif a2["sx"] > 0:
				x1 = maxf(x1 + delta.x, x0 + MIN_TAM)
			if a2["sy"] < 0:
				y0 = minf(y0 + delta.y, y1 - MIN_TAM)
			elif a2["sy"] > 0:
				y1 = maxf(y1 + delta.y, y0 + MIN_TAM)
			rc = Rect2(x0, y0, x1 - x0, y1 - y0)
		Geo.rect_em(ref, [rc.position.x, rc.position.y, rc.size.x, rc.size.y])
	_sincronizar(it)

func _registrar_forma(s: CollisionShape2D) -> void:
	var k := _chave(s)
	var ot: Vector2 = s.get_meta("orig_tam", Geo.tamanho(s))
	var op: Vector2 = s.get_meta("orig_pos", s.position)
	var t := Geo.tamanho(s)
	if t.is_equal_approx(ot) and s.position.is_equal_approx(op):
		_formas_ed.erase(k)
	else:
		_formas_ed[k] = {"tam": [t.x, t.y], "pos": [s.position.x, s.position.y],
			"orig_tam": [ot.x, ot.y], "orig_pos": [op.x, op.y]}

## Os outros bichos do mesmo tipo ficam com a mesma forma.
func _propagar(s: CollisionShape2D) -> void:
	var raiz := _raiz_de(s)
	if raiz == null:
		return
	var tipo := _tipo_de(raiz)
	var rel := raiz.get_path_to(s)
	var tam := Geo.tamanho(s)
	for outro in jogo.get_tree().get_nodes_in_group("inimigos"):
		if outro == raiz or _tipo_de(outro) != tipo:
			continue
		var o := outro.get_node_or_null(rel)
		if o is CollisionShape2D and Geo.editavel(o):
			_definir_forma(o, tam, s.position)

# ---------------------------------------------------------------- desenho

func _process(delta: float) -> void:
	if modo == 0 or _overlay == null:
		return
	_rescan_t += delta
	if _rescan_t > 1.0 and modo == 1:
		_escanear()
	_overlay.queue_redraw()

func _montar_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay) and _overlay.get_parent() == jogo.nivel:
		return
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = Node2D.new()
	_overlay.name = "GeometriaVisivel"
	_overlay.top_level = true
	_overlay.z_index = 4000
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.draw.connect(_desenhar)
	jogo.nivel.add_child(_overlay)

func _largura() -> float:
	var cam: Camera2D = jogo.nivel.camera
	return 2.0 / (cam.zoom.x if cam != null else 1.0)

func _desenhar() -> void:
	var w := _largura()
	var z := 1.0 / maxf(w / 2.0, 0.001)
	var fonte := ThemeDB.fallback_font
	_overlay.draw_set_transform_matrix(Transform2D.IDENTITY)
	for k in _itens.size():
		var it: Dictionary = _itens[k]
		var ap := _apagado(it)
		if ap and modo != 2:
			continue
		var sel := k == _sel
		var cor := C_FISICO
		if it["tipo"] == "agua":
			cor = C_AGUA
		elif it["ref"].get("vazado", false):
			cor = C_VAZADO
		if ap:
			cor = Color(0.6, 0.6, 0.6, 0.35)
		var pts: PackedVector2Array
		if it["tipo"] == "solido":
			pts = _pts_item(it)
		else:
			var r := _rect_item(it)
			pts = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		if pts.size() < 3:
			continue
		var cheio := Color(cor.r, cor.g, cor.b, 0.13 if not sel else 0.25)
		var tri := Geometry2D.triangulate_polygon(pts)
		if not tri.is_empty():
			_overlay.draw_colored_polygon(pts, cheio)
		var fechado := pts.duplicate()
		fechado.append(pts[0])
		if it["ref"].get("vazado", false) and it["tipo"] == "solido":
			_tracejar(fechado, cor, w)
		else:
			_overlay.draw_polyline(fechado, cor, w * (2.0 if sel else 1.0))
		if sel:
			_overlay.draw_polyline(fechado, C_SEL, w * 0.8)
	var ordem: Array = _formas
	for s in ordem:
		if not is_instance_valid(s):
			continue
		_desenhar_forma(s, w, z, fonte)
	if modo == 2:
		_desenhar_alcas(w)

func _tracejar(pts: PackedVector2Array, cor: Color, w: float) -> void:
	for j in pts.size() - 1:
		var a := pts[j]
		var b := pts[j + 1]
		var n := int(a.distance_to(b) / (28.0 * w / 2.0))
		if n < 2:
			_overlay.draw_line(a, b, cor, w)
			continue
		for q in range(0, n, 2):
			_overlay.draw_line(a.lerp(b, float(q) / n), a.lerp(b, minf(float(q + 1) / n, 1.0)), cor, w)

func _cor_forma(s: Node) -> Color:
	var dono := s.get_parent()
	if dono is CollisionObject2D:
		var c: int = dono.collision_layer
		if dono.is_in_group("player") or (c & 2) != 0:
			return C_LUME
		if (c & 8) != 0:
			return C_ATAQUE
		if (c & 4) != 0:
			return C_DANO if dono is Area2D else C_CORPO
		if dono is Area2D:
			return C_GATILHO
	return Color(0.8, 0.8, 0.8, 0.8)

func _desenhar_forma(s: Node, w: float, z: float, fonte: Font) -> void:
	var cor := _cor_forma(s)
	if s.disabled:   # desligada agora (ex.: o ataque da Lume fora do golpe): aparece apagada, para poder editar
		cor.a *= 0.4
	var sel := s == _sel_forma
	var xf: Transform2D = s.global_transform
	if s is CollisionPolygon2D:
		var pts := PackedVector2Array()
		for q in s.polygon:
			pts.append(xf * q)
		if pts.size() > 1:
			pts.append(pts[0])
			_overlay.draw_polyline(pts, cor, w)
		return
	var sh: Shape2D = s.shape
	var loc := PackedVector2Array()
	if sh is RectangleShape2D:
		var h: Vector2 = sh.size / 2.0
		loc = PackedVector2Array([Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)])
	elif sh is CapsuleShape2D:
		loc = _capsula(sh.radius, sh.height)
	elif sh is CircleShape2D:
		for q in 24:
			loc.append(Vector2.from_angle(TAU * q / 24.0) * sh.radius)
	else:
		return
	var pts2 := PackedVector2Array()
	for q in loc:
		pts2.append(xf * q)
	_overlay.draw_colored_polygon(pts2, Color(cor.r, cor.g, cor.b, 0.16 if not sel else 0.3))
	pts2.append(pts2[0])
	_overlay.draw_polyline(pts2, cor, w * (2.0 if sel else 1.0))
	if sel:
		_overlay.draw_polyline(pts2, C_SEL, w * 0.7)
	# nome do bicho (so no corpo, para nao repetir)
	var dono := s.get_parent()
	if dono != null and (dono.is_in_group("inimigos") or dono.is_in_group("player")) and (dono is CharacterBody2D):
		_overlay.draw_set_transform(xf.origin + Vector2(0, -Geo.tamanho(s).y / 2.0 - 10.0 * z), 0.0, Vector2(z, z) * 0.5)
		_overlay.draw_string(fonte, Vector2.ZERO, _tipo_de(dono), HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(1, 1, 1, 0.9))
		_overlay.draw_set_transform_matrix(Transform2D.IDENTITY)

func _capsula(r: float, h: float) -> PackedVector2Array:
	var reta := maxf(h - 2.0 * r, 0.0) / 2.0
	var p := PackedVector2Array()
	for q in range(0, 13):   # arco de cima, da esquerda para a direita
		var a := PI + PI * q / 12.0
		p.append(Vector2(cos(a) * r, -reta + sin(a) * r))
	for q in range(0, 13):   # arco de baixo, da direita para a esquerda
		var a2 := PI * q / 12.0
		p.append(Vector2(cos(a2) * r, reta + sin(a2) * r))
	return p

func _desenhar_alcas(w: float) -> void:
	var tam := ALCA * 0.42 / _zoom_cam()
	for a in _alcas():
		var pos: Vector2 = a["pos"]
		match a["tipo"]:
			"meio":
				var d := tam * 0.7
				_overlay.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -d), pos + Vector2(d, 0), pos + Vector2(0, d), pos + Vector2(-d, 0)]), Color(1, 1, 1, 0.6))
			"ponto":
				var ativo: bool = _sel_ponto == a["idx"]
				_overlay.draw_circle(pos, tam, Color(1, 0.9, 0.2, 1) if ativo else Color(1, 1, 1, 1))
				_overlay.draw_arc(pos, tam, 0, TAU, 20, Color(0, 0, 0, 0.8), w)
			_:
				_overlay.draw_rect(Rect2(pos - Vector2(tam, tam), Vector2(tam, tam) * 2.0), Color(1, 1, 1, 1))
				_overlay.draw_rect(Rect2(pos - Vector2(tam, tam), Vector2(tam, tam) * 2.0), Color(0, 0, 0, 0.8), false, w)

# ---------------------------------------------------------------- interface

func _botao(pai: Control, texto: String, cb: Callable, larg := 190.0) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(larg, 100)
	b.add_theme_font_size_override("font_size", 28)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	pai.add_child(b)
	return b

func _atualizar_info() -> void:
	if _info == null:
		return
	var t := ""
	if _sel_forma != null and is_instance_valid(_sel_forma):
		var raiz := _raiz_de(_sel_forma)
		var tam := Geo.tamanho(_sel_forma)
		var parte: String = "corpo" if _sel_forma.get_parent() == raiz else str(_sel_forma.get_parent().name)
		t = "%s · %s · %d × %d px  (deslocamento %d, %d)" % [_tipo_de(raiz), parte,
			int(tam.x), int(tam.y), int(_sel_forma.position.x), int(_sel_forma.position.y)]
		t += "\nArraste as alças: largura, altura. Arraste o meio para deslocar. Vale para todos desse bicho."
	elif _sel >= 0:
		var it: Dictionary = _itens[_sel]
		if it["tipo"] == "solido":
			t = "Polígono · %d pontos · %s" % [it["ref"]["pontos"].size(), "atravessa por baixo" if it["ref"].get("vazado", false) else "sólido"]
			t += "\nPonto branco: arraste. Losango: toque e arraste para criar ponto."
		else:
			var r := _rect_item(it)
			t = "%s · x %d  y %d · %d × %d" % ["Água" if it["tipo"] == "agua" else "Bloco", int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
	else:
		t = "Toque num contorno para escolher. Arraste o fundo para andar; dois dedos dão zoom."
	if _msg != "":
		t += "\n" + _msg
		_msg = ""
	_info.text = t
	if _btn_vazado != null:
		_btn_vazado.disabled = not (_sel >= 0 and _itens[_sel]["tipo"] == "solido")
		_btn_ponto.disabled = not (_sel >= 0 and _sel_ponto >= 0 and _itens[_sel]["tipo"] == "solido")
		_btn_apagar.disabled = _sel < 0 and _sel_forma == null
		_btn_apagar.text = "Restaurar" if _sel_forma != null else "Apagar"

func _montar_ui() -> void:
	if _ui != null:
		return
	_ui = CanvasLayer.new()
	_ui.layer = 20
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	# ver
	_barra_ver = HBoxContainer.new()
	_barra_ver.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_barra_ver.position = Vector2(-200, 14)
	_barra_ver.add_theme_constant_override("separation", 14)
	_ui.add_child(_barra_ver)
	_botao(_barra_ver, "Editar", abrir_edicao, 200)
	_botao(_barra_ver, "Ocultar", fechar, 200)
	_legenda = RichTextLabel.new()
	_legenda.bbcode_enabled = true
	_legenda.fit_content = true
	_legenda.scroll_active = false
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_legenda.position = Vector2(-460, 128)
	_legenda.custom_minimum_size = Vector2(920, 0)
	_legenda.add_theme_font_size_override("normal_font_size", 22)
	_legenda.text = "[center][color=#ff33cc]chão e paredes[/color]  [color=#40ffff]atravessa por baixo[/color]  [color=#4d8cff]água[/color]  [color=#4dff66]Lume[/color]  [color=#8cf2ff]ataque da Lume[/color]\n[color=#ff9926]corpo do bicho[/color]  [color=#ff2626]área de dano[/color]  [color=#fff233]portas, nós, gatilhos[/color][/center]"
	_ui.add_child(_legenda)
	# editar, topo
	_barra_top = HBoxContainer.new()
	_barra_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_barra_top.position = Vector2(10, 10)
	_barra_top.add_theme_constant_override("separation", 10)
	_ui.add_child(_barra_top)
	_botao(_barra_top, "Sair", _sair_edicao, 150)
	_botao(_barra_top, "Desfazer", desfazer, 190)
	_botao(_barra_top, "Copiar", copiar, 170)
	_botao(_barra_top, "Ver texto", mostrar_texto, 170)
	_btn_zerar = _botao(_barra_top, "Zerar", zerar, 190)
	_botao(_barra_top, "À Lume", ir_a_lume, 150)
	_botao(_barra_top, "−", func(): zoom(1.0 / 1.3), 100)
	_botao(_barra_top, "+", func(): zoom(1.3), 100)
	# editar, base
	_barra_bot = HBoxContainer.new()
	_barra_bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_barra_bot.position = Vector2(-520, -118)
	_barra_bot.add_theme_constant_override("separation", 12)
	_ui.add_child(_barra_bot)
	_botao(_barra_bot, "Nova\nplataforma", nova_plataforma, 220)
	_btn_apagar = _botao(_barra_bot, "Apagar", apagar, 200)
	_btn_vazado = _botao(_barra_bot, "Atravessar\n/ sólido", alternar_vazado, 220)
	_btn_ponto = _botao(_barra_bot, "Apagar\nponto", apagar_ponto, 200)
	_info = Label.new()
	_info.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_info.position = Vector2(-700, 118)
	_info.custom_minimum_size = Vector2(1400, 0)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_font_size_override("font_size", 26)
	_info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_info.add_theme_constant_override("outline_size", 8)
	_ui.add_child(_info)
	# texto para copiar na mao
	_texto = PanelContainer.new()
	_texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_texto.offset_left = 80
	_texto.offset_right = -80
	_texto.offset_top = 130
	_texto.offset_bottom = -60
	var col := VBoxContainer.new()
	_texto.add_child(col)
	_texto_edit = TextEdit.new()
	_texto_edit.editable = false
	_texto_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto_edit.add_theme_font_size_override("font_size", 20)
	col.add_child(_texto_edit)
	_botao(col, "Fechar", func(): _texto.visible = false, 300)
	_ui.add_child(_texto)
	for c in [_barra_ver, _legenda, _barra_top, _barra_bot, _info, _texto]:
		c.visible = false
