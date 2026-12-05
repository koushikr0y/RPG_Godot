extends SceneTree
## Headless verification suite for Mobile Controls, Platform Detection,
## Responsive Mobile HUD Layout, and Touch Ergonomics.
## Expanded step-by-step across Gates 1-5.
## Run: godot --headless --path . --script res://tests/test_mobile_controls_and_ui.gd

const TEST_CFG_PATH := "user://test_mobile_settings.cfg"

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	await process_frame
	# === GATE 1: PlatformManager Detection, Persistence & Input Bridge ===
	var pm := root.get_node_or_null("PlatformManager")
	var am := root.get_node_or_null("AudioManager")
	_assert(pm != null and am != null, "PlatformManager or AudioManager autoload missing")

	if pm and am:
		# Pure platform evaluation matrix
		_assert(pm.evaluate_platform("auto", true, false, false, false), "Native Android/iOS must activate mobile controls")
		_assert(pm.evaluate_platform("auto", false, true, true, false), "Web Mobile browser must activate mobile controls")
		_assert(not pm.evaluate_platform("auto", false, true, false, false), "Web Desktop browser must stay desktop")
		_assert(pm.evaluate_platform("auto", false, true, false, true), "Web touch event fallback must activate mobile controls")
		_assert(not pm.evaluate_platform("auto", false, false, false, false), "Desktop native must stay desktop")
		_assert(pm.evaluate_platform("on", false, false, false, false), "Manual 'on' override must force mobile")
		_assert(not pm.evaluate_platform("off", true, true, true, true), "Manual 'off' override must force desktop")

		# Settings sharing (AudioManager + PlatformManager never clobber each other in settings.cfg)
		am.set_bgm_volume(55.0, false)
		am.set_sfx_volume(75.0, false)
		am.call("_save_settings", TEST_CFG_PATH)
		pm.set("controls_mode", "on")
		pm.call("_save_settings", TEST_CFG_PATH)
		am.set_bgm_volume(99.0, false)
		pm.set("controls_mode", "off")
		am.call("_load_settings", TEST_CFG_PATH)
		pm.call("_load_settings", TEST_CFG_PATH)
		_assert(is_equal_approx(float(am.get("bgm_volume_pct")), 55.0), "PlatformManager save clobbered AudioManager settings")
		_assert(str(pm.get("controls_mode")) == "on", "PlatformManager controls_mode did not persist")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG_PATH))

		# Reset clean state for live tests
		pm.set_controls_mode("auto", true)

		# TitleScreen Settings ControlsModeBtn cycle
		var ts_scene := load("res://scenes/ui/title_screen.tscn") as PackedScene
		var ts := ts_scene.instantiate() if ts_scene else null
		_assert(ts != null, "title_screen.tscn failed to instantiate")
		if ts:
			root.add_child(ts)
			await process_frame
			await process_frame
			var mode_btn := ts.get_node_or_null("%ControlsModeBtn") as Button
			_assert(mode_btn != null, "ControlsModeBtn missing on TitleScreen")
			if mode_btn:
				mode_btn.pressed.emit()
				await process_frame
				_assert(pm.is_mobile_controls_active(), "Cycling from Auto -> Always On should enable mobile controls (mode=%s)" % str(pm.get("controls_mode")))
				mode_btn.pressed.emit()
				await process_frame
				_assert(not pm.is_mobile_controls_active(), "Cycling -> Off should disable mobile controls (mode=%s)" % str(pm.get("controls_mode")))
				pm.set_controls_mode("auto", true)
			ts.queue_free()
			await process_frame

		# Analog virtual_move_vector drives Player Walk + Dash cleanly
		var town_scene := load("res://scenes/town/town.tscn") as PackedScene
		var town := town_scene.instantiate() if town_scene else null
		_assert(town != null, "town.tscn failed to instantiate")
		if town:
			root.add_child(town)
			await process_frame
			await process_frame
			var player := town.get_node_or_null("WorldYSort/Player") as CharacterBody2D
			var fsm := player.get_node_or_null("FSM") if player else null
			_assert(player != null and fsm != null, "Player or FSM missing")
			if player and fsm:
				var p0 := player.global_position
				pm.set_test_override(1)
				pm.set_virtual_move_vector(Vector2(0.7, 0.7).normalized())
				for _f in 8:
					await physics_frame
					await process_frame
				_assert(fsm.curr_state.name == "Walk", "Virtual joystick should move Player FSM to Walk, got %s" % fsm.curr_state.name)
				_assert(player.global_position.x > p0.x + 0.5 and player.global_position.y > p0.y + 0.5, "Virtual joystick did not move Player diagonally")
				pm.set_virtual_move_vector(Vector2.ZERO)
				for _f in 3:
					await process_frame
				_assert(fsm.curr_state.name == "Idle", "Releasing joystick should return Player to Idle, got %s" % fsm.curr_state.name)
				pm.set_test_override(-1)
			town.queue_free()
			await process_frame

		# === GATE 2: Multi-Touch Joystick + Combat Cluster + Contextual Interact ===
		var qm := root.get_node_or_null("QuestManager")
		if qm:
			qm.reset_campaign()
		var town2 := town_scene.instantiate() if town_scene else null
		_assert(town2 != null, "town2 failed to instantiate for Gate 2")
		if town2:
			root.add_child(town2)
			await process_frame
			await process_frame
			pm.set_test_override(1)
			await process_frame

			var hud := town2.get_node_or_null("HUD") as CanvasLayer
			var p2 := town2.get_node_or_null("WorldYSort/Player") as CharacterBody2D
			var fsm2 := p2.get_node_or_null("FSM") if p2 else null
			var m_root := hud.get_node_or_null("%MobileControlsRoot") as Control if hud else null
			var j_zone := hud.get_node_or_null("%MobileJoystickZone") as Control if hud else null
			var atk_btn := hud.get_node_or_null("%MobileAttackBtn") as Button if hud else null
			var dash_btn := hud.get_node_or_null("%MobileDashBtn") as Button if hud else null
			var int_btn := hud.get_node_or_null("%MobileInteractBtn") as Button if hud else null
			var int_lbl := hud.get_node_or_null("%InteractContextLabel") as Label if hud else null
			_assert(m_root != null and m_root.visible, "MobileControlsRoot must be visible when mobile active")
			_assert(j_zone != null and atk_btn != null and dash_btn != null and int_btn != null and int_lbl != null, "Mobile combat buttons missing")

			if m_root and j_zone and atk_btn and dash_btn and int_btn and p2 and fsm2:
				# Left-only floating joystick test: touching right half must NOT activate joystick
				var right_touch := InputEventScreenTouch.new()
				right_touch.index = 2
				right_touch.pressed = true
				right_touch.position = Vector2(900.0, 420.0)
				m_root._input(right_touch)
				_assert(int(m_root.get("_joy_touch_id")) == -1, "Touching right half must NOT trigger left-side floating joystick")

				# Floating joystick anchors dynamically where left thumb touches inside MobileJoystickZone
				var j_base := hud.get_node_or_null("%JoystickBase") as Control
				var float_origin := j_zone.get_global_rect().get_center()
				var t0 := InputEventScreenTouch.new()
				t0.index = 0
				t0.pressed = true
				t0.position = float_origin
				m_root._input(t0)
				_assert(j_base != null and (j_base.get_global_rect().get_center()).distance_to(float_origin) < 2.0, "Floating joystick base did not center at touch point")

				var d0 := InputEventScreenDrag.new()
				d0.index = 0
				d0.position = float_origin + Vector2(45.0, 0.0)
				m_root._input(d0)
				_assert(pm.virtual_move_vector.x > 0.5, "Multi-touch floating joystick drag did not set virtual_move_vector.x")

				# Finger 1 taps Dash simultaneously while Finger 0 stays on Joystick!
				var dash_pos := dash_btn.get_global_rect().get_center()
				var t1 := InputEventScreenTouch.new()
				t1.index = 1
				t1.pressed = true
				t1.position = dash_pos
				m_root._input(t1)
				await process_frame
				await process_frame
				_assert(fsm2.curr_state.name == "Dash", "Simultaneous multi-touch Dash failed, FSM=%s" % fsm2.curr_state.name)
				var t1_up := InputEventScreenTouch.new()
				t1_up.index = 1
				t1_up.pressed = false
				t1_up.position = dash_pos
				m_root._input(t1_up)

				# Wait cooldown / finish dash, release finger 0
				var t0_up := InputEventScreenTouch.new()
				t0_up.index = 0
				t0_up.pressed = false
				t0_up.position = float_origin
				m_root._input(t0_up)
				_assert(pm.virtual_move_vector == Vector2.ZERO, "Releasing finger 0 must reset virtual_move_vector")
				for _f in 12:
					await process_frame

				# Contextual Interact button enables when near OakvaleOutskirtsChest and opens it!
				_assert(int_btn.disabled, "MobileInteractBtn must start disabled when no interactable is in range")
				var chest := town2.get_node_or_null("WorldYSort/OakvaleOutskirtsChest") as Area2D
				_assert(chest != null, "OakvaleOutskirtsChest missing for Gate 2 interact test")
				if chest:
					var g_pre := int(p2.inventory_component.gold)
					chest._on_body_entered(p2)
					await process_frame
					_assert(not int_btn.disabled and int_lbl.text == "OPEN", "Interact button did not activate as OPEN near chest (disabled=%s lbl=%s)" % [str(int_btn.disabled), int_lbl.text])
					int_btn.pressed.emit()
					await process_frame
					await process_frame
					_assert(int(p2.inventory_component.gold) == g_pre + 40, "MobileInteractBtn did not open chest (+40g)")

			pm.set_test_override(-1)
			town2.queue_free()
			await process_frame

		# === GATE 3: Responsive Mobile HUD Layout, Zero Overlap & MobilePauseBtn ===
		var hud_scene := load("res://scenes/ui/hud.tscn") as PackedScene
		for vp_sz: Vector2i in [Vector2i(1280, 720), Vector2i(1560, 720), Vector2i(1707, 720), Vector2i(1280, 2200)]:
			var vp := SubViewport.new()
			vp.size = vp_sz
			root.add_child(vp)
			pm.set_test_override(1)
			var m_hud := hud_scene.instantiate() as CanvasLayer
			vp.add_child(m_hud)
			await process_frame
			await process_frame

			var status_p := m_hud.get_node_or_null("%PlayerStatusPanel") as Control
			var quest_p := m_hud.get_node_or_null("%QuestTrackerPanel") as Control
			var action_p := m_hud.get_node_or_null("RootControl/SafeMargin/ActionPanel") as Control
			var hotbar_p := m_hud.get_node_or_null("%SkillHotbarPanel") as Control
			var joy_z := m_hud.get_node_or_null("%MobileJoystickZone") as Control
			var cmb_z := m_hud.get_node_or_null("%MobileCombatCluster") as Control
			var pause_b := m_hud.get_node_or_null("%MobilePauseBtn") as Button
			var camp_ov := m_hud.get_node_or_null("%CampaignOverlay") as Control
			var m_root_v := m_hud.get_node_or_null("%MobileControlsRoot") as Control

			_assert(status_p != null and quest_p != null and action_p != null and hotbar_p != null and joy_z != null and cmb_z != null and pause_b != null and pause_b.is_visible_in_tree(), "Mobile HUD elements missing/hidden at %s" % vp_sz)
			if status_p and quest_p and action_p and hotbar_p and joy_z and cmb_z and pause_b:
				var rects := [
					["PlayerStatus", status_p.get_global_rect()],
					["QuestTracker", quest_p.get_global_rect()],
					["ActionPanel", action_p.get_global_rect()],
					["SkillHotbar", hotbar_p.get_global_rect()],
					["Joystick", joy_z.get_global_rect()],
					["CombatCluster", cmb_z.get_global_rect()],
					["MobilePause", pause_b.get_global_rect()],
				]
				var vp_rect := Rect2(Vector2.ZERO, Vector2(vp_sz))
				for pair in rects:
					_assert(vp_rect.encloses(pair[1]), "%s overflows viewport at %s: %s" % [pair[0], vp_sz, pair[1]])
				for a in rects.size():
					for b in range(a + 1, rects.size()):
						_assert(not (rects[a][1] as Rect2).intersects(rects[b][1] as Rect2), "%s overlaps %s at %s" % [rects[a][0], rects[b][0], vp_sz])
				_assert(pause_b.get_global_rect().position.x > quest_p.get_global_rect().end.x and pause_b.get_global_rect().position.y <= 32.0, "MobilePauseBtn must sit in the top-right corner at %s" % vp_sz)

				# Verify tapping MobilePauseBtn opens Pause overlay and hides MobileControlsRoot
				pause_b.pressed.emit()
				await process_frame
				_assert(camp_ov.visible and not m_root_v.visible, "MobilePauseBtn must open CampaignOverlay and auto-hide MobileControlsRoot")

			pm.set_test_override(-1)
			vp.queue_free()
			await process_frame

		# === GATE 4: Touch Ergonomics (Inventory/Equip Tap Action, Dialogue, Map, Intro) ===
		var town4 := town_scene.instantiate() if town_scene else null
		_assert(town4 != null, "town4 failed to instantiate for Gate 4")
		if town4:
			root.add_child(town4)
			await process_frame
			await process_frame
			pm.set_test_override(1)
			await process_frame

			var p4 := town4.get_node_or_null("WorldYSort/Player") as CharacterBody2D
			var inv4 := p4.get("inventory_component") as InventoryComponent if p4 else null
			var hud4 := town4.get_node_or_null("HUD") as CanvasLayer
			var inv_p4 := hud4.get_node_or_null("%InventoryPanel") as PanelContainer if hud4 else null
			var eq_p4 := hud4.get_node_or_null("%EquipmentPanel") as PanelContainer if hud4 else null
			var ttip4 := hud4.get_node_or_null("%ItemTooltip") as PanelContainer if hud4 else null
			var t_act4 := hud4.get_node_or_null("%TooltipActionBtn") as Button if hud4 else null
			var dlg4 := hud4.get_node_or_null("%DialogueBox") as PanelContainer if hud4 else null
			var dlg_hint4 := hud4.get_node_or_null("%DialogueHint") as Label if hud4 else null
			var wmap4 := hud4.get_node_or_null("%WorldMapOverlay") as PanelContainer if hud4 else null
			var m_canvas4 := hud4.get_node_or_null("%WorldMapCanvas") as Control if hud4 else null
			var m_stat4 := hud4.get_node_or_null("%MapStatusLabel") as Label if hud4 else null
			_assert(p4 != null and inv4 != null and hud4 != null and ttip4 != null and t_act4 != null and dlg4 != null and wmap4 != null, "Gate 4 nodes missing")

			if p4 and inv4 and inv_p4 and eq_p4 and ttip4 and t_act4 and dlg4 and wmap4 and m_canvas4:
				# Single-tap Inventory slot 0 (Crimson Life Potion) -> opens ItemTooltip with "Use" button
				inv_p4.visible = true
				await process_frame
				p4.health_component.take_damage(5.0)
				var slot_grid := inv_p4.find_child("SlotGrid", true, false) as GridContainer
				var slot0 := slot_grid.get_child(0) as Control
				var tap0 := InputEventScreenTouch.new()
				tap0.pressed = true
				slot0._gui_input(tap0)
				await process_frame
				_assert(ttip4.visible and t_act4.visible and t_act4.text == "Use", "Mobile tap on potion slot should show Tooltip + Use button")
				var hp_before_use := float(p4.health_component.curr_health)
				t_act4.pressed.emit()
				await process_frame
				_assert(float(p4.health_component.curr_health) > hp_before_use, "Tapping TooltipActionBtn 'Use' did not heal player")
				inv_p4.visible = false

				# Single-tap SwordSlot on Equipment -> opens ItemTooltip with "Unequip" button
				eq_p4.visible = true
				await process_frame
				var sw_slot := eq_p4.find_child("SwordSlot", true, false) as Control
				sw_slot._gui_input(tap0)
				await process_frame
				_assert(ttip4.visible and t_act4.visible and t_act4.text == "Unequip", "Mobile tap on SwordSlot should show Tooltip + Unequip button")
				t_act4.pressed.emit()
				await process_frame
				_assert(inv4.equipped.get(ItemData.EquipSlot.SWORD, null) == null, "Tapping TooltipActionBtn 'Unequip' did not unequip sword")
				eq_p4.visible = false

				# DialogueBox mobile hint & tap advance
				dlg4.call("open_dialogue", "Elder Rowan", null, ["Line one.", "Line two."], [])
				await process_frame
				_assert("Tap" in dlg_hint4.text, "DialogueHint should show Tap prompt on mobile, got: %s" % dlg_hint4.text)
				dlg4._gui_input(tap0)
				await process_frame
				dlg4._gui_input(tap0)
				await process_frame
				dlg4._gui_input(tap0)
				dlg4._gui_input(tap0)
				await process_frame
				_assert(not dlg4.visible, "DialogueBox did not close after tapping through lines")

				# Outside click / tap auto-closes open Inventory/Skills drawer panels
				var sk_p4 := hud4.get_node_or_null("%SkillsPanel") as PanelContainer
				sk_p4.visible = true
				await process_frame
				var inside_ev := InputEventMouseButton.new()
				inside_ev.button_index = MOUSE_BUTTON_LEFT
				inside_ev.pressed = true
				inside_ev.position = sk_p4.get_global_rect().get_center()
				hud4._input(inside_ev)
				await process_frame
				_assert(sk_p4.visible, "Clicking inside SkillsPanel must keep it open")

				var outside_ev := InputEventMouseButton.new()
				outside_ev.button_index = MOUSE_BUTTON_LEFT
				outside_ev.pressed = true
				outside_ev.position = Vector2(1200.0, 600.0)
				hud4._input(outside_ev)
				await process_frame
				_assert(not sk_p4.visible, "Clicking outside SkillsPanel must auto-close it")

				# WorldMap tap hint
				wmap4.call("open_map")
				await process_frame
				_assert("Tap any marker" in m_stat4.text, "MapStatusLabel should prompt Tap on mobile, got: %s" % m_stat4.text)
				var touch_map := InputEventScreenTouch.new()
				touch_map.pressed = true
				touch_map.position = Vector2(36.5 * 4.0, 17.5 * 4.0)
				m_canvas4._gui_input(touch_map)
				await process_frame
				_assert("Elder Rowan" in m_stat4.text, "WorldMapCanvas touch tap did not inspect Elder Rowan: %s" % m_stat4.text)
				wmap4.call("close_map")

			pm.set_test_override(-1)
			town4.queue_free()
			await process_frame

		# IntroCinematic touch tap advance
		var intro_sc := load("res://scenes/ui/intro_cinematic.tscn") as PackedScene
		var intro4 := intro_sc.instantiate() if intro_sc else null
		if intro4:
			root.add_child(intro4)
			await process_frame
			var stg := intro4.get_node_or_null("%ComicStageHolder") as Control
			var tap_st := InputEventScreenTouch.new()
			tap_st.pressed = true
			if stg:
				intro4.call("_on_stage_gui_input", tap_st)
				await process_frame
				intro4.call("_on_stage_gui_input", tap_st)
				await process_frame
			_assert(int(intro4.get("current_panel")) == 1, "IntroCinematic stage tap should advance to panel 1, got %d" % int(intro4.get("current_panel")))
			intro4.queue_free()
			await process_frame

		# Shortcut toggle_touch_controls flips between PC and Mobile controls cleanly
		_assert(InputMap.has_action(&"toggle_touch_controls"), "toggle_touch_controls action missing from InputMap")
		pm.set_controls_mode("auto", false)
		var was_mobile := bool(pm.is_mobile_controls_active())
		var toggle_ev := InputEventAction.new()
		toggle_ev.action = &"toggle_touch_controls"
		toggle_ev.pressed = true
		pm._input(toggle_ev)
		_assert(pm.is_mobile_controls_active() != was_mobile, "toggle_touch_controls shortcut must flip control mode")
		pm._input(toggle_ev)
		_assert(pm.is_mobile_controls_active() == was_mobile, "Second toggle_touch_controls shortcut must flip back")
		pm.set_controls_mode("auto", true)

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
