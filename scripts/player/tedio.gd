class_name Tedio
extends RefCounted
## Animação de tédio da Lume (como o Sonic parado): parada e sem apertar nada, ela olha para a tela e pia;
## depois fica brava; depois a lanterna pega fogo; ao voltar a jogar, faz a "baforada" e se acalma.
## Quadros: assets/art/lume_tedio_<estagio>_NN_placeholder.png (tools/preparar_tedio.py).
## Para trocar a quantidade de quadros de um estágio, mude QUADROS e as listas SEQ (numeros = quadro, tempo em s).

signal som(nome: String, volume_db: float, pitch: float)

enum Estagio { NENHUM, OLHA, BRAVA, FOGO, RETORNO }

const T_OLHA := 10.0    # s parada, sem apertar nada, ate olhar para a tela
const T_BRAVA := 2.0    # s depois do primeiro pio
const T_FOGO := 3.0     # s depois de ficar brava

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
const FOGO_ALT := [42.0, 30.0, 36.0]                         # altura de cada pulo (px), em rodizio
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
		_avancar(delta)
		if _t >= _duracao(SEQ[Estagio.RETORNO]["entrada"]):
			_zerar()
		return
	if botao:
		if estagio == Estagio.FOGO:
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
	_t = -0.001      # o som do tempo 0 conta como cruzado no primeiro quadro


## Avanca o relogio da sequencia e toca os sons cujo tempo foi cruzado.
func _avancar(delta: float) -> void:
	var t0 := _t
	_t += delta
	if estagio == Estagio.FOGO:
		_mover_fogo()
	else:      # saiu do fogo (retorno): o corpo volta ao chao depressa, sem teletransporte
		var k := minf(1.0, delta * 18.0)
		mov_pos = mov_pos.lerp(Vector2.ZERO, k)
		mov_esc = mov_esc.lerp(Vector2.ONE, k)
		mov_rot = lerpf(mov_rot, 0.0, k)
	if estagio == Estagio.FOGO:
		if int(floorf(_t / FOGO_PIO_CADA)) > int(floorf(t0 / FOGO_PIO_CADA)) or t0 < 0.0:
			som.emit("pio_desesperado", 0.0, 1.0)
		return
	for x in SONS.get(estagio, []):
		if t0 < float(x[0]) and _t >= float(x[0]):
			som.emit(x[1], x[2], x[3])


func _zerar() -> void:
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
	var alt: float = FOGO_ALT[h % FOGO_ALT.size()]
	var dir := 1.0 if h % 2 == 0 else -1.0      # alterna o lado em que ela "briga"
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
