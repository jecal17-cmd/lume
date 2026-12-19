extends CharacterBody2D
## Base dos bichos novos das Raizes (aranha, sapo, formigas, lacraia, taturana, tatu-bola).
## Cria o proprio corpo e a Hitbox (sem .tscn), segue a regra do dano "quem alcanca primeiro"
## (docs/01) e mostra a arte de assets/art/bichos/<nome>_<pose>_placeholder.png.
## Sem arte ainda, desenha uma forma simples na cor do bicho.

const RECUO := 0.35
const GRAVIDADE := 1800.0

@export var hp := 2

var nome := "bicho"
var variante := ""                 # arte de outra area (ex.: "mangue": aranha_mangue_<pose>_placeholder.png)
var tamanho := Vector2(40, 28)       # corpo (a Hitbox e 6 px maior)
var cor := Color(0.5, 0.4, 0.3)
var fere_sempre := false             # espinhos: fere mesmo bicado
var pose := "parado"
var pose_ref := "parado"             # a arte de todas as poses usa a escala desta
var largura_arte := 0.0              # >0: a pose_ref fica com esta largura (bichos compridos)
var ancora_base := true              # pes na base do corpo; false: arte centrada (aranha no fio)
var _esc := 0.0

var _recuo := 0.0
var _hit_t := 0.0
var _dying := false
var _player: Node2D
var _texturas := {}
var sprite: Sprite2D
var hitbox: Area2D
var _forma_hit: CollisionShape2D

func _ready() -> void:
	add_to_group("inimigos")
	collision_layer = 4
	collision_mask = 1
	var corpo := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	corpo.shape = r
	add_child(corpo)
	hitbox = Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 2
	_forma_hit = CollisionShape2D.new()
	var rh := RectangleShape2D.new()
	rh.size = tamanho + Vector2(6, 6)
	_forma_hit.shape = rh
	hitbox.add_child(_forma_hit)
	add_child(hitbox)
	hitbox.body_entered.connect(_tocou)
	sprite = Sprite2D.new()
	add_child(sprite)
	_iniciar()
	_mostrar(pose)

## Para os filhos: estado inicial.
func _iniciar() -> void:
	pass

func _jogador() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	return _player

func _physics_process(delta: float) -> void:
	if _dying:
		return
	_hit_t = maxf(0.0, _hit_t - delta)
	if _recuo > 0.0:
		_recuo -= delta
		if _recuo <= 0.0:
			hitbox.monitoring = true
	_mover(delta)
	_mostrar(pose)
	# bicada: clarao branco curto e depois avermelhado; o corpo amassa e volta
	if _hit_t > 0.16:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	else:
		sprite.modulate = Color(1.0, 0.6, 0.5) if _hit_t > 0.0 else _tinta()

## Para os filhos: movimento por quadro.
func _mover(_delta: float) -> void:
	pass

## Para os filhos: cor do sprite fora do piscar de dano (atordoado fica azulado).
func _tinta() -> Color:
	return Color.WHITE

## Para os filhos: a bicada pega agora? (tatu em bola, lacraia no teto: nao)
func pode_levar_bicada() -> bool:
	return true

## Para os filhos: o contato fere agora?
func pode_ferir() -> bool:
	return true

func levar_dano(qtd: int, de: Vector2) -> void:
	if _dying or not pode_levar_bicada():
		return
	hp -= qtd
	_recuo = RECUO
	_hit_t = 0.22
	hitbox.set_deferred("monitoring", false)
	_ao_levar_dano(de)
	if hp <= 0:
		_morrer(de)
	elif sprite != null:
		var esc := sprite.scale
		sprite.scale = esc * Vector2(1.2, 0.8)
		sprite.create_tween().tween_property(sprite, "scale", esc, 0.18)

## Para os filhos: empurrao e troca de estado ao levar a bicada.
func _ao_levar_dano(de: Vector2) -> void:
	velocity.x = signf(global_position.x - de.x) * 240.0

func atordoar(segundos: float) -> void:
	if not _dying:
		_ao_assobio(segundos)

## Para os filhos: reacao ao Assobio.
func _ao_assobio(_segundos: float) -> void:
	pass

func _tocou(body: Node) -> void:
	if _dying or not pode_ferir():
		return
	if body.is_in_group("player") and body.has_method("levar_dano"):
		body.levar_dano(1, global_position, self)

## Derrubado: o Desfecho joga o bicho para tras, ele cai no chao de verdade, fica de costas
## e se apaga em brasas (docs/01, "Contato e impacto").
func _morrer(de := Vector2.INF) -> void:
	_dying = true
	hitbox.set_deferred("monitoring", false)
	sprite.visible = true
	_ao_morrer()
	if de == Vector2.INF:
		de = global_position - Vector2(1, 0)
	Desfecho.comecar(self, sprite, tamanho.y / 2.0, de, _textura("caido"))

## Para os filhos: arrumar o que nao e o corpo (fio da aranha, rotacao da bola).
func _ao_morrer() -> void:
	pass

# ---------- desenho ----------

func _textura(p: String) -> Texture2D:
	if not _texturas.has(p):
		var tex: Texture2D = null
		if variante != "":
			tex = _carregar("res://assets/art/bichos_%s/%s_%s_%s_placeholder.png" % [variante, nome, variante, p])
			if tex == null and not p.contains("_"):
				tex = _carregar("res://assets/art/bichos_%s/%s_%s_%s_1_placeholder.png" % [variante, nome, variante, p])
		if tex == null:
			tex = _carregar("res://assets/art/bichos/%s_%s_placeholder.png" % [nome, p])
		_texturas[p] = tex
	return _texturas[p]

func _carregar(caminho: String) -> Texture2D:
	return load(caminho) if ResourceLoader.exists(caminho) else null

## Numero do quadro de um ciclo de n quadros a fps quadros por segundo (comeca em 1).
func _quadro(t: float, n: int, fps: float) -> int:
	return 1 + int(t * fps) % n

## Mostra a pose; sem arte, cai no desenho simples (_draw).
func _mostrar(p: String) -> void:
	var tex := _textura(p)
	if tex == null:
		tex = _textura("parado")
	sprite.texture = tex
	if tex != null:
		var esc := _escala()
		sprite.scale = Vector2(esc, esc)
		if ancora_base:
			Pes.alinhar(sprite, tamanho.y / 2.0)   # a base opaca da arte encosta no chao
		else:
			sprite.offset.y = 0.0
	queue_redraw()

## Uma escala so para todas as poses (o sapo saltando fica mais alto que parado, como na folha):
## a pose_ref cobre o corpo pela altura (ou pela largura_arte).
func _escala() -> float:
	if _esc <= 0.0:
		var ref := _textura(pose_ref)
		if ref == null:
			ref = sprite.texture
		if largura_arte > 0.0:
			_esc = largura_arte / ref.get_width()
		else:
			_esc = (tamanho.y + 10.0) / ref.get_height() * _escala_arte()
	return _esc

## Para os filhos: arte maior que o corpo (pernas, antenas).
func _escala_arte() -> float:
	return 1.3

func _draw() -> void:
	if sprite != null and sprite.texture != null:
		return
	var c := Color(1.0, 0.6, 0.5) if _hit_t > 0.0 else cor * _tinta()
	_desenho_provisorio(c)

## Para os filhos: forma provisoria enquanto nao ha arte.
func _desenho_provisorio(c: Color) -> void:
	draw_rect(Rect2(-tamanho / 2.0, tamanho), c)
