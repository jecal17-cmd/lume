extends Area2D
## Eco: marca na parede, quase invisivel. O Assobio revela e registra.

const VIDEO_ASSOBIO: VideoStream = preload("res://assets/video/flashback_assobio_placeholder.ogv")
const VIDEO_DUAS_AVES: VideoStream = preload("res://assets/video/flashback_duas_aves_placeholder.ogv")

const Vivo = preload("res://scripts/objects/vivo.gd")

@export var eco_id := "eco_1"
## Eco-licao: aparece so de chegar perto (a Lume ainda nao sabe assobiar para ele).
@export var licao := false
## Eco que ainda nao da para alcancar: brilha de longe, chamando a Lume de volta mais tarde.
@export var chamativo := false
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	Vivo.dar_vida(sprite, Vivo.ECO)
	Vivo.flutuar(sprite, 7.0, 0.04)
	Vivo.faiscas(self, Color(0.55, 1.0, 0.95, 0.7 if GameState.data["echoes"].has(eco_id) or licao or chamativo else 0.25))
	if licao:
		body_entered.connect(_ensinar)
		sprite.modulate = Color(1, 1, 1, 0.9 if GameState.data["licao_assobio"] else 0.35)
		return
	add_to_group("ecos")
	if GameState.data["echoes"].has(eco_id):
		sprite.modulate = Color(1, 1, 1, 0.9)
	else:
		sprite.modulate = Color(1, 1, 1, 0.65 if chamativo else 0.12)

func revelar() -> void:
	if licao or GameState.data["echoes"].has(eco_id):
		return
	GameState.add_echo(eco_id)
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.9, 0.5)
	get_tree().call_group("hud", "mostrar_mensagem", "Um eco apareceu na parede. Veja no Registro (pausa).")
	if eco_id == "eco_ave":
		_lembrar()
	elif eco_id == "eco_guaras":
		_lembrar_guaras()

## A ave grande de luz mostra o Assobio antes das plataformas dormentes.
func _ensinar(body: Node) -> void:
	if not body.is_in_group("player") or GameState.data["licao_assobio"]:
		return
	GameState.data["licao_assobio"] = true
	GameState.save_game()
	create_tween().tween_property(sprite, "modulate:a", 0.9, 0.5)
	await get_tree().create_timer(0.8, false).timeout   # deixa o eco aparecer antes
	var hud := get_tree().get_first_node_in_group("hud")
	hud.lembranca_fechada.connect(func(): hud.mostrar_mensagem("Assobie {whistle} para acordar as plataformas."), CONNECT_ONE_SHOT)
	hud.mostrar_lembranca([], null, VIDEO_ASSOBIO)


## Cada eco guarda uma lembranca: o de duas aves (sala 4) mostra o dueto da ave de luz com a pequena.
func _lembrar() -> void:
	await get_tree().create_timer(1.2, false).timeout
	get_tree().call_group("hud", "mostrar_lembranca", [], null, VIDEO_DUAS_AVES)

## Mangue (M8): os guaras cantando no ninhal; um clarao quente passa fora do quadro, a agua chia
## e eles se calam. Nao aparece quem foi (docs/07). Vira video quando houver.
func _lembrar_guaras() -> void:
	await get_tree().create_timer(1.2, false).timeout
	var c := "res://assets/video/flashback_guaras_placeholder.ogv"
	if ResourceLoader.exists(c):
		get_tree().call_group("hud", "mostrar_lembranca", [], null, load(c))
	else:
		get_tree().call_group("hud", "mostrar_lembranca", [
			"Os guarás cantam no ninhal, vermelhos.",
			"Um clarão quente passa. A água chia.",
			"",
			"Eles se calam.",
		])
