class_name Knock
extends Node3D
## Umfahrbares Teil (Laterne, Schild, Leitpfosten): race.gd ruft knock(Richtung) beim Treffer auf,
## das Teil kippt um seinen Fuß in Fahrtrichtung und bleibt liegen. Lichter gehen aus.

var done := false
var fall_angle := 1.45


func knock(dir: Vector3) -> void:
	if done:
		return
	done = true
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() < 1e-4:
		d = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
	d = d.normalized()
	var axis := Vector3.UP.cross(d).normalized()
	var q0 := basis.get_rotation_quaternion()
	var sc := basis.get_scale()
	var q1 := Quaternion(axis, fall_angle) * q0
	for c in find_children("*", "Light3D", true, false):
		(c as Light3D).visible = false
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		basis = Basis(q0.slerp(q1, t)).scaled_local(sc)
		, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# kleiner Nachfederer beim Aufschlag
	tw.tween_method(func(t: float) -> void:
		basis = Basis(q1.slerp(Quaternion(axis, fall_angle - 0.08) * q0, sin(t * PI))).scaled_local(sc)
		, 0.0, 1.0, 0.25)
