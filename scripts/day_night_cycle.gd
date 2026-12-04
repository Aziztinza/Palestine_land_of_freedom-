extends DirectionalLight3D
class_name DayNightCycle

@export_range(60.0, 1800.0, 1.0) var full_day_seconds := 600.0
@export var starting_time := 0.32
var elapsed := 0.0

func _process(delta: float) -> void:
    elapsed = fposmod(elapsed + delta / full_day_seconds, 1.0)
    var phase := fposmod(starting_time + elapsed, 1.0)
    rotation_degrees.x = lerpf(-10.0, 350.0, phase)
    var daylight := clampf(sin(phase * TAU) * 1.25, 0.08, 1.0)
    light_energy = daylight
    var warmth := 1.0 - absf(phase - 0.5) * 1.6
    light_color = Color(1.0, 0.78 + warmth * 0.18, 0.62 + warmth * 0.32)
