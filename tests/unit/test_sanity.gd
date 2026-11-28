extends GutTest
## Test de prueba: confirma que GUT anda y que los autoloads están cargados.


func test_gut_runs() -> void:
	assert_true(true, "GUT está andando")


func test_autoloads_exist() -> void:
	for autoload_name: String in ["Events", "MatchState", "PlayerManager", "Balance", "GameSettings"]:
		assert_true(
			get_tree().root.has_node(autoload_name),
			"Falta el autoload %s" % autoload_name
		)
