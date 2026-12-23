extends Control
## A canvas node whose drawing is supplied by the screen that owns it.

var job: Callable

func _init(value := Callable()) -> void:
	job = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if job.is_valid():
		job.call(self)
