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

var sons: Array[String] = []

func _som(nome: String, _db: float, _pitch: float) -> void:
	sons.append(nome)

func _ready() -> void:
	var t := Tedio.new()
	t.som.connect(_som)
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
	for i in 60:
		t.atualizar(0.05, true, false)
		vistos[t.textura()] = true
	ok(vistos.size() == 10, "fogo percorre os quadros sem o da mao (%d)" % vistos.size())
	t.atualizar(0.05, true, true)
	ok(t.estagio == Tedio.Estagio.RETORNO, "mexeu depois do fogo: retorno")
	_rodar(t, 1.0, true, true)
	ok(t.estagio == Tedio.Estagio.RETORNO and t.travado(), "retorno trava o controle")
	var dano := Tedio.new()
	_rodar(dano, 16.0)
	dano.atualizar(0.05, true, true)
	dano.cancelar()
	ok(not dano.travado() and not dano.ativo(), "dano devolve o controle na hora")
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
	var n_alto := sons.count("pio_alto")
	ok(sons.count("pio_suave") >= 1 and n_alto >= 3 and sons.count("pio_desesperado") >= 1 and sons.count("baforada") == 1, \
		"sons: suave %d, alto %d, desesperado %d, baforada %d" % [sons.count("pio_suave"), n_alto, sons.count("pio_desesperado"), sons.count("baforada")])
	# espera longa: o xilique nao tem limite de tempo nem de repeticoes, so para quando o jogador volta
	var longo := Tedio.new()
	var n_pios := [0]
	var alturas := {}
	longo.som.connect(func(nome: String, _db: float, _p: float) -> void: n_pios[0] += 1 if nome == "pio_desesperado" else 0)
	_rodar(longo, 15.0)
	var y_max := 0.0
	var seguiu := true
	for i in 36000:            # 10 minutos a 60 quadros por segundo
		longo.atualizar(1.0 / 60.0, true, false)
		if longo.estagio != Tedio.Estagio.FOGO:
			seguiu = false
		y_max = maxf(y_max, -longo.mov_pos.y)
		if i % 45 == 22:   # meio do pulo
			alturas[snappedf(-longo.mov_pos.y, 4.0)] = true
	ok(seguiu and longo.ativo(), "10 min de xilique: continua no fogo")
	ok(n_pios[0] > 200, "10 min de xilique: pios continuam (%d)" % n_pios[0])
	ok(y_max <= Tedio.FOGO_ALT_MAX + 0.1 and y_max > Tedio.FOGO_ALT_MIN, "pulos variam sem passar do maximo (%.1f)" % y_max)
	ok(alturas.size() > 6, "alturas diferentes (%d)" % alturas.size())
	longo.atualizar(0.05, true, true)
	ok(longo.estagio == Tedio.Estagio.RETORNO, "depois de 10 min, qualquer comando volta ao retorno")
	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)
