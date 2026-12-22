extends Node
## GameState (autoload): save local, checkpoint, ecos, itens e salas visitadas.
## O save e um arquivo JSON simples, igual em todas as plataformas (web usa IndexedDB).

# o teste automatico (test/test_runner.gd) troca por um arquivo proprio
var save_path := "user://lume_save.json"
## Areas do jogo (nome, layout, musica). O teste de areas troca por um arquivo proprio.
var areas_path := "res://data/areas.json"
const AREA_INICIAL := "raizes"

## Penas reacendem a lamparina (definido pelo Jean em 2026-12-12): a cada PENAS_POR_CHAMA penas,
## +1 de luz maxima, de LUZ_INICIAL ate LUZ_FINAL (o jogo todo leva a Lume a 10 chamas).
const PENAS_POR_CHAMA := 4
const LUZ_INICIAL := 5
const LUZ_FINAL := 10
const Dados = preload("res://scripts/systems/dados.gd")

var data := {
	"has_save": false,
	"checkpoint_pos": [0, 0],
	"checkpoint_id": "",
	"checkpoint_area": "raizes",
	"area": "raizes",                # area em que a Lume esta (fase 2: raizes, mangue)
	"planar": false,
	"gancho": false,                 # Raiz-gancho (Raiz-mestra, sala M4)
	"mergulho": false,               # Manguezal das mares
	"brasa": false,                  # Sertao de Brasa
	"garca": false,                  # a Lume evoluida, desde a luta do Boitata (docs/15)
	"items": [],
	"echoes": [],
	"murais": [],
	"rooms": [],
	"started": false,
	"fenda_curada": false,
	"mangue_curado": false,          # luta do soco-boi vencida (area 2)
	"grota_curada": false,           # o Curupira entendeu (area 3)
	"mata_curada": false,            # o Saci parou de girar (area 4)
	"mares_curada": false,           # a Iara largou o canto que nao era dela (area 5)
	"sertao_curado": false,          # a brasa do peito do Mapinguari voltou (area 6)
	"coracao_curado": false,         # o Boitata reconheceu a luz (area 7)
	"bolha_canto": false,            # a bolha que nao abre segue a Lume ate a Fenda
	"final_feito": false,            # o canto voltou: a floresta acordou
	"licao_assobio": false,
	"atalho_aberto": false,
	"marcas": [],                    # marcas do jogador no mapa (x, y do mundo)
	"segredos": [],                  # passagens secretas abertas
}

func _ready() -> void:
	load_game()

func new_game() -> void:
	data["has_save"] = true
	data["checkpoint_pos"] = [0, 0]
	data["checkpoint_id"] = ""
	data["checkpoint_area"] = AREA_INICIAL
	data["area"] = AREA_INICIAL
	data["planar"] = false
	data["gancho"] = false
	data["mergulho"] = false
	data["brasa"] = false
	data["items"] = []
	data["echoes"] = []
	data["murais"] = []
	data["rooms"] = []
	data["started"] = true
	data["fenda_curada"] = false
	data["mangue_curado"] = false
	data["grota_curada"] = false
	data["mata_curada"] = false
	data["mares_curada"] = false
	data["sertao_curado"] = false
	data["coracao_curado"] = false
	data["bolha_canto"] = false
	data["final_feito"] = false
	data["licao_assobio"] = false
	data["atalho_aberto"] = false
	data["segredos"] = []
	data["marcas"] = []
	save_game()

## Atalho de teste (so em build de debug, botao no titulo): comeca direto numa area com os poderes
## anteriores, SEM gravar no save normal. Ao voltar ao titulo, `sair_do_teste` restaura o save de verdade.
var save_teste := false
var _data_antes := {}

func entrar_no_teste(destino: String) -> void:
	if not save_teste:
		_data_antes = data.duplicate(true)
	save_teste = true
	new_game()
	data["planar"] = true
	data["gancho"] = true
	data["fenda_curada"] = true
	data["licao_assobio"] = true
	data["area"] = destino
	data["checkpoint_area"] = destino
	if destino == "grota":
		data["mangue_curado"] = true

func sair_do_teste() -> void:
	if not save_teste:
		return
	save_teste = false
	data = _data_antes.duplicate(true)
	_data_antes = {}

func continue_game() -> bool:
	return data.get("has_save", false) and data.get("started", false)

func set_checkpoint(id: String, pos: Vector2) -> void:
	data["checkpoint_id"] = id
	data["checkpoint_pos"] = [pos.x, pos.y]
	data["checkpoint_area"] = area()
	save_game()

## Area atual e os dados dela (data/areas.json): {"nome", "layout", "musica"}.
func area() -> String:
	return data.get("area", AREA_INICIAL)

func info_area(id := "") -> Dictionary:
	var todas := Dados.carregar(areas_path)
	return todas.get(id if id != "" else area(), {})

func set_area(id: String) -> void:
	data["area"] = id
	save_game()

func get_checkpoint_pos() -> Vector2:
	var p: Array = data.get("checkpoint_pos", [0, 0])
	return Vector2(p[0], p[1])

func add_item(id: String) -> void:
	if not data["items"].has(id):
		data["items"].append(id)
		save_game()

func add_echo(id: String) -> void:
	if not data["echoes"].has(id):
		data["echoes"].append(id)
		save_game()

func add_mural(id: String) -> void:
	if not data["murais"].has(id):
		data["murais"].append(id)
		save_game()

func add_room(id: String) -> void:
	if not data["rooms"].has(id):
		data["rooms"].append(id)
		save_game()

func add_segredo(id: String) -> void:
	if not data["segredos"].has(id):
		data["segredos"].append(id)
		save_game()

## Quantas penas (itens marcados "pena" em data/itens.json) a Lume ja juntou.
func penas() -> int:
	var itens := Dados.carregar("res://data/itens.json")
	var n := 0
	for id in data["items"]:
		if itens.get(id, {}).get("pena", false):
			n += 1
	return n

func luz_maxima() -> int:
	return mini(LUZ_FINAL, LUZ_INICIAL + penas() / PENAS_POR_CHAMA)

## Penas que faltam para a proxima chama (0 quando ja chegou a LUZ_FINAL).
func penas_para_proxima() -> int:
	if luz_maxima() >= LUZ_FINAL:
		return 0
	return PENAS_POR_CHAMA - penas() % PENAS_POR_CHAMA

## Corrida: cada chama que as penas devolvem tambem deixa a Lume mais veloz no chao
## (quanto a mais que o passo normal, de CORRIDA_INICIAL ate CORRIDA_INICIAL + 5 passos).
const CORRIDA_INICIAL := 0.2
const CORRIDA_POR_CHAMA := 0.06

func corrida() -> float:
	return CORRIDA_INICIAL + CORRIDA_POR_CHAMA * (luz_maxima() - LUZ_INICIAL)

func set_planar(value: bool) -> void:
	data["planar"] = value
	save_game()

func save_game() -> void:
	if save_teste:
		return   # atalho de teste: nada vai para o save normal
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in data.keys():
			if parsed.has(k):
				data[k] = parsed[k]
