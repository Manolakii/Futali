extends Node
## Carga los datos de balance (Resources .tres de data/).
## Siempre se lee Balance.algo en el momento, así el panel de debug cambia todo en vivo.

const BALL_PATH := "res://data/ball.tres"
const FIELD_PATH := "res://data/field.tres"
const PLAYER_BASE_PATH := "res://data/player_base.tres"
const FEEL_PATH := "res://data/feel.tres"
const MATCH_PATH := "res://data/match.tres"
## Un arquero por equipo: 0 = Champaka (arco izquierdo), 1 = Pipo (arco derecho).
const GOALKEEPER_PATHS: Array[String] = [
	"res://data/goalkeepers/champaka.tres",
	"res://data/goalkeepers/pipo.tres",
]
const GOALKEEPER_COMMON_PATH := "res://data/goalkeeper_common.tres"
const AI_PATH := "res://data/ai.tres"
const ITEMS_PATH := "res://data/items.tres"
const COMMENTARY_PATH := "res://data/commentary.tres"
## Orden de los personajes en el lobby.
const CHARACTER_PATHS: Array[String] = [
	"res://data/characters/tali.tres",
	"res://data/characters/croco.tres",
	"res://data/characters/agucci.tres",
	"res://data/characters/uwey.tres",
]

var ball: BallSettings
var field: FieldSettings
var player_base: PlayerBaseStats
var feel: FeelSettings
var match_settings: MatchSettings
## [Champaka, Pipo], por equipo.
var goalkeepers: Array[GoalkeeperStats] = []
var goalkeeper_common: GoalkeeperCommon
var characters: Array[CharacterStats] = []
var ai: AiSettings
var items: ItemSettings
var commentary: CommentarySettings


func _init() -> void:
	reload_all()


## Vuelve a leer los archivos de data/, descartando los cambios sin guardar.
func reload_all() -> void:
	ball = _load(BALL_PATH) as BallSettings
	field = _load(FIELD_PATH) as FieldSettings
	player_base = _load(PLAYER_BASE_PATH) as PlayerBaseStats
	feel = _load(FEEL_PATH) as FeelSettings
	match_settings = _load(MATCH_PATH) as MatchSettings
	goalkeepers.clear()
	for path: String in GOALKEEPER_PATHS:
		goalkeepers.append(_load(path) as GoalkeeperStats)
	goalkeeper_common = _load(GOALKEEPER_COMMON_PATH) as GoalkeeperCommon
	ai = _load(AI_PATH) as AiSettings
	items = _load(ITEMS_PATH) as ItemSettings
	commentary = _load(COMMENTARY_PATH) as CommentarySettings
	characters.clear()
	for path: String in CHARACTER_PATHS:
		characters.append(_load(path) as CharacterStats)


## Guarda los números actuales en data/. Solo anda corriendo desde el editor.
func save_all() -> Error:
	var pairs: Array = [
		[ball, BALL_PATH], [field, FIELD_PATH], [player_base, PLAYER_BASE_PATH], [feel, FEEL_PATH],
		[match_settings, MATCH_PATH], [goalkeepers[0], GOALKEEPER_PATHS[0]], [goalkeepers[1], GOALKEEPER_PATHS[1]], [goalkeeper_common, GOALKEEPER_COMMON_PATH],
		[ai, AI_PATH], [items, ITEMS_PATH], [commentary, COMMENTARY_PATH],
	]
	# Los personajes y sus habilidades (cada habilidad en su archivo de data/abilities/).
	for i in characters.size():
		pairs.append([characters[i], CHARACTER_PATHS[i]])
		var ab: AbilityData = characters[i].ability
		if ab != null:
			pairs.append([ab, "res://data/abilities/%s.tres" % ab.id])
	for pair: Array in pairs:
		var err: Error = ResourceSaver.save(pair[0] as Resource, pair[1] as String)
		if err != OK:
			push_error("No se pudo guardar %s (error %d)" % [pair[1], err])
			return err
	return OK


func _load(path: String) -> Resource:
	var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if res == null:
		push_error("Falta el archivo de datos %s" % path)
	return res
