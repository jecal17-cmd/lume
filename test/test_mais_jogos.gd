extends Node
## "Mais jogos" no titulo: abre, mostra todos os jogos com icone e texto, fecha pelo Voltar da tela e pelo do Android.
## Uso: godot --headless res://test/test_mais_jogos.tscn

const MaisJogos := preload("res://scripts/ui/mais_jogos.gd")

var fails := 0

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _ready() -> void:
	var lista := MaisJogos.jogos()
	var ids := lista.map(func(j): return j["id"])
	for id in ["vertente", "cobertura", "correnteza"]:
		ok(id in ids, "%s esta na lista" % id)
	for j in lista:
		ok(ResourceLoader.exists(MaisJogos.ICONES % j["id"]) and j["texto"].length() > 20 and j["situacao"] != "", "%s completo" % j["nome"])
	var t: Control = load("res://scenes/ui/title.tscn").instantiate()
	add_child(t)
	await get_tree().process_frame
	t.get_node("MaisJogos").pressed.emit()
	await get_tree().process_frame
	ok(t._jogos != null and not t._menu.visible, "o botao abre a tela")
	var voltar: Array = t._jogos.find_children("*", "Button", true, false).filter(func(b): return b.text == "Voltar")
	voltar[0].pressed.emit()
	await get_tree().process_frame
	ok(t._jogos == null and t._menu.visible, "Voltar fecha")
	t._mais_jogos()
	t.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().process_frame
	ok(t._jogos == null and t._menu.visible, "o voltar do Android fecha a tela e nao o jogo")
	print("mais jogos falhas=", fails)
	get_tree().quit(1 if fails > 0 else 0)
