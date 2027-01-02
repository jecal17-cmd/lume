extends Node
## Movimento liso em telas de 90 e 120 Hz (autoload). A fisica anda a 60 passos por segundo; sem isto, num celular de
## 120 Hz o corpo anda num quadro e fica parado no outro, e a Lume treme na tela enquanto a camera desliza.
##
## A interpolacao do Godot fica DESLIGADA para a arvore inteira e LIGADA so nos corpos que passam por Suave.corpo().
## Ligar em tudo estraga o desenho: textura troca na hora, mas escala e posicao seriam misturadas entre dois passos
## (no gancho a Lume troca de textura e de escala juntas, 1,3 para 0,26, e piscaria gigante). Por isso so o corpo
## desliza; os desenhos dentro dele mudam no passo certo, como sempre.
##
## Corpo novo que anda em _physics_process: chame Suave.corpo(self) no _ready. Nada que se mova por _process ou por
## tween comum. Teleporte (porta, renascer) nao precisa de nada: um salto maior que SALTO corta direto.

const SALTO := 90.0        # px num passo (5400 px/s): acima disto e teleporte, nao movimento

var _corpos := {}          # Node2D -> onde ele estava no comeco do passo de fisica

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().physics_frame.connect(_guardar)
	RenderingServer.frame_pre_draw.connect(_cortar_teleportes)

func corpo(n: Node2D) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for c in n.get_children():
		_desenho(c)
	if not _corpos.has(n):
		n.child_entered_tree.connect(_desenho)
		n.tree_exited.connect(func(): _corpos.erase(n))
	_corpos[n] = n.global_position

## O que esta dentro do corpo (arte, brilho, caixas) segue o corpo, mas muda no proprio passo.
func _desenho(c: Node) -> void:
	if c is CanvasItem and not c is Camera2D and c.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_INHERIT:
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _guardar() -> void:
	for n: Node2D in _corpos:
		_corpos[n] = n.global_position

func _cortar_teleportes() -> void:
	for n: Node2D in _corpos:
		if n.global_position.distance_squared_to(_corpos[n]) > SALTO * SALTO:
			_corpos[n] = n.global_position
			n.reset_physics_interpolation()

## Quanto o corpo aparece atras da posicao da fisica neste quadro. Para o que e desenhado em coordenadas do mundo e
## precisa encostar nele (a raiz do gancho): ponto_do_mundo + Suave.atraso(corpo).
func atraso(n: Node2D) -> Vector2:
	if not get_tree().physics_interpolation or not _corpos.has(n):
		return Vector2.ZERO
	var d: Vector2 = _corpos[n] - n.global_position
	if d.length_squared() > SALTO * SALTO:
		return Vector2.ZERO
	return d * (1.0 - Engine.get_physics_interpolation_fraction())
