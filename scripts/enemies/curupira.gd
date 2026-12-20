extends "res://scripts/enemies/chefe_corpo.gd"
## O Curupira, guardiao da Grota (docs/11, docs/16): pes virados para tras. So o corpo e as poses; quem conduz
## a luta e scripts/objects/curupira_luta.gd. Nao morre: ele se engana sobre a Lume.
## Poses: parado 2, aviso 2, corre 8, bate, tonto 2, assobia, calmo.

const ALTO := 320.0                  # pedido do Jean, 20/12: era pequeno demais
const TAM := Vector2(150, 290)       # onde a bicada pega
const FERE := Vector2(110, 170)      # onde a corrida fere

func _init() -> void:
	nome = "curupira"
	tam = TAM
	altura_arte = ALTO
	cor = Color(0.35, 0.45, 0.3)
	ritmo = {"parado": 1.6, "aviso": 5.0, "corre": 14.0, "tonto": 2.4}

func _ready() -> void:
	super()
	medir(FERE)
