extends RefCounted
## Edicoes de geometria feitas no jogo (scripts/ui/editor_geometria.gd, docs/20-editor-geometria.md).
## Duas fontes, as duas aplicadas ao montar o nivel:
## - user://geometria_<layout>.json: blocos, solidos e aguas da area (casados pelo valor ORIGINAL, nao pelo indice,
##   para nao quebrar se o layout mudar de ordem);
## - formas dos corpos (Lume e bichos), guardadas por "<tipo>/<caminho do no>": user://formas_geometria.json por cima
##   de res://data/formas_geometria.json (esse e o do jogo final, escrito por tools/aplicar_geometria.py).
## O dicionario do layout ganha "_orig" (valor antes da edicao), "_apagado" e "_novo": o editor calcula a diferenca.

const FORMAS_FINAL := "res://data/formas_geometria.json"
const FORMAS_USER := "user://formas_geometria.json"
const TOL := 0.51

static func arquivo(layout_path: String) -> String:
	return "user://geometria_%s.json" % layout_path.get_file().get_basename()

static func ler(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	return d if d is Dictionary else {}

static func gravar(caminho: String, d: Dictionary) -> bool:
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	return true

static func igual(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] is Array and b[i] is Array:
			if not igual(a[i], b[i]):
				return false
		elif absf(float(a[i]) - float(b[i])) > TOL:
			return false
	return true

static func rect_de(b: Dictionary) -> Array:
	return [b["x"], b["y"], b["w"], b["h"]]

static func rect_em(b: Dictionary, r: Array) -> void:
	b["x"] = r[0]
	b["y"] = r[1]
	b["w"] = r[2]
	b["h"] = r[3]

## Aplica as edicoes de uma area ao layout recem-lido (antes de construir o nivel).
static func aplicar_layout(layout: Dictionary, ed: Dictionary) -> void:
	for chave in ["blocos", "aguas"]:
		for e in ed.get(chave, []):
			_aplicar_rect(layout.get(chave, []), e)
	for e in ed.get("solidos", []):
		var achou := false
		for so in layout.get("solidos", []):
			if so.has("_orig") or so.get("_novo", false):
				continue
			if igual(_pts(so["pontos"]), e["orig"]) or (e.get("novo") != null and igual(_pts(so["pontos"]), e["novo"])):
				so["_orig"] = e["orig"].duplicate(true)
				so["_vazado0"] = so.get("vazado", false) if not e.has("vazado0") else e["vazado0"]
				if e.get("novo") == null:
					so["_apagado"] = true
				else:
					so["pontos"] = e["novo"].duplicate(true)
				if e.has("vazado"):
					so["vazado"] = e["vazado"]
				achou = true
				break
		if not achou:
			push_warning("Geometria: solido nao encontrado (layout mudou?)")
	if not layout.has("solidos"):
		layout["solidos"] = []
	for e in ed.get("solidos_novos", []):
		layout["solidos"].append({"pontos": e["pontos"].duplicate(true), "vazado": e.get("vazado", false), "_novo": true})

static func _pts(p: Array) -> Array:
	var r: Array = []
	for q in p:
		r.append([q[0], q[1]])
	return r

static func _aplicar_rect(lista: Array, e: Dictionary) -> void:
	for b in lista:
		if b.has("_orig"):
			continue
		var r := rect_de(b)
		if igual(r, e["orig"]) or (e.get("novo") != null and igual(r, e["novo"])):
			b["_orig"] = e["orig"].duplicate()
			if e.get("novo") == null:
				b["_apagado"] = true
			else:
				rect_em(b, e["novo"])
			return
	push_warning("Geometria: retangulo nao encontrado (layout mudou?)")

## Formas guardadas: res:// (jogo final) com as do aparelho por cima.
static func formas_todas() -> Dictionary:
	var f := ler(FORMAS_FINAL)
	f.merge(ler(FORMAS_USER), true)
	return f

static func formas_de(raiz: Node) -> Array:
	var r: Array = []
	_coletar(raiz, r)
	return r

static func _coletar(n: Node, r: Array) -> void:
	for c in n.get_children():
		if c is CollisionShape2D and c.shape != null:
			r.append(c)
		_coletar(c, r)

static func chave(raiz: Node, tipo: String, s: Node) -> String:
	return "%s/%s" % [tipo, raiz.get_path_to(s)]

static func tamanho(s: CollisionShape2D) -> Vector2:
	var sh := s.shape
	if sh is RectangleShape2D:
		return sh.size
	if sh is CapsuleShape2D:
		return Vector2(sh.radius * 2.0, sh.height)
	if sh is CircleShape2D:
		return Vector2(sh.radius * 2.0, sh.radius * 2.0)
	return Vector2.ZERO

static func editavel(s: CollisionShape2D) -> bool:
	return s.shape is RectangleShape2D or s.shape is CapsuleShape2D or s.shape is CircleShape2D

## A forma (sub-recurso) e dividida entre todas as copias da cena: duplica antes de mexer.
static func definir(s: CollisionShape2D, tam: Vector2, pos: Vector2) -> void:
	if not editavel(s):
		return
	if not s.has_meta("dup"):
		s.shape = s.shape.duplicate()
		s.set_meta("dup", true)
	var sh := s.shape
	tam = tam.max(Vector2(4, 4))
	if sh is RectangleShape2D:
		sh.size = tam
	elif sh is CapsuleShape2D:
		sh.radius = tam.x / 2.0
		sh.height = maxf(tam.y, tam.x)
	elif sh is CircleShape2D:
		sh.radius = tam.x / 2.0
	s.position = pos

static func aplicar_formas(raiz: Node, tipo: String, formas: Dictionary) -> void:
	if formas.is_empty():
		return
	for s in formas_de(raiz):
		var k := chave(raiz, tipo, s)
		if formas.has(k):
			var f: Dictionary = formas[k]
			s.set_meta("orig_tam", Vector2(f["orig_tam"][0], f["orig_tam"][1]) if f.has("orig_tam") else tamanho(s))
			s.set_meta("orig_pos", Vector2(f["orig_pos"][0], f["orig_pos"][1]) if f.has("orig_pos") else s.position)
			s.set_meta("dup", true)
			definir(s, Vector2(f["tam"][0], f["tam"][1]), Vector2(f["pos"][0], f["pos"][1]))

## Apagado no editor: some e deixa de colidir (ou de pegar o jogador, no caso da agua).
static func apagar(no: Node, sim: bool) -> void:
	if no is CanvasItem:
		no.visible = not sim
	for c in no.get_children():
		if c is CollisionShape2D or c is CollisionPolygon2D:
			c.set_deferred("disabled", sim)
