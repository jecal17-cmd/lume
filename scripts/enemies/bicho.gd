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
var suave := true                    # liso em 90/120 Hz (Suave); falso em quem prende partes do corpo a pontos do mundo
var ancora_base := true              # pes na base do corpo; false: arte centrada (aranha no fio)
var _esc := 0.0
var vida_corpo := true               # movimento continuo por codigo por cima das poses (docs/01, "Movimento fluido")
var _vida_t := 0.0
var _vida_fase := 0.0                # fase do passo: anda com a distancia, nao com o relogio (o pe nao patina)
var _vida_amassa := Vector2.ONE      # amassa ao pousar / estica no ar, volta devagar (como a Lume)
var _vida_inclina := 0.0
var _vida_tex: Texture2D
var _vida_morfa := Vector2.ONE        # troca de pose sem salto: parte do tamanho da pose anterior e acomoda
var _no_chao_antes := true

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
	_corpo_segue_arte(corpo, rh)
	_iniciar()
	_mostrar(pose)
	if suave:
		Suave.corpo(self)

## Bichos de chao cujo corpo era bem menor que o desenho (a Lume "atravessava" o bicho): o corpo cresce ate
## 90% da caixa opaca da pose de referencia, na escala do jogo. So cresce, e os pes ficam no mesmo chao.
const SEGUE_ARTE := ["calango", "grilo", "jabuti", "sapo", "tatu", "escorpiao", "moreia", "ostra", "cobra", "salamandra", "cigarra"]
func _corpo_segue_arte(corpo: CollisionShape2D, rh: RectangleShape2D) -> void:
	if nome not in SEGUE_ARTE:
		return
	var ref := _textura(pose_ref)
	if ref == null:
		return
	var e := _escala()
	var cx := Pes.caixa(ref).size * e * 0.9
	var novo := Vector2(maxf(tamanho.x, cx.x), maxf(tamanho.y, cx.y))
	if novo == tamanho:
		return
	global_position.y -= (novo.y - tamanho.y) / 2.0
	tamanho = novo
	(corpo.shape as RectangleShape2D).size = novo
	rh.size = novo + Vector2(6, 6)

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
	if vida_corpo:
		_vida(delta)
	# bicada: clarao branco curto e depois avermelhado; o corpo amassa e volta
	if _hit_t > 0.16:
		sprite.modulate = Color(2.2, 2.2, 2.2)
	else:
		sprite.modulate = Color(1.0, 0.6, 0.5) if _hit_t > 0.0 else _tinta()

## Movimento continuo por cima das poses (regra de todos os personagens: se mover como a Lume).
## Parado: respira. Andando: o corpo balanca no ritmo do passo (fase pela distancia andada) e se
## inclina no barranco, em torno dos pes. Pousando: amassa e volta devagar; no ar: estica com a
## velocidade vertical. Sem alocar nada (so Vector2 na pilha).
const PASSO_PX := 22.0                # distancia de um balanco do corpo
func _vida(delta: float) -> void:
	var tex := sprite.texture
	if tex != _vida_tex:
		if _vida_tex != null and tex != null and not sprite.flip_v:
			var a := Pes.caixa(_vida_tex).size
			var b := Pes.caixa(tex).size
			if a.x > 1.0 and a.y > 1.0 and b.x > 1.0 and b.y > 1.0:
				var m := Vector2(clampf(a.x / b.x, 0.6, 1.6), clampf(a.y / b.y, 0.6, 1.6))
				_vida_morfa = m if m.distance_to(Vector2.ONE) > 0.06 else Vector2.ONE
		_vida_tex = tex
	_vida_morfa = _vida_morfa.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
	if _hit_t > 0.0 or sprite.texture == null or sprite.flip_v or pose == "caido":
		return
	_vida_t += delta
	var chao := is_on_floor()
	if chao and not _no_chao_antes:
		_vida_amassa = Vector2(1.12, 0.88)
	_no_chao_antes = chao
	var vx := absf(velocity.x)
	var alvo := Vector2.ONE
	if not chao and ancora_base:
		var k := clampf(-velocity.y / 900.0, -1.0, 1.0)
		alvo = Vector2(1.0 - 0.06 * k, 1.0 + 0.1 * k)     # sobe: estica; cai: encolhe antes de pousar
	_vida_amassa = _vida_amassa.move_toward(alvo, delta * 2.0)
	var respira := 1.0
	var inc := 0.0
	if chao and vx > 8.0:
		_vida_fase += vx * delta / PASSO_PX
		respira = 1.0 + 0.035 * absf(sin(_vida_fase * PI))      # cada passo sobe e desce o corpo
		if get_floor_normal().x != 0.0 and absf(get_floor_normal().x) < 0.75:
			inc = asin(get_floor_normal().x) * 0.9
	else:
		respira = 1.0 + 0.025 * sin(_vida_t * 4.4 + float(get_instance_id() % 7))
	_vida_inclina = lerpf(_vida_inclina, inc, minf(1.0, delta * 12.0))
	var f := Vector2(2.0 - respira, respira) * _vida_amassa * _vida_morfa     # o que cresce em y encolhe um pouco em x
	sprite.scale *= f
	if ancora_base:
		# o pe fica parado: a escala e a inclinacao giram em torno da base da arte
		var pivo := tamanho.y / 2.0 + Pes.AFUNDA
		sprite.rotation = _vida_inclina
		sprite.position = Vector2(sin(_vida_inclina) * f.y * pivo, pivo - cos(_vida_inclina) * f.y * pivo)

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
		if ancora_base and vida_corpo:
			sprite.position.y = 0.0      # o offset dos pes e medido sem o balanco de _vida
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
