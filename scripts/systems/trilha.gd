extends AudioStreamPlayer
## Trilha que cresce (roteiro): quase muda, e um instrumento volta a cada canto recuperado. Todos tocam em
## sincronia (AudioStreamSynchronized) e so o volume muda. Arquivos: tools/gerar_trilha.py.

const PASTA := "res://assets/audio/trilha/%s_placeholder.ogg"
## instrumento -> canto que o traz de volta ("" = sempre, nas areas com "trilha")
const CAMADAS := [["base", ""], ["berimbau", "mangue_curado"], ["violao", "grota_curada"], ["flauta", "mata_curada"],
	["cuica", "mares_curada"], ["violao2", "sertao_curado"], ["flauta2", "coracao_curado"]]
const MUDO := -60.0
const ENTRADA := 4.0        # s para um instrumento entrar

var _sinc: AudioStreamSynchronized
var _vol: Array[float] = []
var _na_area := false

func _ready() -> void:
	bus = "Musica"
	volume_db = -2.0
	_sinc = AudioStreamSynchronized.new()
	_sinc.stream_count = CAMADAS.size()
	for i in CAMADAS.size():
		var s: AudioStreamOggVorbis = load(PASTA % CAMADAS[i][0])
		s.loop = true
		_sinc.set_sync_stream(i, s)
		_sinc.set_sync_stream_volume(i, MUDO)
		_vol.append(0.0)
	stream = _sinc

## Quanto cada instrumento deve soar agora (0 ou 1). No mangue, tudo calado ate o canto dele voltar.
func alvo(i: int) -> float:
	if not _na_area:
		return 0.0
	var info := GameState.info_area()
	var pede: String = info.get("trilha", "")
	if pede != "sempre" and not GameState.data.get(pede, false):
		return 0.0
	var flag: String = CAMADAS[i][1]
	return 1.0 if flag == "" or GameState.data.get(flag, false) else 0.0

func entrar_area() -> void:
	_na_area = GameState.info_area().has("trilha")

func _process(delta: float) -> void:
	var soando := false
	for i in _vol.size():
		_vol[i] = move_toward(_vol[i], alvo(i), delta / ENTRADA)
		_sinc.set_sync_stream_volume(i, linear_to_db(_vol[i]) if _vol[i] > 0.001 else MUDO)
		soando = soando or _vol[i] > 0.0
	if soando and not playing:
		play()
	elif playing and not soando:
		stop()

func instrumentos() -> Array:
	return range(_vol.size()).filter(func(i): return _vol[i] > 0.5).map(func(i): return CAMADAS[i][0])
