extends Button

const HOVER_ROTATION: float = PI / 2.0
const ANIMATION_DURATION: float = 0.14

var icon_rect: TextureRect
var rotation_tween: Tween

func _init() -> void:
	flat = true
	custom_minimum_size = Vector2(62, 62)
	size_flags_horizontal = Control.SIZE_SHRINK_END
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _ready() -> void:
	flat = true
	
	icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = custom_minimum_size
	icon_rect.size = custom_minimum_size
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.pivot_offset = custom_minimum_size / 2.0
	
	var tex = load("res://assets/ui/gear_icon.png")
	if tex:
		icon_rect.texture = tex
	else:
		var img = Image.new()
		var path = ProjectSettings.globalize_path("res://assets/ui/gear_icon.png")
		if img.load(path) == OK:
			icon_rect.texture = ImageTexture.create_from_image(img)
			
	add_child(icon_rect)
	
	mouse_entered.connect(_rotate_to_hover)
	mouse_entered.connect(AudioManager.play_options_gear_hover)
	mouse_exited.connect(_rotate_to_idle)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and icon_rect != null:
		icon_rect.size = size
		icon_rect.pivot_offset = size / 2.0

func _rotate_to_hover() -> void:
	_tween_rotation(HOVER_ROTATION)

func _rotate_to_idle() -> void:
	_tween_rotation(0.0)

func _tween_rotation(target_rotation: float) -> void:
	if icon_rect == null:
		return
	if rotation_tween != null:
		rotation_tween.kill()
	rotation_tween = create_tween()
	rotation_tween.tween_property(icon_rect, "rotation", target_rotation, ANIMATION_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
