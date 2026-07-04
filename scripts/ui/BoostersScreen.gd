class_name BoostersScreen
extends Control

const MAIN_MENU_BG: String = "res://assets/backgrounds/bg_menu_main.jpg"
const NEW_BADGE_PATH: String = "res://assets/ui/badge_new.png"
const NEW_BADGE_SIZE: int = 82

var on_back: Callable

func setup(back_callback: Callable) -> void:
	on_back = back_callback

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AshenUi.add_screen_background(self, MAIN_MENU_BG, Color("#09070a"))

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.56)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	AshenUi.add_currency_overlay(self, SaveManager.data.get("vestiges", 0), SaveManager.token_label())

	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_bottom = -AshenUi.px(AshenUi.FOOTER_RESERVED_HEIGHT)
	box.add_theme_constant_override("separation", AshenUi.px(14))
	add_child(box)

	box.add_child(AshenUi.plain_label("Boosters", 30, "#f2dfbd"))

	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(center)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", AshenUi.px(18))
	grid.add_theme_constant_override("v_separation", AshenUi.px(18))
	center.add_child(grid)

	for booster_item in GameData.boosters:
		var booster: Dictionary = booster_item as Dictionary
		var count: int = SaveManager.booster_count(String(booster.get("id", "")))
		grid.add_child(_owned_booster_card(booster, count))

	AshenUi.add_footer_back_button(self, "Retour au menu", on_back)

func _owned_booster_card(booster: Dictionary, count: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var transparent_style: StyleBoxFlat = StyleBoxFlat.new()
	transparent_style.bg_color = Color.TRANSPARENT
	panel.add_theme_stylebox_override("panel", transparent_style)
	panel.custom_minimum_size = Vector2(AshenUi.px(360), AshenUi.px(560))

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", AshenUi.px(8))
	panel.add_child(box)

	box.add_child(_booster_image(booster))
	box.add_child(AshenUi.plain_label(String(booster.get("name", "")), 18, "#f2dfbd"))
	box.add_child(AshenUi.body_label(String(booster.get("description", "")), 12, "#c9b99b"))
	box.add_child(AshenUi.technical_label("Quantite: %s" % count, 20, "#d4af37"))
	var open_button: Button = AshenUi.main_button("Ouvrir", func(): _on_open_booster(booster))
	open_button.disabled = count <= 0
	box.add_child(open_button)
	return panel

func _booster_image(booster: Dictionary) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.custom_minimum_size = Vector2(AshenUi.px(220), AshenUi.px(330))
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture = AshenUi.load_texture_region(String(booster.get("image", "")), booster.get("image_region", null))
	return rect

func _on_open_booster(booster: Dictionary) -> void:
	var b_id: String = String(booster.get("id", ""))
	if SaveManager.spend_booster(b_id):
		var collection_before: Dictionary = (SaveManager.data.get("collection", {}) as Dictionary).duplicate(true)
		var drawn_cards: Array = GameData.open_booster(b_id)
		_show_opening_animation(drawn_cards, _new_card_ids(drawn_cards, collection_before))

func _new_card_ids(cards: Array, collection_before: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for card_value in cards:
		var card: Dictionary = card_value as Dictionary
		var card_id: String = String(card.get("id", ""))
		if card_id != "" and int(collection_before.get(card_id, 0)) <= 0:
			result[card_id] = true
	return result

func _show_opening_animation(cards: Array, new_card_ids: Dictionary = {}) -> void:
	var overlay: ColorRect = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.95)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	
	var title = AshenUi.plain_label("Cartes Obtenues !", 40, "#d4af37")
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.offset_top = 100
	overlay.add_child(title)
	
	var cards_center: CenterContainer = CenterContainer.new()
	cards_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(cards_center)
	
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	cards_center.add_child(hbox)
	
	for i in range(cards.size()):
		var card: Dictionary = cards[i] as Dictionary
		var rarity: String = String(card.get("rarity", ""))
		
		var card_wrapper: MarginContainer = MarginContainer.new()
		var front: Control = AshenUi.render_full_card(card, _rarity_color(rarity))
		card_wrapper.add_child(front)
		var is_new: bool = new_card_ids.has(String(card.get("id", "")))
		var new_badge: Control = _new_badge() if is_new else null
		if new_badge != null:
			card_wrapper.add_child(new_badge)
		
		var is_special: bool = rarity == "legendary" or rarity == "primordial"
		if is_special:
			front.visible = false
			if new_badge != null:
				new_badge.visible = false
			var card_back: TextureRect = AshenUi.card_back_rect(Vector2(200, 300))
			card_wrapper.add_child(card_back)
			
			var click_btn: Button = Button.new()
			click_btn.flat = true
			click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			card_wrapper.add_child(click_btn)
			
			click_btn.pressed.connect(func():
				click_btn.queue_free()
				card_wrapper.pivot_offset = Vector2(100, 150)
				var flip: Tween = card_wrapper.create_tween()
				flip.tween_property(card_wrapper, "scale:x", 0.0, 0.15).set_ease(Tween.EASE_IN)
				flip.tween_callback(func():
					card_back.visible = false
					front.visible = true
					if new_badge != null:
						new_badge.visible = true
				)
				flip.tween_property(card_wrapper, "scale:x", 1.0, 0.15).set_ease(Tween.EASE_OUT)
			)
		
		card_wrapper.modulate.a = 0.0
		card_wrapper.position.y += 50
		hbox.add_child(card_wrapper)
		
		var tween: Tween = create_tween()
		tween.tween_interval(i * 0.4)
		tween.tween_property(card_wrapper, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(card_wrapper, "position:y", card_wrapper.position.y - 50, 0.5).set_ease(Tween.EASE_OUT)
	
	var close_btn: Button = AshenUi.ui_button("Continuer", func(): 
		overlay.queue_free()
		_refresh()
	)
	close_btn.custom_minimum_size = Vector2(200, 50)
	
	var btn_center: CenterContainer = CenterContainer.new()
	btn_center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	btn_center.offset_top = -150
	btn_center.offset_bottom = -100
	btn_center.add_child(close_btn)
	btn_center.modulate.a = 0.0
	overlay.add_child(btn_center)
	
	var t: Tween = create_tween()
	t.tween_interval(cards.size() * 0.4 + 0.5)
	t.tween_property(btn_center, "modulate:a", 1.0, 0.3)

func _new_badge() -> Control:
	var size_px: int = AshenUi.px(NEW_BADGE_SIZE)
	var layer: Control = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 20
	if ResourceLoader.exists(NEW_BADGE_PATH):
		var badge: TextureRect = TextureRect.new()
		badge.texture = load(NEW_BADGE_PATH) as Texture2D
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -size_px - AshenUi.px(2)
		badge.offset_top = -size_px - AshenUi.px(2)
		badge.offset_right = -AshenUi.px(2)
		badge.offset_bottom = -AshenUi.px(2)
		layer.add_child(badge)
		return layer
	var fallback: Label = AshenUi.technical_label("NEW", 16, "#fff0c8")
	fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fallback.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fallback.offset_left = -size_px
	fallback.offset_top = -AshenUi.px(38)
	fallback.offset_right = 0
	fallback.offset_bottom = 0
	layer.add_child(fallback)
	return layer

func _rarity_color(rarity: String) -> String:
	return AshenUi.rarity_color(rarity)

func _refresh() -> void:
	for c in get_children():
		c.queue_free()
	_ready()
