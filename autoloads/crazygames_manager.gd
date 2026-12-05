extends Node
## High-level CrazyGames SDK wrapper handling Web-only initialization checks,
## gameplayStart/Stop deduplication, happytime milestones, ad pause/mute compliance,
## cloud DataModule save mirroring, and deterministic test overrides.

signal ad_completed(ad_type: String, rewarded: bool)
signal sdk_ready

const CLOUD_SAVE_KEY := "oakvale_save_v1"

var gameplay_active: bool = false
var ad_in_progress: bool = false
var happy_time_count: int = 0

var _settings_synced: bool = false
var _celebrated_quests: Dictionary = {}
var _test_web_sdk_override: int = -1
var _test_ad_outcome: String = ""
var _mock_cloud_store: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_updated)
		if bus.has_signal("on_boss_defeated"):
			bus.on_boss_defeated.connect(_on_boss_defeated)
		if bus.has_signal("on_campaign_completed"):
			bus.on_campaign_completed.connect(_on_campaign_completed)

	if OS.has_feature("web"):
		var bridge := get_node_or_null("/root/CrazyGamesBridge")
		if bridge and bridge.get("callbacks") and bridge.callbacks.has_signal("sdk_initialized"):
			if not bridge.callbacks.sdk_initialized.is_connected(_on_cg_sdk_initialized):
				bridge.callbacks.sdk_initialized.connect(_on_cg_sdk_initialized)
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and bool(cg.get("is_initialised")):
			_on_cg_sdk_initialized()


func _on_cg_sdk_initialized() -> void:
	if not _settings_synced:
		_settings_synced = true
		sync_crazygames_audio_settings()
	sdk_ready.emit()


func is_sdk_ready() -> bool:
	if _test_web_sdk_override >= 0:
		return _test_web_sdk_override == 1
	if not OS.has_feature("web"):
		return false
	var cg := get_node_or_null("/root/CrazyGames")
	return cg != null and bool(cg.get("is_initialised"))


func is_ad_available() -> bool:
	if _test_web_sdk_override >= 0:
		return _test_web_sdk_override == 1
	if not is_sdk_ready():
		return false
	var cg := get_node_or_null("/root/CrazyGames")
	return cg != null and not bool(cg.get("has_adblock"))


func sync_crazygames_audio_settings() -> void:
	if not OS.has_feature("web") or not is_sdk_ready():
		return
	var cg := get_node_or_null("/root/CrazyGames")
	if cg and cg.get("Game"):
		var settings: Dictionary = cg.Game.get_game_settings()
		if bool(settings.get("muteAudio", false)):
			AudioServer.set_bus_mute(0, true)


func gameplay_start() -> void:
	if gameplay_active or ad_in_progress:
		return
	gameplay_active = true
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Game"):
			cg.Game.gameplay_start()


func gameplay_stop() -> void:
	if not gameplay_active:
		return
	gameplay_active = false
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Game"):
			cg.Game.gameplay_stop()


func happy_time() -> void:
	happy_time_count += 1
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Game"):
			cg.Game.happy_time()


func request_midgame_ad() -> bool:
	return await request_ad("midgame")


func request_rewarded_ad() -> bool:
	return await request_ad("rewarded")


func request_ad(ad_type: String) -> bool:
	if ad_in_progress or not is_ad_available():
		return false

	ad_in_progress = true
	var was_gameplay := gameplay_active
	var tree := get_tree()
	var prev_paused := tree.paused if tree else false
	var prev_muted := AudioServer.is_bus_mute(0)

	if was_gameplay:
		gameplay_stop()
	AudioServer.set_bus_mute(0, true)
	if tree:
		tree.paused = true

	var success := false
	if not _test_ad_outcome.is_empty():
		if tree:
			await tree.process_frame
		success = (_test_ad_outcome == "finished")
	else:
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Ad"):
			var result: Dictionary = await cg.Ad.request_ad_async(ad_type)
			success = str(result.get("state", "")) == "finished"

	AudioServer.set_bus_mute(0, prev_muted)
	if tree:
		tree.paused = prev_paused
	ad_in_progress = false
	if was_gameplay:
		gameplay_start()
	ad_completed.emit(ad_type, success)
	return success


func save_cloud_json(key: String, json_str: String) -> void:
	if _test_web_sdk_override == 1:
		_mock_cloud_store[key] = json_str
		return
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Data"):
			cg.Data.data_set_item(key, json_str)


func has_cloud_key(key: String) -> bool:
	if _test_web_sdk_override == 1:
		return _mock_cloud_store.has(key)
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Data"):
			return bool(cg.Data.data_has_key(key))
	return false


func load_cloud_json(key: String) -> String:
	if _test_web_sdk_override == 1:
		return str(_mock_cloud_store.get(key, ""))
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Data"):
			return str(cg.Data.data_get_item(key))
	return ""


func remove_cloud_key(key: String) -> void:
	if _test_web_sdk_override == 1:
		_mock_cloud_store.erase(key)
		return
	if OS.has_feature("web") and is_sdk_ready():
		var cg := get_node_or_null("/root/CrazyGames")
		if cg and cg.get("Data"):
			cg.Data.data_remove_item(key)


func set_test_override(sdk_active: int, ad_outcome: String = "") -> void:
	_test_web_sdk_override = sdk_active
	_test_ad_outcome = ad_outcome
	if sdk_active < 0:
		_mock_cloud_store.clear()


func _on_quest_updated(quest_id: StringName) -> void:
	if quest_id in [&"seal_darkwood", &"seal_desert", &"seal_shadowfen", &"boss_citadel"]:
		var qm := get_node_or_null("/root/QuestManager")
		if qm and qm.has_method("is_quest_completed") and bool(qm.is_quest_completed(quest_id)):
			if not _celebrated_quests.has(quest_id):
				_celebrated_quests[quest_id] = true
				happy_time()
		else:
			_celebrated_quests.erase(quest_id)


func _on_boss_defeated(_boss_name: String) -> void:
	happy_time()


func _on_campaign_completed() -> void:
	happy_time()
	gameplay_stop()
