extends PlayerState
class_name PlayerStateIdle

func enter_state() -> void:
	player.play_direction_anim("idle")

func _input(event: InputEvent) -> void:
	if player == null or player.input_locked:
		return
	if event.is_action_pressed("dash") and player.try_dash():
		return
	if event.is_action_pressed("attack"):
		fsm.transition_to("Attack")
		return
	
	if player.is_moving():
		fsm.transition_to("Walk")


func process_state(_delta: float) -> void:
	if player == null or player.input_locked:
		return
	if player.is_moving():
		fsm.transition_to("Walk")
