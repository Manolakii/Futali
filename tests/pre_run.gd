extends GutHookScript
## Antes de correr los tests: sin errores cómicos de los arqueros (son al azar).


func run() -> void:
	Engine.get_main_loop().root.get_node("GameSettings").set("keeper_blunders", false)
