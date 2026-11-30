extends AnimatedSprite2D
## One-shot strip FX built dynamically from any horizontal sprite strip and freed on finish.


func play_strip(tex: Texture2D, frame_size: Vector2i = Vector2i(32, 32), fps: float = 16.0, scale_val: float = 1.0, tint: Color = Color(1, 1, 1, 1)) -> void:
	if tex == null:
		queue_free()
		return
	var sf := SpriteFrames.new()
	sf.set_animation_speed(&"default", fps)
	sf.set_animation_loop(&"default", false)
	var count := maxi(1, int(tex.get_width() / frame_size.x))
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
		sf.add_frame(&"default", at)
	sprite_frames = sf
	scale = Vector2(scale_val, scale_val)
	modulate = tint
	z_index = 16
	animation_finished.connect(queue_free)
	play(&"default")
