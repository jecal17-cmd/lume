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

# parado e salto sao animados (assets/art/rouxinol/); o resto e uma pose desenhada
const POSES := {
	"canto": preload("res://assets/art/rouxinol_chefe_canto_placeholder.png"),
	"cansado": preload("res://assets/art/rouxinol_chefe_cansado_placeholder.png"),
	"ouvindo": preload("res://assets/art/rouxinol_chefe_ouvindo_placeholder.png"),
	"salto": preload("res://assets/art/rouxinol_chefe_salto_placeholder.png"),
	"ameaca": preload("res://assets/art/rouxinol_chefe_ameaca_placeholder.png"),
	"carga_baixa": preload("res://assets/art/rouxinol_chefe_carga_baixa_placeholder.png"),
}

const QUADROS_PARADO := 48      # respira, mexe a cabeca e pisca (12 por segundo)
const QUADROS_VOO := 12         # um bater de asas completo (16 por segundo)
# A arte e em tres quartos: o pe de tras esta desenhado uns 20 px acima do da
# frente. Com a base da imagem no chao, esse pe ficava no ar. A ancora agora e o
# pe de tras; o da frente desce sobre o chao (passo mais perto da camera).
const AFUNDA := 20.0
# onde ficam os pes em cada pose, em px a partir do meio da imagem (arte olhando
# para a esquerda); a sombra de contato vai para baixo deles, nao do meio do corpo
const PES_X := {
	"idle": -44.0, "canto": -40.0, "cansado": -41.0, "ouvindo": -55.0,
	"ameaca": -31.0, "carga_baixa": -17.0,
}
const SOMBRA_Y := 6.0           # entre a altura do pe de tras e a do pe da frente
const TROCA_POSE := 0.14        # s de transicao entre poses

const DURACAO_SALTO := 0.6
const ARCO_SALTO := 140.0       # altura extra no meio do salto

var vulneravel := false
var saltando := false
var _salto: Tween
var _sprite: Sprite2D
var _respira := 0.0
var _pose := "idle"
var _parado: Array[Texture2D] = []
var _voo: Array[Texture2D] = []
var _sombra_pes: Polygon2D
var _t := 0.0
var _amassa := 0.0

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 0
	for i in range(QUADROS_PARADO):
		_parado.append(load("res://assets/art/rouxinol/parado_%02d_placeholder.png" % (i + 1)))
	for i in range(QUADROS_VOO):
		_voo.append(load("res://assets/art/rouxinol/voo_%02d_placeholder.png" % (i + 1)))
	# sombra de contato: sem ela o passaro parece flutuar no fundo
	_sombra_pes = _elipse(62.0, 15.0, Color(0.0, 0.0, 0.0, 0.45))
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
	var pes_x: float = PES_X.get(_pose, 0.0)
	_sombra_pes.position = Vector2(-pes_x if _sprite.flip_h else pes_x, SOMBRA_Y)
	var resp := 1.0
	if _pose == "idle":
		_mostrar(_parado[int(_t * 12.0) % _parado.size()])
	elif _pose == "salto":
		_mostrar(_voo[int(_t * 16.0) % _voo.size()])
	else:
		# poses desenhadas: respiracao leve; cansado respira mais fundo
		var amp := 0.035 if _pose == "cansado" else 0.015
		_respira += delta * (2.0 if _pose == "cansado" else 3.0)
		resp = 1.0 + sin(_respira) * amp
	_sprite.scale = Vector2(1.0 + _amassa, (1.0 - _amassa) * resp)

func _mostrar(tex: Texture2D) -> void:
	_sprite.texture = tex
	# ancora: pe de tras no chao (ver AFUNDA)
	_sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height() + AFUNDA)

func pose(nome: String) -> void:
	if nome != _pose and is_visible_in_tree():
		_deixar_rastro()
	_pose = nome
	_t = 0.0
	if nome == "idle":
		_mostrar(_parado[0])
	elif nome == "salto":
		_mostrar(_voo[0])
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
