extends Node
## Animação de tédio (scripts/player/tedio.gd): estágios por tempo parada, retorno ao voltar a jogar.
## Uso: godot --headless res://test/test_tedio.tscn

var fails := 0

func ok(cond: bool, nome: String) -> void:
	if cond:
		print("PASS: ", nome)
	else:
		fails += 1
		print("FAIL: ", nome)

func _rodar(t: Tedio, s: float, quieta := true, botao := false) -> void:
	var n := int(s / 0.05)
	for i in n:
		t.atualizar(0.05, quieta, botao)

func _ready() -> void:
	var t := Tedio.new()
	ok(t.textura() == null, "no inicio nao ha quadro de tedio")
	_rodar(t, 9.8)
	ok(t.estagio == Tedio.Estagio.NENHUM, "9,8 s parada: ainda normal")
	_rodar(t, 0.5)
	ok(t.estagio == Tedio.Estagio.OLHA and t.textura() != null, "10 s: olha para a tela")
	_rodar(t, 2.0)
	ok(t.estagio == Tedio.Estagio.BRAVA, "mais 2 s: brava")
	ok(t.cor_brilho(0.0) == Tedio.COR_BRAVA, "luz vermelha")
	_rodar(t, 3.0)
	ok(t.estagio == Tedio.Estagio.FOGO, "mais 3 s: fogo")
	var vistos := {}
	for i in 40:
		t.atualizar(0.05, true, false)
		vistos[t.textura()] = true
	ok(vistos.size() == 6, "fogo percorre os 6 quadros (%d)" % vistos.size())
	t.atualizar(0.05, true, true)
	ok(t.estagio == Tedio.Estagio.RETORNO, "mexeu depois do fogo: retorno")
	_rodar(t, 1.0, true, true)
	ok(t.estagio == Tedio.Estagio.RETORNO, "retorno nao some de uma vez")
	_rodar(t, 3.0, true, true)
	ok(t.estagio == Tedio.Estagio.NENHUM and t.ocioso == 0.0, "retorno termina e zera")
	# mexer antes do fogo cancela sem retorno
	_rodar(t, 11.0)
	t.atualizar(0.05, true, true)
	ok(t.estagio == Tedio.Estagio.NENHUM, "mexeu no 1o estagio: cancela")
	# sair do chao/andar zera
	_rodar(t, 11.0)
	t.atualizar(0.05, false, false)
	ok(t.estagio == Tedio.Estagio.NENHUM and t.ocioso == 0.0, "andar zera a espera")
	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
