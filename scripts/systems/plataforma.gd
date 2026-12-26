extends Node
## Plataforma (autoload): camada de isolamento de loja.
## Tudo que e de uma loja (conquistas Steam, Google Play Games) passa por aqui.
## O nucleo do jogo NUNCA chama Steam ou Google diretamente.
## Versao vazia por padrao: o jogo funciona igual sem nenhuma loja.

var nome_loja := "nenhuma"

func _ready() -> void:
	# Futuro: detectar Steam (Steamworks) ou Google Play Games e ativar aqui.
	pass

func desbloquear_conquista(id: String) -> void:
	# Sem loja por enquanto. Ex.: "achar_12_ecos".
	print("[Plataforma] conquista (sem loja): ", id)

## Pagina de outro jogo da casa na loja ("Mais jogos", no titulo).
func abrir_loja(endereco: String) -> void:
	OS.shell_open(endereco)

func registrar_evento(nome: String, _detalhes := {}) -> void:
	print("[Plataforma] evento: ", nome)
