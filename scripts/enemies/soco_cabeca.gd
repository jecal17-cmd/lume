extends StaticBody2D
## Cabeca do soco-boi: o alvo da bicada. So passa quando o bico esta preso (vulneravel).

var soco: Node2D

func pode_levar_bicada() -> bool:
	return soco != null and soco.vulneravel

func pode_ferir() -> bool:
	return soco != null and soco.pose == "bote"

func levar_dano(_qtd: int, _de: Vector2) -> void:
	if pode_levar_bicada():
		soco.vulneravel = false
		soco.bicado.emit()

func atordoar(_s: float) -> void:
	pass
