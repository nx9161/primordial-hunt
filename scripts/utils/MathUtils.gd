extends RefCounted

class_name MathUtils

static func lerp_angle(from: float, to: float, weight: float) -> float:
	var diff = wrap_angle(to - from)
	return wrap_angle(from + diff * weight)

static func wrap_angle(angle: float) -> float:
	return fposmod(angle + PI, TAU) - PI

static func angle_to_direction(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle)).normalized()

static func direction_to_angle(direction: Vector3) -> float:
	return atan2(direction.x, direction.z)

static func smooth_damp(current: float, target: float, velocity: float, smooth_time: float, max_speed: float = INF, delta: float = 1.0/60.0) -> Array:
	smooth_time = max(0.0001, smooth_time)
	var omega = 2.0 / smooth_time
	var x = omega * delta
	var exp = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change = current - target
	var original_to = target
	var max_change = max_speed * smooth_time
	change = clamp(change, -max_change, max_change)
	target = current - change
	var temp = (velocity + omega * change) * delta
	var new_velocity = (velocity - omega * temp) * exp
	var output = target + (change + temp) * exp
	if (original_to - current > 0.0) == (output > original_to):
		output = original_to
		new_velocity = (output - original_to) / delta
	return [output, new_velocity]

static func smooth_damp_vec(current: Vector3, target: Vector3, velocity: Vector3, smooth_time: float, max_speed: float = INF, delta: float = 1.0/60.0) -> Array:
	var result_x = smooth_damp(current.x, target.x, velocity.x, smooth_time, max_speed, delta)
	var result_y = smooth_damp(current.y, target.y, velocity.y, smooth_time, max_speed, delta)
	var result_z = smooth_damp(current.z, target.z, velocity.z, smooth_time, max_speed, delta)
	return [Vector3(result_x[0], result_y[0], result_z[0]), Vector3(result_x[1], result_y[1], result_z[1])]

static func remap(value: float, in_min: float, in_max: float, out_min: float, out_max: float) -> float:
	return out_min + (value - in_min) * (out_max - out_min) / (in_max - in_min)

static func clamp01(value: float) -> float:
	return clamp(value, 0.0, 1.0)

static func approach(current: float, target: float, amount: float) -> float:
	if current < target:
		return min(current + amount, target)
	else:
		return max(current - amount, target)

static func approach_vec(current: Vector3, target: Vector3, amount: float) -> Vector3:
	var dir = (target - current).normalized()
	var dist = current.distance_to(target)
	if dist <= amount:
		return target
	return current + dir * amount

static func random_in_range(min: float, max: float) -> float:
	return randf_range(min, max)

static func random_in_range_vec(min: Vector3, max: Vector3) -> Vector3:
	return Vector3(
		randf_range(min.x, max.x),
		randf_range(min.y, max.y),
		randf_range(min.z, max.z)
	)

static func random_on_circle(radius: float) -> Vector2:
	var angle = randf_range(0.0, TAU)
	return Vector2(cos(angle), sin(angle)) * radius

static func random_on_sphere(radius: float) -> Vector3:
	var u = randf_range(0.0, 1.0)
	var v = randf_range(0.0, 1.0)
	var theta = 2.0 * PI * u
	var phi = acos(2.0 * v - 1.0)
	var x = sin(phi) * cos(theta)
	var y = sin(phi) * sin(theta)
	var z = cos(phi)
	return Vector3(x, y, z) * radius