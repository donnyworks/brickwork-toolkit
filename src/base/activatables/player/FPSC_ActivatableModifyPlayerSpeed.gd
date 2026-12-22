extends FPSC_Activatable
class_name FPSC_PlayerPropertiesActivatable

@export var IgnoreEntryClass : bool = false

@export_group("Speed Controls")
@export var new_speed : float = 5.0
@export var modify_jump_velocity : bool = false
@export var modify_extraneous_speed : bool = true

@export_group("Fade Controls")
@export var activate_fade : bool = false
@export var fade_type : FPSC_Player.FadeTypes
@export var fade_color : Color
@export var fade_duration : float

@export_group("Chapter Title Controls")
@export var chapter_title : String ## Leave blank for "don't use"
@export var chapter_subtext : String
@export var color_of_title : Color
@export var title_duration : float = 2.0

func on_enter(bplayer:Node3D):
	if bplayer is FPSC_Player:
		var speed_fraction = new_speed/FPSC_Player.base_speed
		if modify_jump_velocity:
			bplayer.JUMP_VELOCITY = speed_fraction*FPSC_Player.base_jv
		if modify_extraneous_speed:
			bplayer.SPEED_CROUCH = FPSC_Player.base_speed_crouch*speed_fraction
			bplayer.SPEED_SPRINT = FPSC_Player.base_speed_sprint*speed_fraction
		bplayer.SPEED = new_speed
		if activate_fade:
			bplayer.FPSC_ExecuteFade(fade_color,fade_type,fade_duration)
		if chapter_title != "":
			bplayer.FPSC_ShowChapterTitle(chapter_title,color_of_title,title_duration,chapter_subtext)

	if IgnoreEntryClass:
		for player in FPSC_Player.sessionPlayers:
			var speed_fraction = new_speed/FPSC_Player.base_speed
			if modify_jump_velocity:
				player.JUMP_VELOCITY = speed_fraction*FPSC_Player.base_jv
			if modify_extraneous_speed:
				player.SPEED_CROUCH = FPSC_Player.base_speed_crouch*speed_fraction
				player.SPEED_SPRINT = FPSC_Player.base_speed_sprint*speed_fraction
			player.SPEED = new_speed
			if activate_fade:
				player.FPSC_ExecuteFade(fade_color,fade_type,fade_duration)
			if chapter_title != "":
				player.FPSC_ShowChapterTitle(chapter_title,color_of_title,title_duration,chapter_subtext)
