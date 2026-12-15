extends RefCounted

class_name TweenUtils

## Common tween presets
static func create_punch_tween(target: Object, property: NodePath, amount: float, duration: float = 0.15) -> Tween:
	var tween = target.create_tween()
	tween.set_parallel(true)
	tween.tween_property(target, property, amount, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, property, 0.0, duration * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return tween

static func create_shake_tween(target: Object, property: NodePath, intensity: float, duration: float = 0.3, frequency: float = 20.0) -> Tween:
	var tween = target.create_tween()
	var time = 0.0
	var step = 1.0 / frequency
	while time < duration:
		var offset = randf_range(-intensity, intensity)
		var t = time / duration
		var damped = intensity * (1.0 - t)
		tween.tween_property(target, property, offset, step).set_trans(Tween.TRANS_SINE)
		time += step
	tween.tween_property(target, property, 0.0, 0.1).set_trans(Tween.TRANS_QUAD)
	return tween

static func create_fade_tween(target: CanvasItem, target_alpha: float, duration: float = 0.3) -> Tween:
	var tween = target.create_tween()
	tween.tween_property(target, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween

static func create_scale_pop_tween(target: Node3D, target_scale: Vector3 = Vector3.ONE, pop_scale: float = 1.2, duration: float = 0.2) -> Tween:
	var tween = target.create_tween()
	tween.set_parallel(true)
	tween.tween_property(target, "scale", target_scale * pop_scale, duration * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", target_scale, duration * 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return tween

static func create_slide_tween(target: Control, target_position: Vector2, duration: float = 0.3) -> Tween:
	var tween = target.create_tween()
	tween.tween_property(target, "position", target_position, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween

static func create_count_up_tween(target: Object, property: NodePath, from: float, to: float, duration: float = 1.0) -> Tween:
	var tween = target.create_tween()
	var obj = {value: from}
	tween.tween_property(obj, "value", to, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(obj, "_update_property", property).set_delay(0.0)
	return tween

static func chain_callbacks(tween: Tween, callbacks: Array[Callable]) -> Tween:
	for callback in callbacks:
		tween.tween_callback(callback)
	return tween

static func wait_for_signal(tween: Tween, source: Object, signal: String) -> Tween:
	tween.tween_callback(Callable(source, "_on_tween_wait").bind(source, signal))
	return tween