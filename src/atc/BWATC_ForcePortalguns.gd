extends IServerHook
class_name BWATC_ForcePortalguns

var CampeignMaps_Portalgun = [ # These are all maps in the Chapter 2 Playtest campeign that give the player the portalgun
	# We need to give the portalgun BACK to the player when they load in because they don't spawn with it.
	#"atc_ch1_intro",
	#"atc_ch1_intro_portalgun",
	"atc_ch1_fling_over_goo",
	"atc_ch1_trust_fling",
	"atc_ch1_trust_fling_b",
	"atc_ch1_gain_flings",
	"atc_ch1_easy_yet_complicated",
	# DEVTEST
	"atc_devtest_beta_trust_fling",
	"atc_devtest_beta_trust_fling_reversed",
	# BONUS
	"atc_ch1_trust_fling_m"
]

var CampeignMaps_MonoFlipDevice = [
	#"atc_ch2_intro",
	#"atc_ch2_object_flip",
	#"atc_ch2_flip_device",
	"atc_ch2_two_buttons_one_flip",
	"atc_ch2_inverted_flings",
	"atc_ch2_dual_flip_device",
	#"atc_ch2_slow_down_speed_racer",
	#"atc_ch2_endchapter",
]

var CampeignMaps_DualFlipDevice = [
	#"atc_ch2_intro",
	#"atc_ch2_object_flip",
	#"atc_ch2_flip_device",
	#"atc_ch2_two_buttons_one_flip",
	#"atc_ch2_inverted_flings",
	#"atc_ch2_dual_flip_device",
	"atc_ch2_slow_down_speed_racer",
	#"atc_ch2_endchapter",
]

const path_portalgun = "res://instances/portal/weapon_portalgun.tscn"
const path_flipdevice = "res://instances/atc_redux/gravity_flip_device.tscn"
var prefab_portalgun = preload(path_portalgun)
var prefab_flipdevice = preload(path_flipdevice)

func GivePlayerWeapons(player:FPSC_Player,map:String): # Server function - equips player with the correct weapon(s)
	map = map.rsplit("/",true,1)[1].split(".tscn")[0] # extract raw map name.
	if player.get_parent().name == "C_Level":
		push_error("[GivePlayerWeapons] cannot continue: invalid scope")
		return
	print("GivePlayerWeapons on map ",map)
	if map in CampeignMaps_Portalgun:
		var pgun : FPSC_WeaponPortalgun = prefab_portalgun.instantiate()
		pgun.position = player.position
		pgun.name = "P_" + player.name + "_WPN_PGUN"
		player.get_parent().add_child(pgun) # args: instance path in game folder, ideal name [OARGS: position]
		BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[path_portalgun,pgun.name,player.position])
	if map in CampeignMaps_MonoFlipDevice:
		var pgun : ATC_WeaponFlipDevice = prefab_flipdevice.instantiate()
		pgun.position = player.position
		pgun.name = "P_" + player.name + "_WPN_GFLIP"
		player.get_parent().add_child(pgun) # args: instance path in game folder, ideal name [OARGS: position]
		BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[path_flipdevice,pgun.name,player.position])
	if map in CampeignMaps_DualFlipDevice:
		var pgun : ATC_WeaponFlipDevice = prefab_flipdevice.instantiate()
		pgun.position = player.position
		pgun.name = "P_" + player.name + "_WPN_GFLIP_DUAL"
		pgun.is_dual_flip_device = true
		player.get_parent().add_child(pgun) # args: instance path in game folder, ideal name [OARGS: position]
		BWTK_Coordinator.BroadcastMessageToClients(BWTK_Coordinator.BMSG_SEND_NODE_REFERENCE,[path_flipdevice,pgun.name,player.position])
