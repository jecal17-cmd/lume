extends Node
## GameState (autoload): save local, checkpoint, ecos, itens e salas visitadas.
## O save e um arquivo JSON simples, igual em todas as plataformas (web usa IndexedDB).

const SAVE_PATH := "user://lume_save.json"

var data := {
	"has_save": false,
	"checkpoint_pos": [0, 0],
	"checkpoint_id": "",
	"planar": false,
	"items": [],
	"echoes": [],
	"rooms": [],
	"started": false,
	"fenda_curada": false,
	"licao_assobio": false,
	"atalho_aberto": false,
	"segredos": [],                  # passagens secretas abertas
}

func _ready() -> void:
	load_game()

func new_game() -> void:
	data["has_save"] = true
	data["checkpoint_pos"] = [0, 0]
	data["checkpoint_id"] = ""
	data["planar"] = false
	data["items"] = []
	data["echoes"] = []
	data["rooms"] = []
	data["started"] = true
	data["fenda_curada"] = false
	data["licao_assobio"] = false
	data["atalho_aberto"] = false
	data["segredos"] = []
	save_game()

func continue_game() -> bool:
	return data.get("has_save", false) and data.get("started", false)

func set_checkpoint(id: String, pos: Vector2) -> void:
	data["checkpoint_id"] = id
	data["checkpoint_pos"] = [pos.x, pos.y]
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

func add_room(id: String) -> void:
	if not data["rooms"].has(id):
		data["rooms"].append(id)
		save_game()

func add_segredo(id: String) -> void:
	if not data["segredos"].has(id):
		data["segredos"].append(id)
		save_game()

func set_planar(value: bool) -> void:
	data["planar"] = value
	save_game()

func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in data.keys():
			if parsed.has(k):
				data[k] = parsed[k]
