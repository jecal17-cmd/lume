extends Node2D
## Mergulho (Manguezal das mares, docs/11): com o poder, a agua funda deixa de devolver a Lume.
## Ela boia na superficie; o botao do mergulho (ou baixo) a leva para o fundo e as direcoes nadam.
## Debaixo da agua o pulo e uma bracada para cima (segurar sobe), para voltar a tona so com ele (pedido do Jean, 20/12).
## Debaixo da agua o folego acaba: sem ar, vale a regra antiga (volta ao chao seguro, -1 de luz).
## Valores para afinar jogando.

const VEL := 200.0
const ACEL := 900.0
const FOLEGO := 20.0            # s debaixo da agua (eram 12: acabava rapido demais, pedido do Jean 20/12)
const RECUPERA := 4.0           # o ar volta 4 vezes mais rapido do que acaba
const BOIA := 8.0               # o corpo boiando fica este tanto abaixo da superficie
const EMPUXO := 260.0           # px/s: sobe sozinha ate a superficie quando ninguem a leva para baixo
const SAIDA := 700.0            # pulo para fora da agua
const AVISO_AR := 0.3           # fracao do folego em que o aviso comeca
const BRACADA := 330.0          # px/s para cima no toque do pulo debaixo da agua

var folego := FOLEGO
var _aguas: Array[Area2D] = []
var _mergulhada := false
var _barra := Line2D.new()

@onready var lume: CharacterBody2D = get_parent()

func _ready() -> void:
	_barra.width = 6.0
	_barra.position = Vector2(0, -62)
	_barra.default_color = Color(0.55, 0.95, 1.0, 0.9)
	_barra.points = PackedVector2Array([Vector2(-24, 0), Vector2(24, 0)])
	_barra.visible = false
	add_child(_barra)

func ativo() -> bool:
	return not _aguas.is_empty()

func entrar(agua: Area2D) -> void:
	if _aguas.is_empty():
		Sons.tocar(agua.get_tree().get_first_node_in_group("player"), "agua", -6.0)
		agua.get_tree().call_group("hud", "botao_agua", true)   # setas de cima e baixo acesas no direcional
	if not _aguas.has(agua):
		_aguas.append(agua)

func sair(agua: Area2D) -> void:
	_aguas.erase(agua)
	if _aguas.is_empty():
		_mergulhada = false
		_sem_agua()

## Pulou para fora: as aguas continuam tocando o corpo por uns quadros, mas ela ja esta no ar.
func largar_superficie() -> void:
	_aguas.clear()
	_mergulhada = false
	_sem_agua()

func _sem_agua() -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "botao_agua", false)

## Bolha de ar: enche o folego.
func respirar() -> void:
	folego = FOLEGO

func largar() -> void:
	_aguas.clear()
	_mergulhada = false
	_sem_agua()
	folego = FOLEGO

## A superficie mais alta das aguas em que ela esta (tuneis emendam retangulos).
func superficie() -> float:
	var y := INF
	for a in _aguas:
		y = minf(y, a.superficie())
	return y

func submersa() -> bool:
	return ativo() and lume.global_position.y > superficie() + BOIA + 14.0

## Chamado pela Lume no lugar do andar enquanto ha agua.
func mover(delta: float) -> void:
	var dir := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if Input.is_action_pressed("mergulho"):
		dir.y = 1.0
	elif Input.is_action_pressed("jump") and _mergulhada:
		dir.y = -1.0     # pulo seguro: nada para cima
	if dir.x != 0.0:
		lume.facing = signi(dir.x)
	var boia_y := superficie() + BOIA
	var na_tona := lume.global_position.y <= boia_y + 6.0
	if dir.y > 0.0:
		_mergulhada = true
	elif na_tona:
		_mergulhada = false
	var quer := dir.limit_length(1.0) * VEL
	if not _mergulhada:
		quer.y = clampf((boia_y - lume.global_position.y) * 8.0, -EMPUXO, EMPUXO)
	elif na_tona and quer.y < 0.0:
		quer.y = 0.0
	lume.velocity = lume.velocity.move_toward(quer, ACEL * delta)
	if Input.is_action_just_pressed("jump") and na_tona:
		lume.velocity.y = -SAIDA
		_mergulhada = false
		lume.sair_da_agua()
		return
	if Input.is_action_just_pressed("jump") and _mergulhada:
		lume.velocity.y = minf(lume.velocity.y, -BRACADA)   # bracada
	if Input.is_action_just_pressed("whistle") and lume._whistle_cd <= 0.0:
		lume._assobiar()
	if Input.is_action_just_pressed("attack") and lume._attack_cd <= 0.0:
		lume._atacar()

func atualizar_folego(delta: float) -> void:
	if submersa():
		folego -= delta
		if folego <= 0.0:
			folego = FOLEGO
			lume.perder_folego()
	else:
		folego = minf(FOLEGO, folego + RECUPERA * delta)
	var f := clampf(folego / FOLEGO, 0.0, 1.0)
	_barra.visible = f < 1.0
	if _barra.visible:
		_barra.scale.x = f
		_barra.default_color.a = 0.9 if f > AVISO_AR or fmod(folego, 0.4) > 0.2 else 0.25
