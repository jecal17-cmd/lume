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
