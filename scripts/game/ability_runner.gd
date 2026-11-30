class_name AbilityRunner
extends RefCounted
## La habilidad de un jugador: cooldown, activarla (LB / E) y cuánto le queda.
## Las reglas están en AbilityLogic; los números, en data/abilities/.

var player: Player
var data: AbilityData
var cooldown_left: float = 0.0
var active_left: float = 0.0


func _init(p: Player, ability: AbilityData) -> void:
	player = p
	data = ability


func is_active() -> bool:
	return active_left > 0.0


func is_fury() -> bool:
	return data is FuryAbility and is_active()


## 0 = recién usada, 1 = lista (para el HUD).
func ready_ratio() -> float:
	return AbilityLogic.ready_ratio(cooldown_left, data.cooldown) if data != null else 0.0


func update(delta: float) -> void:
	if data == null:
		return
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if active_left > 0.0:
		active_left -= delta
		if active_left <= 0.0:
			Events.ability_ended.emit(player, data.id)


## Corta lo que esté activo (en el saque del medio). El cooldown sigue.
func stop() -> void:
	if active_left > 0.0:
		active_left = 0.0
		Events.ability_ended.emit(player, data.id)


## La usa si puede. Devuelve true si salió.
func try_activate() -> bool:
	if data == null:
		return false
	if not AbilityLogic.can_activate(cooldown_left, is_active(), data.needs_ball, player.can_ability_kick()):
		return false
	var used: bool = true
	if data is FuryAbility:
		active_left = data.duration
	elif data is MercenaryShotAbility:
		used = player.mercenary_kick(data as MercenaryShotAbility)
	elif data is ShadowStepAbility:
		var sh := data as ShadowStepAbility
		player.shadow_step(sh)
	elif data is WallPassAbility:
		used = player.field_play != null and player.field_play.spawn_helper(player, data as WallPassAbility)
	if not used:
		return false
	cooldown_left = data.cooldown
	Events.ability_used.emit(player, data.id)
	return true
