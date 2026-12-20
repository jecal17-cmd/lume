extends "res://scripts/objects/luta_chefe.gd"
## Luta do Mapinguari (docs/14): gigante de um olho so, lento e pesado, coberto de espinhos secos. A bicada
## resvala nos espinhos: so a Brasa os queima. Ele esta em cima da rachadura fria e nao sai dali por nada.
## 1. Anda, ergue os bracos (0,9 s) e soca: ondas correm pelo chao. O punho fica preso (1,9 s): sem
##    espinhos, e a hora de bicar. Quatro bicadas.
## 2. Os espinhos voltam (e de novo depois de tres acertos). Ele puxa o ar pela boca da barriga e o soco
##    derruba pedras do teto, com sombra no chao. Cinco bicadas.
## 3. Final: ele senta e treme. A brasa do peito dele se apagou. A Brasa da Lume perto dele a acende.
## Valores para afinar jogando.

const ALTO := 420.0              # gigante: 5 vezes a Lume (docs/16)
const K := 1.4                   # as medidas abaixo foram feitas com 300 de altura
const SAI := 420.0               # quanto ele anda para descobrir a rachadura
const LEVA := 0.4                # s da pose de quem levou a bicada
const ACERTOS := [4, 5]
const ANDA := 110.0
const AVISO := 0.9
const PRESO := 1.9
const ONDA_VEL := 520.0
const ONDA_H := 52.0
const PUXA := 170.0
const INALA := 2.4
const PEDRA_AVISO := 1.0

var _map: Node2D
var coberto := true
var _queimou := 0.0
var _ondas: Array = []           # [{"x", "d"}]
var _pedras: Array = []          # [{"x", "t"}]
var _puxando := false
var _t := 0.0
var _peito := 0.0                # brasa do peito acesa (0..1)
var _espera_brasa := false
var _acendeu := false
var _x0 := 0.0

func _preparar() -> void:
	flag = "sertao_curado"
	dicas = ["Queime os espinhos e bique o punho preso", "Fuja da boca e das pedras"]
	arte_muro = "res://assets/art/sertao_muro_placeholder.png"
	ilustra = "res://assets/art/cena_final_sertao_placeholder.png"
	pergunta = "Quem apaga o fogo sem deixar cinza quente?"
	_x0 = dados["lugar"]
	_map = preload("res://scripts/enemies/chefe_corpo.gd").new()
	_map.nome = "mapinguari"
	_map.tam = Vector2(220, 330)
	_map.altura_arte = ALTO
	_map.ritmo = {"anda": 3.4, "inala": 5.0, "senta": 2.2}
	_map.cor = Color(0.36, 0.28, 0.26)
	_map.position = Vector2(_x0, piso_y)
	add_child(_map)
	_map.medir(Vector2(170, 250))
	_map.bicado.connect(_bicado)
	add_to_group("queima")

func _mostrar_curado() -> void:
	coberto = false
	_peito = 1.0
	_map.pose = "calmo"
	_map.position.x = _x0 + SAI

func _limpar() -> void:
	coberto = true
	_ondas.clear()
	_pedras.clear()
	_puxando = false
	_map.ferindo(false)
	_map.vulneravel = false
	_map.pose = "parado"
	_map.position.x = _x0

func area_queima() -> Rect2:
	return Rect2(_map.global_position + Vector2(-120, -340), Vector2(240, 340))

func queimar() -> void:
	if _espera_brasa:
		_acendeu = true
	if not coberto or not lutando():
		return
	coberto = false
	_queimou = 0.6
	for i in 4:
		Impacto.faiscas(get_parent(), _map.global_position + Vector2(randf_range(-90, 90), -50.0 - i * 80.0), Color(1.0, 0.55, 0.2), 10, 220.0)
	Impacto.tremer(get_viewport(), 4.0, 0.2)

func _quadro_luta(delta: float) -> void:
	_t += delta
	_queimou = maxf(0.0, _queimou - delta)
	if _player == null:
		return
	if _puxando:
		var d := _map.position.x - _player.global_position.x
		if absf(d) > 140.0:
			_player.move_and_collide(Vector2(signf(d) * PUXA * delta, 0))
		elif _player.global_position.y > piso_y - 300.0:
			_player.levar_dano(1, _map.global_position)
	for o in _ondas.duplicate():
		o["x"] += o["d"] * ONDA_VEL * delta
		if absf(o["x"] - _player.global_position.x) < 34.0 and _player.global_position.y > piso_y - ONDA_H - 20.0:
			_player.levar_dano(1, Vector2(o["x"], piso_y))
		if o["x"] < arena_esq + 40.0 or o["x"] > arena_dir - 40.0:
			_ondas.erase(o)
	for p in _pedras.duplicate():
		p["t"] += delta
		if p["t"] >= PEDRA_AVISO and not p["caiu"]:
			p["y"] += 1300.0 * delta
			if absf(p["x"] - _player.global_position.x) < 44.0 and absf(p["y"] - _player.global_position.y) < 46.0:
				_player.levar_dano(1, Vector2(p["x"], p["y"]))
			if p["y"] >= piso_y - 20.0:
				p["caiu"] = true
				Impacto.faiscas(get_parent(), to_global(Vector2(p["x"], piso_y - 10.0)), Color(0.6, 0.5, 0.45), 10, 180.0)
				_pedras.erase(p)

func _luta(g: int) -> void:
	_map.pose = "parado"
	if not await _esperar(0.9, g):
		return
	while lutando():
		var fase := estado
		if not await _andar(g):
			return
		if fase == "fase2" and not await _inalar(g):
			return
		if not lutando():
			break
		if not await _socar(g, fase):
			return
	if estado == "final":
		_final(g)

func _andar(g: int) -> bool:
	_map.pose = "anda"
	_map.ferindo(true)
	var t := 0.0
	while t < 2.6:
		var d := _player.global_position.x - _map.position.x
		_map.olhando = signf(d) if d != 0.0 else _map.olhando
		if absf(d) < 320.0 and t > 0.5:
			break
		if absf(d) > 160.0:
			_map.position.x = clampf(_map.position.x + signf(d) * ANDA * get_physics_process_delta_time(), arena_esq + 230.0, arena_dir - 230.0)
		t += get_physics_process_delta_time()
		if not await _quadro(g):
			return false
	_map.ferindo(false)
	return true

func _inalar(g: int) -> bool:
	_map.pose = "inala"
	if not await _esperar(0.6, g):
		return false
	_puxando = true
	var ok := await _esperar(INALA, g)
	_puxando = false
	return ok

func _socar(g: int, fase: String) -> bool:
	var d := _player.global_position.x - _map.position.x
	_map.olhando = signf(d) if d != 0.0 else _map.olhando
	_map.pose = "ergue"
	if not await _esperar(AVISO, g):
		return false
	_map.pose = "soca"
	var frente: float = _map.position.x + _map.olhando * 170.0
	Impacto.tremer(get_viewport(), 9.0, 0.35)
	if absf(_player.global_position.x - frente) < 130.0 and _player.global_position.y > piso_y - 190.0:
		_player.levar_dano(1, _map.global_position)
	for s in [-1.0, 1.0]:
		_ondas.append({"x": _map.position.x + s * 190.0, "d": s})
	if fase == "fase2":
		for dx in [-260.0, 0.0, 260.0]:
			_pedras.append({"x": clampf(_player.global_position.x + dx, arena_esq + 80.0, arena_dir - 80.0), "t": 0.0, "y": piso_y - 900.0, "caiu": false})
	var t := 0.0
	var parou := -1.0
	while t < PRESO and lutando() and estado == fase:
		_map.vulneravel = not coberto and t - parou > 0.45
		if not _map.vulneravel and _foi_bicado:
			_foi_bicado = false
			parou = t
		if parou >= 0.0 and t - parou < LEVA:
			_map.pose = "leva"
		elif t > 0.35:
			_map.pose = "preso"      # os punhos nao saem do chao
		t += get_physics_process_delta_time()
		if not await _quadro(g):
			return false
	_map.vulneravel = false
	_foi_bicado = false
	_map.pose = "parado"
	return await _esperar(0.5, g)

var _foi_bicado := false

func _bicado() -> void:
	_foi_bicado = true
	Impacto.faiscas(get_parent(), _map.global_position + Vector2(_map.olhando * 100.0, -190), Color(1.0, 0.8, 0.5), 10, 180.0)
	var antes := estado
	_contar(ACERTOS[0] if estado == "fase1" else ACERTOS[1], 2)
	if estado == "fase2" and (antes == "fase1" or acertos == 3):
		coberto = true

# ---------- final ----------
func _final(g: int) -> void:
	_map.ferindo(false)
	_map.vulneravel = false
	coberto = false
	_map.pose = "senta"
	_ondas.clear()
	_pedras.clear()
	if not await _esperar(1.2, g):
		return
	_acendeu = false
	_espera_brasa = true
	_player.light = _player.max_light
	_player.light_changed.emit(_player.light, _player.max_light)
	get_tree().call_group("hud", "mostrar_mensagem", "Ele treme de frio. {brasa} perto dele.")
	while not _acendeu:
		if not await _quadro(g):
			return
	_espera_brasa = false
	_cena(true)
	_map.pose = "acende"
	create_tween().tween_property(self, "_peito", 1.0, 1.6)
	if not await _esperar(1.8, g):
		return
	_map.pose = "calmo"
	if not await _esperar(1.0, g):
		return
	# sai de cima da rachadura: era ela que ele tapava com o corpo
	_map.pose = "anda"
	_map.olhando = 1.0
	create_tween().tween_property(_map, "position:x", _x0 + SAI, 2.6)
	if not await _esperar(2.7, g):
		return
	_map.olhando = -1.0
	_map.pose = "calmo"
	if not await _esperar(0.8, g):
		return
	_encerrar()

func _draw() -> void:
	# a rachadura fria embaixo dele
	draw_polyline(PackedVector2Array([Vector2(_x0 - 170, piso_y + 4), Vector2(_x0 - 70, piso_y + 12), Vector2(_x0 + 10, piso_y + 3), Vector2(_x0 + 90, piso_y + 14), Vector2(_x0 + 180, piso_y + 5)]), Color(0.05, 0.06, 0.1), 9.0)
	if not lutando() and absf(_map.position.x - _x0) > 60.0:
		for i in 8:
			var k := fmod(_t * 0.5 + i * 0.125, 1.0)
			draw_circle(Vector2(_x0 - 90 + i * 26, piso_y - k * 260.0), 5.0 + 8.0 * k, Color(0.65, 0.85, 1.0, 0.22 * (1.0 - k)))
	var m: Vector2 = _map.position
	if coberto and lutando():      # espinhos saindo do pelo, por tras do corpo: so a Brasa os tira
		for i in 15:
			var an := lerpf(-PI * 1.08, PI * 0.08, i / 14.0)
			var d := Vector2(cos(an), sin(an))
			var b := m + (Vector2(0, -112) + d * Vector2(70, 92)) * K
			var p := d * (44.0 + 12.0 * sin(i * 2.3) + 3.0 * sin(_t * 2.0 + i)) * K
			draw_colored_polygon(PackedVector2Array([b - d.orthogonal() * 12.0, b + p, b + d.orthogonal() * 12.0]), Color(0.3, 0.2, 0.15))
			draw_line(b, b + p * 0.92, Color(0.62, 0.45, 0.3), 2.0)
	if _peito > 0.0:
		var alto := 0.62 if _map.pose == "calmo" else (0.46 if _map.pose == "acende" else 0.6)
		var c := m + Vector2(_map.olhando * 6.0, -ALTO * alto)      # a brasa esta na arte; aqui so o calor em volta
		if _map.pose != "calmo" and _map.pose != "acende":      # nas outras poses o peito e um buraco escuro
			draw_circle(c, 22.0 * _peito, Color(1.0, 0.45, 0.12, 0.9))
			draw_circle(c, 11.0 * _peito, Color(1.0, 0.9, 0.55))
		for r in [70.0, 46.0, 26.0]:
			draw_circle(c, r * _peito * (1.0 + 0.06 * sin(_t * 3.0)), Color(1.0, 0.5, 0.15, 0.13))
	for o in _ondas:
		var a := 0.85
		draw_colored_polygon(PackedVector2Array([Vector2(o["x"] - 34 * o["d"], piso_y), Vector2(o["x"] - 12 * o["d"], piso_y - ONDA_H), Vector2(o["x"] + 12 * o["d"], piso_y - ONDA_H * 0.8), Vector2(o["x"] + 34 * o["d"], piso_y)]), Color(0.55, 0.42, 0.34, a))
	for p in _pedras:
		var k2 := clampf(p["t"] / PEDRA_AVISO, 0.0, 1.0)
		draw_colored_polygon(_elipse(Vector2(p["x"], piso_y + 2.0), Vector2(8.0 + 38.0 * k2, 8.0)), Color(0, 0, 0, 0.5))
		if p["t"] >= PEDRA_AVISO:
			draw_colored_polygon(PackedVector2Array([Vector2(p["x"] - 34, p["y"] + 18), Vector2(p["x"] - 20, p["y"] - 26), Vector2(p["x"] + 22, p["y"] - 30), Vector2(p["x"] + 36, p["y"] + 14), Vector2(p["x"] + 4, p["y"] + 30)]), Color(0.36, 0.28, 0.26))
	if _puxando:
		for i in 14:
			var k3 := fmod(_t * 1.6 + i * 0.071 * 3.0, 1.0)
			for s in [-1.0, 1.0]:
				draw_line(m + Vector2(s * (620.0 * (1.0 - k3) + 60.0), -90.0 - 140.0 * sin(i * 1.7) * (1.0 - k3)), m + Vector2(s * (620.0 * (1.0 - k3) + 110.0), -90.0 - 150.0 * sin(i * 1.7) * (1.0 - k3)), Color(0.9, 0.8, 0.7, 0.4 * k3), 3.0)

func _elipse(c: Vector2, r: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 14:
		p.append(c + Vector2(cos(TAU * i / 14.0) * r.x, sin(TAU * i / 14.0) * r.y))
	return p
