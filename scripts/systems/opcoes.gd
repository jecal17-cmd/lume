extends Node
## Opcoes (autoload): volume de musica e de efeitos. Fica fora do save do jogo,
## para "Novo jogo" nao apagar a preferencia.

const CAMINHO := "user://lume_opcoes.json"
const CANAIS := ["Musica", "Efeitos"]

var volume := {"Musica": 1.0, "Efeitos": 1.0}
var tremor := true               # desligado: a camera nao treme (acessibilidade)
var mapa_posicao := true         # mostra onde a Lume esta no mapa
var mapa_icones := true

func _ready() -> void:
	for canal in CANAIS:
		if AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	if FileAccess.file_exists(CAMINHO):
		var lido = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if lido is Dictionary:
			for canal in CANAIS:
				volume[canal] = clampf(float(lido.get(canal, 1.0)), 0.0, 1.0)
			definir_tremor(bool(lido.get("tremor", true)), false)
			mapa_posicao = bool(lido.get("mapa_posicao", true))
			mapa_icones = bool(lido.get("mapa_icones", true))
	for canal in CANAIS:
		_aplicar(canal)

func definir(canal: String, valor: float) -> void:
	volume[canal] = clampf(valor, 0.0, 1.0)
	_aplicar(canal)
	_gravar()

func definir_tremor(sim: bool, gravar := true) -> void:
	tremor = sim
	Impacto.tremor = sim
	if gravar:
		_gravar()

func definir_mapa(posicao: bool, icones: bool) -> void:
	mapa_posicao = posicao
	mapa_icones = icones
	_gravar()

func _gravar() -> void:
	var f := FileAccess.open(CAMINHO, FileAccess.WRITE)
	if f:
		var tudo := volume.duplicate()
		tudo["tremor"] = tremor
		tudo["mapa_posicao"] = mapa_posicao
		tudo["mapa_icones"] = mapa_icones
		f.store_string(JSON.stringify(tudo))

func _aplicar(canal: String) -> void:
	var i := AudioServer.get_bus_index(canal)
	AudioServer.set_bus_volume_db(i, linear_to_db(volume[canal]))
	AudioServer.set_bus_mute(i, volume[canal] <= 0.0)
