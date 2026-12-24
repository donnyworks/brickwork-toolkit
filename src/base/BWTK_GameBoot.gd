extends Node

func _ready() -> void:
	pass # Rest in peace, Gameboot. You brought the world into this game back when there was a world to bring. Now there's a main menu to do your job...
	if not BWTK_Coordinator.is_running:
		print("hello, ",OS.get_cmdline_args())
		if "-server" in OS.get_cmdline_args():
			FPSC_LevelManager.ChangeLevel("res://maps/holyshit.tscn" if FPSC_LevelManager.SpecialLaunchMap == "" else FPSC_LevelManager.SpecialLaunchMap)
		else:
			if not "-ip" in OS.get_cmdline_args():
				BWTK_Coordinator.start_client("127.0.0.1:22013")
			else:
				BWTK_Coordinator.start_client(OS.get_cmdline_args()[OS.get_cmdline_args().find("-ip") + 1])
	else:
		print("gameboot called when already running")
