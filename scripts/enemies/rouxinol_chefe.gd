extends StaticBody2D
## O semelhante: rouxinol adulto que chega para a luta da Fenda.
## Nao morre e nao causa dano por contato. So o bico conta, e so quando
## a luta deixa (vulneravel = true). Quem decide as fases e scripts/objects/fenda_luta.gd.

signal golpeado

# corpo que a Lume nao atravessa. Se alargar, conferir se a bicada ainda alcanca a area de golpe
const CORPO_MEIA_LARGURA := 120.0
const CORPO_ALTURA := 210.0     # mais alto que o pulo: nao da para passar por cima
const LUME_RAIO := 16.0         # capsula em scenes/player/player.tscn
const EMPURRAO := 600.0         # px/s; maior que a esquiva (400)

# poses animadas: quadros tirados de videos do Gemini (assets/art/rouxinol/<arquivo>_NN_placeholder.png),
# cada uma um ciclo que fecha em si mesmo. pose: [arquivo, quadros, quadros por segundo]
const ANIMADAS := {
	"idle": ["parado", 48, 12.0],     # respira, mexe a cabeca e pisca
	"salto": ["voo", 12, 16.0],       # um bater de asas completo
	"canto": ["canto", 36, 12.0],     # canta: peito pulsa, bico abre e fecha, aneis de luz
	"ouvindo": ["ouvindo", 40, 12.0], # escuta: vira a cabeca, pisca devagar
	"cansado": ["cansado", 54, 12.0], # ofegante, asas caidas tremendo
}
# poses que ainda sao um desenho parado (respiram de leve)
const POSES := {
	"ameaca": preload("res://assets/art/rouxinol_chefe_ameaca_placeholder.png"),
	"carga_baixa": preload("res://assets/art/rouxinol_chefe_carga_baixa_placeholder.png"),
}

const AFUNDA := 8.0             # garras um pouco dentro do chao ou do galho, para pisar
const TROCA_POSE := 0.14        # s de transicao entre poses

const DURACAO_SALTO := 0.6
const ARCO_SALTO := 140.0       # altura extra no meio do salto

var vulneravel := false
var saltando := false
var _salto: Tween
var _sprite: Sprite2D
var _respira := 0.0
var _pose := "idle"
var _quadros := {}               # pose -> Array[Texture2D]
var _sombra_pes: Polygon2D
var _t := 0.0
var _amassa := 0.0

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 0
	for nome in ANIMADAS:
		var lista: Array[Texture2D] = []
		for i in range(ANIMADAS[nome][1]):
			lista.append(load("res://assets/art/rouxinol/%s_%02d_placeholder.png" % [ANIMADAS[nome][0], i + 1]))
		_quadros[nome] = lista
	# sombra de contato: sem ela o passaro parece flutuar no fundo
	_sombra_pes = _elipse(80.0, 11.0, Color(0.0, 0.0, 0.0, 0.45))
	add_child(_sombra_pes)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(200, 200)
	cs.shape = r
	cs.position = Vector2(0, -110)
	add_child(cs)
	pose("idle")

func _process(delta: float) -> void:
	_t += delta
	_amassa = move_toward(_amassa, 0.0, delta * 0.6)
	_sombra_pes.visible = not saltando
	var resp := 1.0
	if _quadros.has(_pose):
		var lista: Array = _quadros[_pose]
		_mostrar(lista[int(_t * ANIMADAS[_pose][2]) % lista.size()])
	else:
		# poses desenhadas: respiracao leve
		_respira += delta * 3.0
		resp = 1.0 + sin(_respira) * 0.015
	_sprite.scale = Vector2(1.0 + _amassa, (1.0 - _amassa) * resp)

func _mostrar(tex: Texture2D) -> void:
	_sprite.texture = tex
	# ancora: pes no chao (base central da textura)
	_sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height() + AFUNDA)

func pose(nome: String) -> void:
	if nome != _pose and is_visible_in_tree():
		_deixar_rastro()
	_pose = nome
	_t = 0.0
	if _quadros.has(nome):
		_mostrar(_quadros[nome][0])
	else:
		_mostrar(POSES[nome])

## A pose anterior some aos poucos por cima da nova, em vez de trocar de estalo.
func _deixar_rastro() -> void:
	var r := Sprite2D.new()
	r.centered = false
	r.texture = _sprite.texture
	r.offset = _sprite.offset
	r.flip_h = _sprite.flip_h
	r.position = _sprite.position
	r.scale = _sprite.scale
	add_child(r)
	var t := r.create_tween()
	t.tween_property(r, "modulate:a", 0.0, TROCA_POSE)
	t.tween_callback(r.queue_free)

func _elipse(raio_x: float, raio_y: float, cor: Color) -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * raio_x, sin(a) * raio_y))
	p.polygon = pts
	p.color = cor
	return p

## Salto em arco ate destino (posicao dos pes). A sombra avisa onde vai pousar.
func saltar(destino: Vector2, pose_final := "idle", duracao := DURACAO_SALTO, arco := ARCO_SALTO) -> void:
	parar_salto()
	saltando = true
	pose("salto")
	var origem := position
	var sombra := _criar_sombra(destino)
	_salto = create_tween()
	_salto.tween_method(func(t: float):
		position = origem.lerp(destino, t) + Vector2(0, -sin(t * PI) * arco)
		sombra.modulate.a = t, 0.0, 1.0, duracao)
	_salto.tween_callback(func():
		saltando = false
		_amassa = 0.09
		pose(pose_final)
		sombra.queue_free())
	_salto.set_meta("sombra", sombra)

func parar_salto() -> void:
	if _salto != null and _salto.is_valid():
		_salto.kill()
		var sombra = _salto.get_meta("sombra")
		if is_instance_valid(sombra):
			sombra.queue_free()
	saltando = false

func _criar_sombra(onde: Vector2) -> Polygon2D:
	var p := _elipse(90.0, 12.0, Color(0.0, 0.0, 0.0, 0.6))
	p.position = onde
	p.modulate.a = 0.0
	get_parent().add_child(p)
	return p

func olhar_para(x: float) -> void:
	# a arte olha para a esquerda
	_sprite.flip_h = x > global_position.x

## Empurra a Lume para fora do corpo, sem atravessar paredes.
## lado: -1 ou 1 forca o lado da saida; 0 sai pelo lado em que ela esta.
func afastar(corpo: CharacterBody2D, delta: float, lado := 0.0) -> void:
	var d := corpo.global_position - global_position
	if d.y < -CORPO_ALTURA or d.y > 0.0 or absf(d.x) >= CORPO_MEIA_LARGURA + LUME_RAIO:
		return
	if lado == 0.0:
		lado = 1.0 if d.x > 0.0 else -1.0
	var falta := CORPO_MEIA_LARGURA + LUME_RAIO - d.x * lado
	corpo.move_and_collide(Vector2(lado * minf(falta, EMPURRAO * delta), 0.0))

## Inclina a cabeca (o corpo, no placeholder) ao ouvir o Assobio.
func inclinar() -> void:
	var lado := 1.0 if _sprite.flip_h else -1.0
	var t := create_tween()
	t.tween_property(_sprite, "rotation", 0.18 * lado, 0.15)
	t.tween_property(_sprite, "rotation", 0.0, 0.35)

func boca() -> Vector2:
	var lado := 1.0 if _sprite.flip_h else -1.0
	return global_position + Vector2(lado * 105.0, -200.0)

func levar_dano(_qtd: int, _de: Vector2) -> void:
	if saltando:
		return
	var t := create_tween()
	if not vulneravel:
		# fora da hora: ele desvia com um pulinho
		t.tween_property(_sprite, "position:y", -34.0, 0.1).set_ease(Tween.EASE_OUT)
		t.tween_property(_sprite, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)
		return
	_sprite.modulate = Color(1.6, 1.3, 1.3)
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
	golpeado.emit()

func atordoar(_segundos: float) -> void:
	pass # o Assobio nao atordoa o semelhante; na fase 2 ele vira contracanto
