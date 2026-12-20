extends Area2D
## Pulso do Assobio: um circulo de som que se expande.
## Acorda plataformas dormentes, revela ecos e nos de raiz escondidos e atordoa bichos pequenos.

const MAX_RADIUS := 280.0
const DURATION := 0.45

var _t := 0.0
@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var ring: Line2D = $Line2D

func _ready() -> void:
	add_to_group("pulso")
	body_entered.connect(_atingiu)
	area_entered.connect(_atingiu)
	_desenhar_anel(8.0)
	ring.width = 6.0
	ring.default_color = Color(0.65, 1.0, 0.75, 0.9)

func _physics_process(delta: float) -> void:
	_t += delta
	var frac := clampf(_t / DURATION, 0.0, 1.0)
	var r := MAX_RADIUS * frac
	(shape.shape as CircleShape2D).radius = maxf(r, 8.0)
	# raio direto nos pontos: escalar o Line2D engrossava a linha ate virar disco
	_desenhar_anel(maxf(r, 8.0))
	ring.modulate.a = 1.0 - frac
	if _t >= DURATION:
		queue_free()

func _desenhar_anel(raio: float) -> void:
	var pts := PackedVector2Array()
	for i in range(33):
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a), sin(a)) * raio)
	ring.points = pts

func _atingiu(alvo: Node) -> void:
	if alvo.is_in_group("inimigos") and alvo.has_method("atordoar"):
		alvo.atordoar(2.0)
	elif alvo.is_in_group("dormindo") and alvo.has_method("acordar"):
		alvo.acordar()
	elif alvo.is_in_group("rachada") and alvo.has_method("abrir"):
		alvo.abrir()
	elif alvo.is_in_group("ecos") and alvo.has_method("revelar"):
		alvo.revelar()
	elif alvo.is_in_group("nos_raiz"):
		alvo.revelar()
	elif alvo.is_in_group("ouvintes") and alvo.has_method("ouvir_assobio"):
		alvo.ouvir_assobio()
