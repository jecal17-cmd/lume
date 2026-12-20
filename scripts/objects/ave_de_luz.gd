class_name AveDeLuz
## A ave grande de luz (a mae da Lume): silhueta das lembrancas e do final.

const COR := Color(0.65, 1.0, 0.88)

static func desenhar(em: CanvasItem, p: Vector2, esc: float, a: float, t: float) -> void:
	var bate := sin(t * 2.2) * 16.0
	for k in 3:
		var e := esc * (1.35 - k * 0.17)
		var c := Color(COR, a * [0.1, 0.2, 0.75][k])
		for s in [-1.0, 1.0]:
			em.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 8, -14) * e, p + Vector2(s * 60, -44 - bate) * e,
				p + Vector2(s * 118, -30 - bate * 1.6) * e, p + Vector2(s * 84, -6 - bate) * e,
				p + Vector2(s * 50, 10 - bate * 0.4) * e, p + Vector2(s * 12, 18) * e]), c)
		em.draw_circle(p + Vector2(0, -34) * e, 17.0 * e, c)
		em.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, -22) * e, p + Vector2(14, -22) * e,
			p + Vector2(16, 18) * e, p + Vector2(0, 60) * e, p + Vector2(-16, 18) * e]), c)
	em.draw_circle(p + Vector2(0, 2) * esc, 7.0 * esc, Color(1.0, 0.95, 0.75, a))
