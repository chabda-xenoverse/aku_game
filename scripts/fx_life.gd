class_name FxLife
extends Node3D
## Un effet qui se détruit tout seul à la fin de sa durée. `on_update` reçoit les secondes écoulées
## (pour faire grossir, s'effacer ou s'éteindre ce qui le compose).

var duration := 1.0
var on_update := Callable()
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if on_update.is_valid():
		on_update.call(_t)
	if _t >= duration:
		queue_free()
