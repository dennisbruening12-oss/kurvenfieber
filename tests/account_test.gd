extends Node
## Test Konto-Abgleich gegen eine lokale Homepage: KF_API=http://127.0.0.1:8099/api.php
## Args: --login=NAME --pw=PASS [--pic=pfad.png]

func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	Account.logout()
	await Account.login(str(a.get("login", "")), str(a.get("pw", "")))
	print("ACC login=", Account.logged_in(), " name=", Account.user_name, " status=", Account.alpha_status, " pic=", Game.profile.get("pic"))
	Game.titles_unlocked = ["neuling", "komet"]
	Game.banners_owned = ["bn_lava"]
	Game.profile["title"] = "komet"
	Game.profile["banner_id"] = "bn_lava"
	if a.has("pic"):
		print("ACC setpic=", Game.set_custom_pic(str(a["pic"])))
	await Account.push_profile()
	print("ACC pushed dirty=", Account.dirty, " pic_url=", Account.pic_url)
	Game.profile["title"] = "neuling"
	await Account.sync()
	print("ACC after sync title=", Game.profile["title"], " banner_id=", Game.profile["banner_id"])
	var fb: Dictionary = await Account.feedback_list()
	print("ACC feedback=", fb.get("items", fb).size() if fb.has("items") else fb)
	get_tree().quit()
