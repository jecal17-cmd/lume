class_name Pes
extends RefCounted
## Pes no chao (docs/01, "Contato e impacto"): a arte encosta na superficie de colisao.
## Muitas pinturas tem margem transparente embaixo; ancorar pela altura da imagem fazia o bicho
## afundar (besouro, 29 px) ou flutuar. Aqui se mede o pixel opaco mais baixo (e o mais alto,
## para quando a pose fica de costas) uma vez por textura e se ajusta o offset do Sprite2D.

const AFUNDA := 3.0          # px que o pe entra na superficie: encosta, sem parecer colado por cima

static var _cache := {}      # rid da textura -> Vector2(primeira linha opaca, ultima linha opaca + 1)

## Linhas opacas da textura (y de cima e y de baixo, em pixels da imagem).
static func linhas_opacas(tex: Texture2D) -> Vector2:
	if tex == null:
		return Vector2.ZERO
	var chave := tex.get_rid()
	if _cache.has(chave):
		return _cache[chave]
	var img := tex.get_image()
	var r := Vector2(0, tex.get_height())
	if img != null:
		if img.is_compressed():
			img.decompress()
		var uso := img.get_used_rect()   # caixa dos pixels com alfa > 0
		# alfa muito baixo (sombra, brilho) nao e pe: aperta ate alfa 0,5
		var topo := uso.position.y
		var base := uso.end.y
		while base > topo and not _linha_tem(img, base - 1, uso):
			base -= 1
		while topo < base and not _linha_tem(img, topo, uso):
			topo += 1
		r = Vector2(topo, base)
	_cache[chave] = r
	return r

static func _linha_tem(img: Image, y: int, uso: Rect2i) -> bool:
	for x in range(uso.position.x, uso.end.x, 2):
		if img.get_pixel(x, y).a > 0.5:
			return true
	return false

static var _caixas := {}     # rid da textura -> Rect2 dos pixels opacos (para casar poses de tamanhos diferentes)

## Caixa dos pixels opacos da textura, em pixels da imagem.
static func caixa(tex: Texture2D) -> Rect2:
	if tex == null:
		return Rect2()
	var chave := tex.get_rid()
	if not _caixas.has(chave):
		var img := tex.get_image()
		if img != null and img.is_compressed():
			img.decompress()
		_caixas[chave] = Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, tex.get_size())
	return _caixas[chave]

## Offset vertical (em pixels da textura) que poe a base opaca da arte em `base_corpo`
## (px abaixo do centro do no, no espaco do pai do sprite). De costas (flip_v), vale o topo opaco.
static func offset_y(sprite: Sprite2D, base_corpo: float, afunda := AFUNDA) -> float:
	var tex := sprite.texture
	if tex == null:
		return 0.0
	var l := linhas_opacas(tex)
	var h := float(tex.get_height())
	var base_img: float = (h - l.x) if sprite.flip_v else l.y     # linha opaca mais baixa na tela
	var meio := h / 2.0 if sprite.centered else 0.0
	var esc := absf(sprite.scale.y) if sprite.scale.y != 0.0 else 1.0
	return (base_corpo + afunda - sprite.position.y) / esc - (base_img - meio)

static func alinhar(sprite: Sprite2D, base_corpo: float, afunda := AFUNDA) -> void:
	sprite.offset.y = offset_y(sprite, base_corpo, afunda)
