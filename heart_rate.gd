extends Label

func _process(_delta: float) -> void:
	text = "♥ %d BPM" % int(GameState.heart_rate)
