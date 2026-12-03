extends Node

signal on_player_created
signal on_player_health_updated(curr: float, max: float)
signal on_player_mana_updated(curr: float, max: float)

signal on_player_new_level(curr: float, new_level: float)
signal on_player_stats_updated
signal on_inventory_updated
signal on_equipment_updated

signal on_player_died
signal on_player_respawned
signal on_skills_updated
signal on_skill_cooldown_started(hotkey: int, duration: float)
signal on_quest_updated(quest_id: StringName)
signal on_dialogue_requested(speaker_name: String, portrait: Texture2D, lines: Array, choices: Array)
signal on_shop_requested(merchant_id: StringName)
signal on_boss_encounter_started(boss_name: String, curr_hp: float, max_hp: float)
signal on_boss_health_updated(curr_hp: float, max_hp: float)
signal on_boss_defeated(boss_name: String)
signal on_biome_changed(biome_id: StringName)
signal on_enemy_defeated(enemy_id: StringName, is_boss: bool)
signal on_kill_streak_changed(streak: int, multiplier: float)
signal on_interactable_changed(in_range: bool, label: String)
signal on_campaign_completed
