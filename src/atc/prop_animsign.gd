@tool
extends FPSC_Activatable

@export var animsign_number = "00"
@export var animsign_max = "19"
@export var course = "TESTING COURSE B"
@export_multiline var hazard_list = "Your mother (a basketball)
Joe Hawley
Tally Hall
Gameplay elements
Planned obsolescence
Cubes
Buttons
The universe itself"

func _ready():
	$AnimationPlayer.play("RESET")

func runIntroAnim():
	$AnimationPlayer.play("startup")
	if Engine.is_editor_hint():
		await get_tree().create_timer(5).timeout
		$AnimationPlayer.play("RESET")

var intro_anim_ran = false:
	set(v):
		if v != intro_anim_ran:
			if v:
				$AnimationPlayer.play("startup")
		intro_anim_ran = v

func FPSC_GetMPState():
	return [intro_anim_ran]

func FPSC_ApplyMPState(args):
	intro_anim_ran = args[0]
	#$AnimationPlayer.current_animation = args[1]
	#$AnimationPlayer.
	#$AnimationPlayer.current_animation_position = args[0]

@export_tool_button("Run Startup Animation") var ia = runIntroAnim

func on_enter(body) -> void:
	runIntroAnim()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Label3D.text = animsign_number
	$Label3D2.text = course
	if animsign_max.is_valid_int():
		$Label3D3.text = "["
		var min = 0
		if animsign_number.is_valid_int():
			min = int(animsign_number)
		for char in range(min):
			$Label3D3.text += "|"
		for char in range(min,int(animsign_max)):
			$Label3D3.text += "  "
		$Label3D3.text += "]"
	else:
		$Label3D3.text = "donovan please replace me with progress meter"
	$Label3D4.text = animsign_number + "/" + animsign_max
	$Label3D6.text = hazard_list
	pass
