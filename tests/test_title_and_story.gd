extends SceneTree
## Headless integration test verifying TitleScreen, Continue/New Journey buttons,
## AudioManager volume settings persistence, SceneTransition autoload, and toggle_map input.
## Run: godot --headless --path . --script res://tests/test_title_and_story.gd

const TEST_CFG_PATH := "user://test_audio_settings.cfg"

var failed := 0


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		push_error("ASSERT FAILED: %s" % msg)


func _initialize() -> void:
	_assert(InputMap.has_action(&"toggle_map"), "toggle_map input action missing")
	var st := root.get_node_or_null("SceneTransition")
	var am := root.get_node_or_null("AudioManager")
	var sm := root.get_node_or_null("SaveManager")
	_assert(st != null and am != null and sm != null, "Missing SceneTransition, AudioManager, or SaveManager")

	if am:
		var tracks: Dictionary = am.get("BGM_TRACKS")
		_assert(tracks.has(&"title") and ResourceLoader.exists(str(tracks[&"title"])), "Title BGM track missing")
		_assert(tracks.has(&"story") and ResourceLoader.exists(str(tracks[&"story"])), "Story BGM track missing")
		am.set_bgm_volume(45.0, false)
		am.set_sfx_volume(65.0, false)
		am.call("_save_settings", TEST_CFG_PATH)
		am.set_bgm_volume(100.0, false)
		am.call("_load_settings", TEST_CFG_PATH)
		_assert(is_equal_approx(float(am.get("bgm_volume_pct")), 45.0), "BGM volume did not persist")
		_assert(is_equal_approx(float(am.get("sfx_volume_pct")), 65.0), "SFX volume did not persist")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_CFG_PATH))

	var ts_scene := load("res://scenes/ui/title_screen.tscn") as PackedScene
	_assert(ts_scene != null, "title_screen.tscn failed to load")
	if ts_scene:
		var had_real_save: bool = sm != null and sm.has_save()
		if not had_real_save and sm:
			sm.clear_save()
		var ts := ts_scene.instantiate()
		root.add_child(ts)
		await process_frame
		await process_frame

		var cont_btn := ts.get_node_or_null("%ContinueBtn") as Button
		var new_btn := ts.get_node_or_null("%NewJourneyBtn") as Button
		var rep_btn := ts.get_node_or_null("%ReplayStoryBtn") as Button
		var set_btn := ts.get_node_or_null("%SettingsBtn") as Button
		var set_panel := ts.get_node_or_null("%SettingsPanel") as PanelContainer
		var close_set := ts.get_node_or_null("%CloseSettingsBtn") as Button
		_assert(cont_btn != null and new_btn != null and rep_btn != null and set_btn != null and set_panel != null, "TitleScreen buttons/panel missing")
		if cont_btn and set_btn and set_panel and close_set:
			if not had_real_save:
				_assert(cont_btn.disabled, "ContinueBtn must be disabled when no save exists")
			_assert(not set_panel.visible, "SettingsPanel must start hidden")
			set_btn.pressed.emit()
			await process_frame
			_assert(set_panel.visible, "SettingsBtn did not open SettingsPanel")
			close_set.pressed.emit()
			await process_frame
			_assert(not set_panel.visible, "CloseSettingsBtn did not hide SettingsPanel")
		ts.queue_free()

	# Verify 4-panel pixel-art Comic Intro Cinematic scene
	var intro_scene := load("res://scenes/ui/intro_cinematic.tscn") as PackedScene
	_assert(intro_scene != null, "intro_cinematic.tscn failed to load")
	if intro_scene and st:
		st.set("story_replay_only", false)
		var intro := intro_scene.instantiate()
		root.add_child(intro)
		await process_frame
		await process_frame

		var badge := intro.get_node_or_null("%PanelBadge") as Label
		var chapter := intro.get_node_or_null("%ChapterTitleLabel") as Label
		var dots := intro.get_node_or_null("%PanelDotsRow") as HBoxContainer
		var auto_btn := intro.get_node_or_null("%AutoPlayBtn") as Button
		var skip_btn := intro.get_node_or_null("%SkipIntroBtn") as Button
		var holder := intro.get_node_or_null("%ComicStageHolder") as Control
		var back_btn := intro.get_node_or_null("%StoryBackBtn") as Button
		var next_btn := intro.get_node_or_null("%StoryNextBtn") as Button
		var caption := intro.get_node_or_null("%StoryCaptionLabel") as Label
		_assert(badge != null and chapter != null and dots != null and auto_btn != null and skip_btn != null, "Intro header controls missing")
		_assert(holder != null and back_btn != null and next_btn != null and caption != null, "Intro stage/navigation controls missing")

		if holder and chapter and dots and back_btn and next_btn and auto_btn and skip_btn:
			_assert(holder.get_child_count() == 4, "ComicStageHolder must contain 4 panels")
			_assert(dots.get_child_count() == 4, "PanelDotsRow must contain 4 dots")
			_assert(chapter.text == "I. The Quiet Valley", "Initial chapter mismatch: %s" % chapter.text)
			_assert(back_btn.disabled, "StoryBackBtn must be disabled on Panel 1")
			_assert(next_btn.text == "Continue →", "StoryNextBtn text mismatch on Panel 1: %s" % next_btn.text)
			_assert(skip_btn.text == "Skip Intro >>", "SkipIntroBtn text mismatch")
			for i in range(holder.get_child_count()):
				var ch := holder.get_child(i) as Control
				_assert(ch != null and ch.visible == (i == 0), "Only Panel 1 should be visible initially")

			# First advance completes typewriter, second advances to Panel 2
			intro.call("advance_story")
			intro.call("advance_story")
			await process_frame
			_assert(chapter.text == "II. The Shattering", "Did not advance to Panel 2: %s" % chapter.text)
			_assert(not back_btn.disabled, "StoryBackBtn must enable on Panel 2")

			# Back button returns to Panel 1
			intro.call("_on_back_pressed")
			await process_frame
			_assert(chapter.text == "I. The Quiet Valley", "Back button did not return to Panel 1")

			# Auto-play toggle updates button label
			_assert(auto_btn.text == "Auto: Off", "Auto button should default to Off")
			intro.call("_on_auto_pressed")
			_assert(auto_btn.text == "Auto: On", "Auto button did not toggle to On")
			intro.call("_on_auto_pressed")
			_assert(auto_btn.text == "Auto: Off", "Auto button did not toggle back to Off")

			# Advance to Panel 4 (final panel) for New Journey CTA check
			intro.call("_show_panel", 3)
			await process_frame
			_assert(chapter.text == "IV. Call to Arms", "Panel 4 chapter mismatch: %s" % chapter.text)
			_assert(next_btn.text == "Enter Oakvale →", "Final panel New Journey CTA mismatch: %s" % next_btn.text)

			# Replay mode should label the final CTA Back to Title
			st.set("story_replay_only", true)
			intro.call("_show_panel", 3)
			await process_frame
			_assert(next_btn.text == "Back to Title", "Replay mode final CTA mismatch: %s" % next_btn.text)
			st.set("story_replay_only", false)
		intro.queue_free()

	print("Results: %d failed" % failed)
	quit(1 if failed > 0 else 0)
