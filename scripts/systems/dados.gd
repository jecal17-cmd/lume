extends Node
## Conteudo de dados (itens e ecos) carregado de data/*.json.
## Nao e autoload: o HUD instancia quando precisa.

static func carregar(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if not f:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}

## Commit do build em execucao (o Actions grava em data/build.txt antes de exportar; "local" no editor).
static func texto_build() -> String:
	var f := FileAccess.open("res://data/build.txt", FileAccess.READ)
	return f.get_as_text().strip_edges() if f != null else "?"
