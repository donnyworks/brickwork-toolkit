extends Label
class_name ATC_ModernUIButton

# Called when the node enters the scene tree for the first time.
# chapter button code

var label = self
var button = self

var id = -1

signal callback(id:int)

func _ready():
	connect("pressed",prep_callback)

func prep_callback():
	callback.emit(id)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if remaining_time > 0.0:
		remaining_time -= delta

var tw : Tween = null
var tw2 : Tween = null

var remaining_time = 0.0

var buttontime = 0.25

signal pressed

var isHover = false

func _on_mouse_entered() -> void:
	$AudioStreamPlayer.play()
	isHover = true
	tw = create_tween()
	tw.tween_property($ColorRect2,"size",size,buttontime)
	tw2 = create_tween()
	tw2.tween_property($ColorRect2,"position",Vector2.ZERO,buttontime)
	remaining_time = buttontime
	await get_tree().create_timer(buttontime).timeout
	tw = null
	tw2 = null


func _on_mouse_exited() -> void:
	isHover = false
	if tw != null:
		tw.kill()
		tw2.kill()
	else:
		remaining_time = buttontime
	tw = create_tween()
	tw.tween_property($ColorRect2,"size",Vector2(size.x,10),remaining_time)
	tw2 = create_tween()
	tw2.tween_property($ColorRect2,"position",Vector2(0,size.y - 10),buttontime)
	remaining_time = buttontime
	await get_tree().create_timer(buttontime).timeout
	tw = null
	tw2 = null


func _on_gui_input(event: InputEvent) -> void:
	if isHover and event is InputEventMouseButton:
		if event.is_pressed():
			$AudioStreamPlayer2.play()
			pressed.emit()
