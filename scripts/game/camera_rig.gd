class_name CameraRig
extends Camera3D
## Cámara fija en 3/4, mostrando toda la cancha. Se acomoda sola según el tamaño
## de la cancha y la pantalla. Tiene sacudida ("trauma") para los golpes fuertes.

var _trauma: float = 0.0
var _last_usec: int = 0
## Jugada épica: la cámara se acerca a `focus_point` mientras `focus_active`.
## FeelFx lo actualiza cada cuadro (entre la pelota y adonde va).
var focus_active: bool = false
var focus_point: Vector3 = Vector3.ZERO
## Zoom de este enfoque (si es menor que 0, el de la jugada épica).
var focus_zoom: float = -1.0
var _focus_blend: float = 0.0
## Punto que la cámara sigue de verdad (suavizado, para que no pegue saltos).
var _smoothed_focus: Vector3 = Vector3.ZERO


func _ready() -> void:
	_last_usec = Time.get_ticks_usec()
	_place(Vector3.ZERO)


## Suma sacudida (0 a 1).
func add_shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func _process(_delta: float) -> void:
	# Tiempo real: la sacudida sigue aunque el juego esté en hitstop.
	var now: int = Time.get_ticks_usec()
	var real_dt: float = float(now - _last_usec) / 1_000_000.0
	_last_usec = now

	var feel: FeelSettings = Balance.feel
	# Acercarse o alejarse de la jugada épica (en tiempo real, suave).
	if focus_active:
		if _focus_blend <= 0.0:
			_smoothed_focus = focus_point # Arranca justo ahí, sin barrido.
		else:
			_smoothed_focus = _smoothed_focus.lerp(focus_point, 1.0 - exp(-real_dt * 8.0))
	var goal_blend: float = 1.0 if focus_active else 0.0
	_focus_blend = move_toward(_focus_blend, goal_blend, real_dt * 4.0)
	_trauma = maxf(0.0, _trauma - feel.shake_decay * real_dt)
	var amount: float = _trauma * _trauma * feel.shake_max_offset
	_place(Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * amount)


func _place(shake_offset: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	var f: FieldSettings = Balance.field
	fov = feel.camera_fov
	var pitch: float = deg_to_rad(feel.camera_pitch_deg)
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / maxf(1.0, size.y)
	var tan_v: float = tan(deg_to_rad(fov) * 0.5)
	var tan_h: float = tan_v * aspect
	var half_w: float = f.length * 0.5 + f.goal_depth + feel.camera_margin
	var half_d: float = f.width * 0.5 + feel.camera_margin
	# Distancia para que entre todo, incluido el borde de adelante (el más cercano).
	var dist: float = maxf(half_w / tan_h, sin(pitch) * half_d / tan_v) + cos(pitch) * half_d
	var center := Vector3.ZERO
	if _focus_blend > 0.0:
		var b: Vector3 = _smoothed_focus
		var smooth: float = _focus_blend * _focus_blend * (3.0 - 2.0 * _focus_blend)
		center = Vector3(b.x, 0.0, b.z) * feel.epic_camera_follow * smooth
		var zoom: float = focus_zoom if focus_zoom > 0.0 else feel.epic_camera_zoom
		dist *= lerpf(1.0, zoom, smooth)
	var base := center + Vector3(0.0, sin(pitch) * dist, cos(pitch) * dist)
	look_at_from_position(base, center, Vector3.UP)
	position += global_basis.x * shake_offset.x + global_basis.y * shake_offset.y
