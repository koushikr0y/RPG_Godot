extends Node
## Global biome BGM and combat/story SFX manager driven by EventBus signals.

const BGM_TRACKS := {
	&"oakvale": "res://Audio/Musics/4 - Village.ogg",
	&"darkwood": "res://Audio/Musics/37 - Dark Forest.ogg",
	&"desert": "res://Audio/Musics/23 - Road.ogg",
	&"shadowfen": "res://Audio/Musics/21 - Dungeon.ogg",
	&"boss": "res://Audio/Musics/17 - Fight.ogg",
	&"victory": "res://Audio/Musics/19 - Ascension.ogg",
}

const SFX_SLASH := "res://Audio/Sounds/Whoosh & Slash/Slash.wav"
const SFX_MAGIC := "res://Audio/Sounds/Magic & Skill/Magic1.wav"
const SFX_COIN := "res://Audio/Sounds/Bonus/Coin.wav"
const SFX_ACCEPT := "res://Audio/Sounds/Menu/Accept.wav"
const JINGLE_LEVEL_UP := "res://Audio/Jingles/LevelUp1.wav"
const JINGLE_SECRET := "res://Audio/Jingles/Secret1.wav"
const JINGLE_SUCCESS := "res://Audio/Jingles/Success1.wav"
const JINGLE_GAME_OVER := "res://Audio/Jingles/GameOver.wav"

var _bgm_player: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _current_biome: StringName = &"oakvale"
var _current_track_key: StringName = &""
var _in_boss_fight: bool = false
var _last_seals: int = 0
var _last_level: int = 1


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_sfx_pool.append(p)

	var bus := get_node_or_null("/root/EventBus")
	if bus:
		if bus.has_signal("on_biome_changed"):
			bus.on_biome_changed.connect(_on_biome_changed)
		if bus.has_signal("on_boss_encounter_started"):
			bus.on_boss_encounter_started.connect(_on_boss_started)
		if bus.has_signal("on_boss_defeated"):
			bus.on_boss_defeated.connect(_on_boss_defeated)
		if bus.has_signal("on_player_died"):
			bus.on_player_died.connect(_on_player_died)
		if bus.has_signal("on_player_respawned"):
			bus.on_player_respawned.connect(_on_player_respawned)
		if bus.has_signal("on_quest_updated"):
			bus.on_quest_updated.connect(_on_quest_updated)
		if bus.has_signal("on_skill_cooldown_started"):
			bus.on_skill_cooldown_started.connect(_on_skill_cast)
		if bus.has_signal("on_enemy_defeated"):
			bus.on_enemy_defeated.connect(_on_enemy_defeated)
		if bus.has_signal("on_player_stats_updated"):
			bus.on_player_stats_updated.connect(_on_stats_updated)
		if bus.has_signal("on_player_created"):
			bus.on_player_created.connect(_on_player_created)


func play_biome_music(track_key: StringName) -> void:
	if _bgm_player == null or not BGM_TRACKS.has(track_key):
		return
	if _current_track_key == track_key and _bgm_player.playing:
		return
	var stream := load(str(BGM_TRACKS[track_key])) as AudioStream
	if stream == null:
		return
	_current_track_key = track_key
	_bgm_player.stream = stream
	_bgm_player.play()


func play_sfx(path: String) -> void:
	if _sfx_pool.is_empty():
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var p := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	p.stream = stream
	p.play()


func _on_player_created() -> void:
	var p := get_tree().get_first_node_in_group("player") if get_tree() else null
	_last_level = int(p.get("curr_level")) if p else 1
	var qm := get_node_or_null("/root/QuestManager")
	_last_seals = int(qm.get_cleansed_seal_count()) if qm and qm.has_method("get_cleansed_seal_count") else 0
	_in_boss_fight = false
	play_biome_music(_current_biome)


func _on_biome_changed(biome_id: StringName) -> void:
	_current_biome = biome_id
	if not _in_boss_fight:
		play_biome_music(biome_id)


func _on_boss_started(_boss_name: String, _curr: float, _max: float) -> void:
	_in_boss_fight = true
	play_biome_music(&"boss")


func _on_boss_defeated(_boss_name: String) -> void:
	_in_boss_fight = false
	play_sfx(JINGLE_SUCCESS)
	play_biome_music(&"victory")


func _on_player_died() -> void:
	_in_boss_fight = false
	play_sfx(JINGLE_GAME_OVER)


func _on_player_respawned() -> void:
	_in_boss_fight = false
	play_biome_music(_current_biome)


func _on_quest_updated(_qid: StringName) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var seals := int(qm.get_cleansed_seal_count()) if qm and qm.has_method("get_cleansed_seal_count") else 0
	if seals > _last_seals:
		_last_seals = seals
		play_sfx(JINGLE_SECRET)
	else:
		play_sfx(SFX_ACCEPT)


func _on_skill_cast(hotkey: int, _dur: float) -> void:
	play_sfx(SFX_SLASH if hotkey == 1 else SFX_MAGIC)


func _on_enemy_defeated(_eid: StringName, is_boss: bool) -> void:
	if not is_boss:
		play_sfx(SFX_COIN)


func _on_stats_updated() -> void:
	var p := get_tree().get_first_node_in_group("player") if get_tree() else null
	if p == null:
		return
	var lv := int(p.get("curr_level"))
	if lv > _last_level:
		_last_level = lv
		play_sfx(JINGLE_LEVEL_UP)
