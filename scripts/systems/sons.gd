class_name Sons
extends RefCounted
## Sons curtos do jogo (assets/audio/sons, feitos por tools/gerar_sons.py). Um no por som, que se apaga sozinho.

const PASTA := "res://assets/audio/sons/%s_placeholder.wav"
const JUNTOS := 8            # mais que isso ao mesmo tempo nao se ouve e so pesa

## Toca perto de `onde` (um Node2D da cena). Som de lugar: fica mais fraco longe da Lume.
static func tocar(onde: Node, nome: String, volume := 0.0) -> AudioStreamPlayer2D:
	if onde == null or not onde.is_inside_tree():
		return null
	var arvore := onde.get_tree()
	if arvore.get_nodes_in_group("sons").size() >= JUNTOS:
		return null
	var s := AudioStreamPlayer2D.new()
	s.stream = load(PASTA % nome)
	s.bus = "Efeitos"
	s.volume_db = volume
	s.pitch_scale = randf_range(0.94, 1.06)
	s.max_distance = 1600.0
	s.add_to_group("sons")
	arvore.root.add_child(s)
	if onde is Node2D:
		s.global_position = (onde as Node2D).global_position
	s.finished.connect(s.queue_free)
	s.play()
	return s
