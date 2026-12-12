extends AudioStreamPlayer

var is_transitioning := false

func _ready() -> void:
	bus = &"SFX"
	if not stream:
		stream = load("res://SFX/ui_click.wav")
	get_tree().node_added.connect(_on_node_added)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(button)

func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_play_click):
		node.pressed.connect(_play_click)

func _play_click() -> void:
	if stream and not is_transitioning:
		play()

func change_scene(path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	await _play_transition_sound()
	var tree := get_tree()
	var error := tree.change_scene_to_file(path)
	if error != OK:
		push_error("Could not change scene: %s" % error_string(error))
	else:
		tree.paused = false
	is_transitioning = false

func quit_game() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	await _play_transition_sound()
	get_tree().quit()

func _play_transition_sound() -> void:
	if not stream:
		return
	play()
	var duration := stream.get_length()
	if duration <= 0.0:
		push_warning("Button sound has no known duration; cannot wait before changing scenes.")
		return
	await get_tree().create_timer(duration / pitch_scale, true, false, true).timeout
