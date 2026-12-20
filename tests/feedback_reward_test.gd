extends Node
## Test Feedback-Belohnungen gegen eine lokale Homepage: KF_API=http://127.0.0.1:8099/api.php
## Args: --login=NAME --pw=PASS. Holt alle offenen Belohnungen ab und prüft, dass sie ankommen
## und kein zweites Mal abholbar sind.

func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	Account.logout()
	await Account.login(str(a.get("login", "")), str(a.get("pw", "")))
	print("FB login=", Account.logged_in())
	if a.has("nur_anmelden"):
		get_tree().quit()
		return
	var fb: Dictionary = await Account.feedback_list()
	print("FB offen=", Account.fb_rewards)
	var cr := Game.credits
	var bx := Game.loot_boxes
	for it in fb.get("items", []):
		if not bool(it.get("claimable", false)):
			continue
		var r: Dictionary = await Account.feedback_claim(int(it["id"]))
		print("FB abgeholt #", it["id"], " ", it["reward"], " -> ", r.get("got", r.get("error")))
		var again: Dictionary = await Account.feedback_claim(int(it["id"]))
		print("FB nochmal #", it["id"], " -> ", again.get("error", "FEHLER: doppelt abgeholt"))
	print("FB credits +", Game.credits - cr, " boxen +", Game.loot_boxes - bx, " offen=", Account.fb_rewards)
	print("FB banner bn_lava=", Game.banners_owned.has("bn_lava"), " titel komet=", Game.titles_unlocked.has("komet"),
		" skin karo alle=", Game.inventory.has("*/lack_karo"), " skin camo pfeil=", Game.owns_skin("lack_camo", 2))
	get_tree().quit()
