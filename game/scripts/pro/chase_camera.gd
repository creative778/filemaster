extends Camera3D

@export var follow_distance := 9.5
@export var follow_height := 4.6
@export var smoothing := 5.5
var target: Node3D

func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var desired := target.global_position + target.global_transform.basis.z * follow_distance + Vector3.UP * follow_height
	global_position = global_position.lerp(desired, clampf(delta * smoothing, 0.0, 1.0))
	look_at(target.global_position + Vector3.UP * 1.0, Vector3.UP)
