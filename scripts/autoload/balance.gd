extends Node
## Carga los datos de balance (Resources .tres de data/).
## Siempre se lee Balance.algo en el momento, así el panel de debug cambia todo en vivo.

const BALL_PATH := "res://data/ball.tres"
const FIELD_PATH := "res://data/field.tres"
const PLAYER_BASE_PATH := "res://data/player_base.tres"
const FEEL_PATH := "res://data/feel.tres"

var ball: BallSettings
var field: FieldSettings
var player_base: PlayerBaseStats
var feel: FeelSettings


func _init() -> void:
	reload_all()


## Vuelve a leer los archivos de data/, descartando los cambios sin guardar.
func reload_all() -> void:
	ball = _load(BALL_PATH) as BallSettings
	field = _load(FIELD_PATH) as FieldSettings
	player_base = _load(PLAYER_BASE_PATH) as PlayerBaseStats
	feel = _load(FEEL_PATH) as FeelSettings


## Guarda los números actuales en data/. Solo anda corriendo desde el editor.
func save_all() -> Error:
	var pairs: Array = [[ball, BALL_PATH], [field, FIELD_PATH], [player_base, PLAYER_BASE_PATH], [feel, FEEL_PATH]]
	for pair: Array in pairs:
		var err: Error = ResourceSaver.save(pair[0] as Resource, pair[1] as String)
		if err != OK:
			push_error("No se pudo guardar %s (error %d)" % [pair[1], err])
			return err
	return OK


func _load(path: String) -> Resource:
	var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res == null:
		push_error("Falta el archivo de datos %s" % path)
	return res
