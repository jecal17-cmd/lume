class_name Tedio
extends RefCounted
## Animação de tédio da Lume (como o Sonic parado): parada e sem apertar nada, ela olha para a tela e pia;
## depois fica brava; depois a lanterna pega fogo; ao voltar a jogar, faz a "baforada" e se acalma.
## Quadros: assets/art/lume_tedio_<estagio>_NN_placeholder.png (tools/preparar_tedio.py).
## Para trocar a quantidade de quadros de um estágio, mude QUADROS e as listas SEQ (numeros = quadro, tempo em s).

signal som(nome: String, volume_db: float, pitch: float)

enum Estagio { NENHUM, OLHA, BRAVA, FOGO, RETORNO }

const T_OLHA := 20.0    # s parada, sem apertar nada, ate olhar para a tela (Jean, 24/12: antes era 10, rapido demais)
const T_BRAVA := 10.0   # s depois do primeiro pio
const T_FOGO := 10.0    # s depois de ficar brava

const QUADROS := {"olha": 6, "brava": 12, "fogo": 12, "retorno": 12}   # quantos quadros ha em cada estagio

# [quadro, segundos]; "entrada" toca uma vez, "loop" repete ate o proximo estagio
const SEQ := {
	Estagio.OLHA: {
		"entrada": [[2, 0.14], [3, 0.14], [4, 0.45], [5, 0.30], [6, 0.25]],
		"loop": [[4, 0.9], [6, 0.5]],
	},
	Estagio.BRAVA: {
		# luminaria vermelha e tres pios, cada um mais forte
		# 1-6: folha original; 7-12: intermediarios (franzir, abrir e fechar o bico)
		"entrada": [[1, 0.3], [7, 0.2], [2, 0.25], [3, 0.25], [8, 0.07], [9, 0.07], [4, 0.2], [11, 0.07], [3, 0.08], [8, 0.07], [9, 0.07], [5, 0.2], [11, 0.07], [3, 0.08], [8, 0.07], [10, 0.08], [6, 0.25], [11, 0.07], [12, 0.1], [3, 0.1]],
		"loop": [[3, 0.7], [4, 0.3]],
	},
	Estagio.FOGO: {
		"entrada": [],
		# 1-6: folha original; 7-12: intermediarios do pulo. O quadro 4 (asa virou mao) esta fora ate ser redesenhado
		"loop": [[1, 0.12], [7, 0.12], [8, 0.12], [9, 0.12], [3, 0.12], [10, 0.14], [5, 0.12], [11, 0.12], [12, 0.12], [6, 0.12]],
	},
	Estagio.RETORNO: {
		# 1-6: folha original; 7-12: intermediarios (virar, ofegar, olhar de lado, respirar, soprar)
		"entrada": [[1, 0.3], [8, 0.25], [2, 0.3], [9, 0.25], [3, 0.3], [10, 0.3], [4, 0.25], [11, 0.25], [12, 0.35], [5, 0.25], [7, 0.25], [6, 0.3]],
		"loop": [],
	},
}
# sons: [segundos desde o inicio do estagio, nome, volume dB, pitch]; os tempos seguem as listas SEQ acima
const SONS := {
	Estagio.OLHA: [[0.73, "pio_suave", 0.0, 1.0]],
	Estagio.BRAVA: [[1.14, "pio_alto", -6.0, 0.95], [1.63, "pio_alto", -3.0, 1.0], [2.13, "pio_alto", 0.0, 1.08]],
	Estagio.RETORNO: [[1.8, "baforada", 0.0, 1.0]],
}
# fogo: pulos continuos. O corpo se mexe todo quadro por codigo (arco, achatar e esticar, inclinar);
# so a troca de pose e a ~15 quadros por segundo (11 poses por pulo de FOGO_P segundos)
const FOGO_P := 0.75
const FOGO_POSES := [7, 7, 8, 3, 9, 5, 10, 11, 12, 6, 1]   # agacha, impulso, sobe, asas abertas, desce, pousa
const FOGO_ALT_MIN := 24.0                                   # altura de cada pulo (px), entre os dois
const FOGO_ALT_MAX := 52.0
const FOGO_AGACHA := 0.18                                    # fracao do ciclo agachada (antes do impulso)
const FOGO_POUSA := 0.82                                     # fracao do ciclo em que os pes tocam o chao
const PES_QUADRO := 39.0                                     # pes abaixo do centro do quadro (px da textura)
const FOGO_PIO_CADA := 2.2        # no fogo, o pio desesperado se repete a cada tanto (o som dura ~2 s)
const NOME := {
	Estagio.OLHA: "olha", Estagio.BRAVA: "brava", Estagio.FOGO: "fogo", Estagio.RETORNO: "retorno",
}
const RETORNO_TRAVA_S := 3.2   # s sem controle durante o retorno ("nao volta de uma vez"); 0 = sem trava. Dano devolve o controle na hora

const COR_NORMAL := Color(0.6, 1.0, 0.7)
const COR_BRAVA := Color(1.0, 0.25, 0.2)
const COR_FOGO := Color(1.0, 0.6, 0.15)

var estagio: int = Estagio.NENHUM
var ocioso := 0.0
var _t := 0.0                      # tempo dentro da sequencia atual
var _no_loop := false
var _tex: Dictionary = {}          # estagio -> Array[Texture2D]
var _acoes: Array[StringName] = []
# movimento por codigo, lido pelo player a cada quadro (sem alocar nada)
var mov_pos := Vector2.ZERO        # deslocamento do desenho (px)
var mov_esc := Vector2.ONE         # achatar e esticar (pes ficam no chao: o player compensa)
var mov_rot := 0.0                 # inclinacao (rad)
var _al_pos := Vector2.ZERO        # alvo do movimento nos estagios calmos
var _al_esc := Vector2.ONE
var _al_rot := 0.0
var liberado: StringName = &""     # comando que tirou a Lume do fogo: ela o executa depois da baforada
var liberado_segurando := false    # o jogador ainda o segura quando ela se solta
var _comando: StringName = &""
var _prox_pio := 0.0               # fogo: quando toca o proximo pio
var _n_pios := 0


func _init() -> void:
	for e in NOME:
		var lista: Array[Texture2D] = []
		for n in range(1, int(QUADROS[NOME[e]]) + 1):
			lista.append(load("res://assets/art/lume_tedio_%s_%02d_placeholder.png" % [NOME[e], n]))
		_tex[e] = lista
	for a in InputMap.get_actions():       # entrada sempre pelas acoes do InputMap (regra 5)
		if not String(a).begins_with("ui_"):
			_acoes.append(a)


func algum_botao() -> bool:
	for a in _acoes:
		if Input.is_action_pressed(a):
			return true
	return false


## Entrega (uma vez) o comando guardado durante a baforada; vazio se nao ha.
func pegar_comando() -> StringName:
	var c := liberado
	liberado = &""
	return c


func _primeira_acao() -> StringName:
	for a in _acoes:
		if Input.is_action_pressed(a):
			return a
	return &""


func ativo() -> bool:
	return estagio != Estagio.NENHUM


## A Lume esta fazendo o retorno e nao obedece ao jogador.
func travado() -> bool:
	return estagio == Estagio.RETORNO and _t < RETORNO_TRAVA_S


## Dano ou qualquer coisa que tire a Lume da pose: corta a animacao e devolve o controle.
func cancelar() -> void:
	_zerar()


## Chame uma vez por quadro. quieta: no chao e sem andar; botao: algum botao apertado.
func atualizar(delta: float, quieta: bool, botao: bool) -> void:
	if not quieta:
		_zerar()
		return
	if estagio == Estagio.RETORNO:
		if _comando != &"" and _t < RETORNO_TRAVA_S:
			liberado_segurando = Input.is_action_pressed(_comando)
		_avancar(delta)
		if _t >= _duracao(SEQ[Estagio.RETORNO]["entrada"]):
			_zerar()
		return
	if botao:
		if estagio == Estagio.FOGO:
			_comando = _primeira_acao()
			_iniciar(Estagio.RETORNO)
		else:
			_zerar()
		return
	ocioso += delta
	_avancar(delta)
	var alvo := Estagio.NENHUM
	if ocioso >= T_OLHA + T_BRAVA + T_FOGO:
		alvo = Estagio.FOGO
	elif ocioso >= T_OLHA + T_BRAVA:
		alvo = Estagio.BRAVA
	elif ocioso >= T_OLHA:
		alvo = Estagio.OLHA
	if alvo != estagio and alvo != Estagio.NENHUM:
		_iniciar(alvo)


func textura() -> Texture2D:
	if estagio == Estagio.NENHUM:
		return null
	if estagio == Estagio.FOGO:
		var pf := fmod(maxf(_t, 0.0), FOGO_P) / FOGO_P
		return _tex[estagio][int(FOGO_POSES[mini(int(pf * FOGO_POSES.size()), FOGO_POSES.size() - 1)]) - 1]
	var seq: Dictionary = SEQ[estagio]
	var entrada: Array = seq["entrada"]
	var t := maxf(_t, 0.0)
	var d_ent := _duracao(entrada)
	if not entrada.is_empty() and t < d_ent:
		return _tex[estagio][int(_achar(entrada, t)) - 1]
	var lp: Array = seq["loop"]
	if lp.is_empty():
		return _tex[estagio][int(_achar(entrada, d_ent - 0.001)) - 1]
	t = fmod(t - d_ent, _duracao(lp))
	return _tex[estagio][int(_achar(lp, t)) - 1]


## Cor da luz da lamparina (verde-agua; vermelha brava; laranja e tremida no fogo).
func cor_brilho(tempo: float) -> Color:
	match estagio:
		Estagio.BRAVA:
			return COR_BRAVA
		Estagio.FOGO:
			return COR_FOGO.lerp(Color(1.0, 0.85, 0.3), 0.5 + 0.5 * sin(tempo * 25.0))
	return COR_NORMAL


func _iniciar(e: int) -> void:
	estagio = e
	_prox_pio = 0.0
	_n_pios = 0
	_t = -0.001      # o som do tempo 0 conta como cruzado no primeiro quadro


## Avanca o relogio da sequencia e toca os sons cujo tempo foi cruzado.
func _avancar(delta: float) -> void:
	var t0 := _t
	_t += delta
	if estagio == Estagio.FOGO:
		_mover_fogo()
		if t0 < 0.0 or _t >= _prox_pio:      # sem limite de tempo nem de repeticoes: so para quando o jogador volta
			som.emit("pio_desesperado", 0.0, 0.93 + 0.15 * _sorte(_n_pios))
			_n_pios += 1
			_prox_pio = _t + FOGO_PIO_CADA + 0.5 * _sorte(_n_pios + 50)
		return
	if estagio == Estagio.RETORNO and t0 < RETORNO_TRAVA_S and _t >= RETORNO_TRAVA_S:
		liberado = _comando          # acabou a baforada: o que o jogador mandou agora vale
	_mover_calma(maxf(_t, 0.0))
	var k := minf(1.0, delta * 18.0)      # suaviza a entrada de cada estagio (vem do fogo, da pose parada...)
	mov_pos = mov_pos.lerp(_al_pos, k)
	mov_esc = mov_esc.lerp(_al_esc, k)
	mov_rot = lerpf(mov_rot, _al_rot, k)
	for x in SONS.get(estagio, []):
		if t0 < float(x[0]) and _t >= float(x[0]):
			som.emit(x[1], x[2], x[3])


func _zerar() -> void:
	_comando = &""
	mov_pos = Vector2.ZERO
	mov_esc = Vector2.ONE
	mov_rot = 0.0
	estagio = Estagio.NENHUM
	ocioso = 0.0
	_t = 0.0


func _duracao(lista: Array) -> float:
	var s := 0.0
	for p in lista:
		s += float(p[1])
	return s


func _achar(lista: Array, t: float) -> int:
	var acc := 0.0
	for p in lista:
		acc += float(p[1])
		if t < acc:
			return int(p[0])
	return int(lista[lista.size() - 1][0])


## Pulo do fogo, calculado do relogio todo quadro: arco, achatar ao agachar e ao pousar, esticar no ar, inclinar.
func _mover_fogo() -> void:
	var tt := maxf(_t, 0.0)
	var h := int(tt / FOGO_P)
	var p := fmod(tt, FOGO_P) / FOGO_P
	var alt: float = lerpf(FOGO_ALT_MIN, FOGO_ALT_MAX, _sorte(h))     # cada pulo com altura propria: espera longa nao fica mecanica
	var dir := 1.0 if _sorte(h + 1000) < 0.5 else -1.0                 # e o lado em que ela "briga"
	var sq := 0.0      # achatar (0..~0.2)
	var st := 0.0      # esticar
	var y := 0.0
	var q := 0.0
	if p < FOGO_AGACHA:
		sq = lerpf(0.05, 0.17, smoothstep(0.0, 1.0, p / FOGO_AGACHA))
	elif p < FOGO_POUSA:
		q = (p - FOGO_AGACHA) / (FOGO_POUSA - FOGO_AGACHA)
		y = -alt * 4.0 * q * (1.0 - q)
		st = 0.14 * (1.0 - smoothstep(0.0, 0.3, q)) + 0.10 * smoothstep(0.7, 1.0, q)
	else:
		var r := (p - FOGO_POUSA) / (1.0 - FOGO_POUSA)
		sq = lerpf(0.22, 0.05, 1.0 - (1.0 - r) * (1.0 - r))
	mov_esc = Vector2(1.0 + sq * 0.8 - st * 0.5, 1.0 - sq + st)
	mov_pos = Vector2(dir * 6.0 * sin(q * PI), y)
	mov_rot = dir * (0.12 * sin(q * TAU) + 0.04 * sin(tt * 23.0))   # balanca no ar e treme de raiva


## Numero repetivel entre 0 e 1 para cada n (variacao sem sorteio: os testes ficam iguais).
static func _sorte(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


## Pico suave de duracao dur que comeca em t0 (0 fora dele).
static func _pulso(t: float, t0: float, dur: float) -> float:
	if t < t0 or t > t0 + dur:
		return 0.0
	return sin(PI * (t - t0) / dur)


## Movimento por codigo dos estagios parados (olhar, brava, retorno): respirar, estufar no pio, tremer, ofegar.
func _mover_calma(t: float) -> void:
	var y := 0.0
	var sx := 1.0
	var sy := 1.0
	var rot := 0.0
	match estagio:
		Estagio.OLHA:
			var r := sin(t * 2.4)
			sy += 0.014 * r
			sx -= 0.006 * r
			rot += 0.012 * sin(t * 1.3)
			var pu := _pulso(t, 0.55, 0.55)        # estufa e levanta a cabeca no pio
			sy += 0.05 * pu
			rot -= 0.05 * pu
			y -= 3.0 * pu
		Estagio.BRAVA:
			var r := sin(t * 6.0)
			sy += 0.022 * r
			sx -= 0.01 * r
			rot += 0.018 * sin(t * 41.0)          # treme de raiva
			for x in SONS[Estagio.BRAVA]:
				var pu := _pulso(t, float(x[0]) - 0.12, 0.34)
				sx += 0.07 * pu
				sy += 0.04 * pu
				rot -= 0.07 * pu
				y -= 4.0 * pu
		Estagio.RETORNO:
			var ofega := clampf(1.0 - t / 1.4, 0.0, 1.0)       # cansada: peito subindo e descendo
			var r := sin(t * 10.0)
			sy += 0.035 * r * ofega
			sx -= 0.015 * r * ofega
			var ins := smoothstep(1.0, 1.7, t) * (1.0 - smoothstep(1.7, 1.9, t))   # respira fundo antes da baforada
			sy += 0.05 * ins
			var pu := _pulso(t, 1.75, 0.7)         # sopra: inclina para frente e murcha
			sx -= 0.04 * pu
			rot += 0.08 * pu
	_al_pos = Vector2(0.0, y)
	_al_esc = Vector2(sx, sy)
	_al_rot = rot
