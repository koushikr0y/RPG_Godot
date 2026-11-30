extends Node2D
class_name FloatingText
## Crisp world-space floating combat/reward popup scaled down to stay sharp under 3x camera zoom.

@onready var label: Label = $Label


func setup(text: String, color: Color = Color(1.0, 0.96, 0.88, 1.0), is_crit: bool = false) -> void:
	if label == null:
		label = get_node_or_null("Label") as Label
	if label:
		label.text = text
		label.add_theme_color_override("font_color", color)
	scale = Vector2(0.42, 0.42) if is_crit else Vector2(0.32, 0.32)
	z_index = 40

	var target_y := position.y - (22.0 if is_crit else 16.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", target_y, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.65).set_delay(0.18)
	tw.chain().tween_callback(queue_free)
