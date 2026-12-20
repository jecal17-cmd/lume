extends Node
## A lamparina reage (roteiro, "Cinco ferramentas"): perto de uma pista ainda nao vista (mural, eco)
## ela pulsa devagar. Quem e pista entra no grupo "pistas" e responde pista_ativa().

const PERTO := 420.0
const PROCURA := 0.2        # s entre uma busca e outra

var _t := 0.0
var _busca := 0.0
var forca := 0.0            # 0 longe, 1 em cima da pista
var _meta := 0.0

func _process(delta: float) -> void:
	_t += delta
	_busca -= delta
	if _busca <= 0.0:
		_busca = PROCURA
		_meta = 0.0
		var eu: Vector2 = get_parent().global_position
		for n in get_tree().get_nodes_in_group("pistas"):
			if n.pista_ativa():
				_meta = maxf(_meta, 1.0 - eu.distance_to(n.global_position) / PERTO)
	forca = move_toward(forca, _meta, delta * 1.5)

## Multiplicador do brilho da lamparina neste quadro.
func brilho() -> float:
	return 1.0 + 0.45 * forca * (0.5 + 0.5 * sin(_t * 4.5))
