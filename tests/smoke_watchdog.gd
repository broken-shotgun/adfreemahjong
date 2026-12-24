extends Node

## Safety net so a parse error or stalled await in the UI smoke suite
## cannot leave headless runs hanging forever.

const LIMIT_SEC := 180.0
var _elapsed := 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIMIT_SEC:
		printerr("FAIL: UI smoke watchdog timed out after %d s" % int(LIMIT_SEC))
		get_tree().quit(2)
