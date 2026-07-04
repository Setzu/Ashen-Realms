extends Control

const UI_SCALE: float = 1.0
const DUNGEON_BG: String = "res://assets/backgrounds/bg_dungeon_combat.jpg"
const CARD_BACK: String = "res://assets/cards/cards_back.png"
const DUNGEON_LOG_BG: String = "res://assets/backgrounds/bg_ui_dungeon_log.png"
const VICTORY_BG: String = "res://assets/backgrounds/bg_ui_victory.jpg"
const DEFEAT_BG: String = "res://assets/backgrounds/bg_ui_defeat.png"
const CUSTOM_CURSOR_ARROW: String = "res://assets/ui/cursor_arrow.png"
const END_TURN_ICON: String = "res://assets/ui/button_end_turn.png"
const RESOURCE_ICON: String = "res://assets/ui/resources_icon.png"
const RESOURCE_COUNTER_FONT: String = "res://assets/fonts/Alegreya_Sans_SC/AlegreyaSansSC-Bold.ttf"
const HEALTH_BAR_FRAME: String = "res://assets/ui/health_bar_dragon_frame.png"
const HEALTH_BAR_FRAME_REGION: Array = [20, 260, 990, 500]
const DUNGEON_LOG_FRAME: String = "res://assets/ui/dungeon_log_frame.png"
const DUNGEON_PROGRESS_PANEL: String = "res://assets/ui/dungeon_progress_panel.png"
const TALISMAN_SLOTS_FRAME: String = "res://assets/ui/talisman_slots_dragon_frame.png"
const END_TURN_ICON_REGION: Array = [276, 60, 481, 452]
const RESOURCE_ICON_REGION: Array = [170, 110, 684, 790]
const CARD_CORNER_RADIUS: int = 16
const PLAYER_HAND_CARD_WIDTH: int = 140
const PLAYER_HAND_CARD_HEIGHT: int = 212
const HERO_COMBAT_CARD_WIDTH: int = 187
const HERO_COMBAT_CARD_HEIGHT: int = 281
const HERO_GROUP_CENTER_BALANCE: int = 74
const ENEMY_CENTER_BALANCE: int = 365
const COMBAT_STATUS_ICON_SIZE: int = 64
const PLAYER_STATUS_ICON_SIZE: int = 64
const COMBAT_STATUS_COLUMNS: int = 5
const ENEMY_AREA_RAISE: int = 56
const MainMenuScreenScript: Script = preload("res://scripts/ui/MainMenuScreen.gd")
const DungeonSelectScreenScript: Script = preload("res://scripts/ui/DungeonSelectScreen.gd")
const CollectionScreenScript: Script = preload("res://scripts/ui/CollectionScreen.gd")
const DecksScreenScript: Script = preload("res://scripts/ui/DecksScreen.gd")
const OptionsScreenScript: Script = preload("res://scripts/ui/OptionsScreen.gd")
const ShopScreenScript: Script = preload("res://scripts/ui/ShopScreen.gd")
const BoostersScreenScript: Script = preload("res://scripts/ui/BoostersScreen.gd")

var root: VBoxContainer
var content: Control
var shell_margin: MarginContainer
var header_bar: HBoxContainer
var status_bar: HBoxContainer
var message_label: Label
var reward_locked: bool = false
var hand_card_nodes: Array[Control] = []
var draw_deck_anchor: Control
var draw_animation_scheduled: bool = false
var enemy_hand_card_nodes: Array[Control] = []
var enemy_draw_deck_anchor: Control
var enemy_hand_visual_anchor: Control
var enemy_discard_anchor: Control
var discard_modal: Control
var enemy_draw_animation_scheduled: bool = false
var monster_visual_anchor: Control
var hero_visual_anchor: Control
var hero_health_bar: ProgressBar
var hero_health_value_label: Label
var hero_status_grid: Control
var enemy_status_grid: Control

func _ready() -> void:
	randomize()
	theme = AshenUi.game_theme()
	_apply_custom_cursor()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_shell()
	RunManager.combat_started.connect(_show_combat)
	RunManager.combat_updated.connect(_refresh_combat)
	RunManager.combat_won.connect(_show_encounter_reward)
	RunManager.dungeon_event_started.connect(_show_dungeon_event)
	RunManager.dungeon_event_updated.connect(_show_dungeon_event)
	RunManager.run_finished.connect(_show_run_end)
	RunManager.entity_damaged.connect(_spawn_floating_text)
	RunManager.play_vfx.connect(_spawn_vfx)
	_show_main_menu()

func _apply_custom_cursor() -> void:
	var cursor_texture: Texture2D = load(CUSTOM_CURSOR_ARROW) as Texture2D
	if cursor_texture != null:
		Input.set_custom_mouse_cursor(cursor_texture, Input.CURSOR_ARROW, Vector2(1, 1))
	
	var pointer_texture: Texture2D = load("res://assets/ui/cursor_pointer.png") as Texture2D
	if pointer_texture != null:
		Input.set_custom_mouse_cursor(pointer_texture, Input.CURSOR_POINTING_HAND, Vector2(4, 0))

func _build_shell() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color("#0d0b10")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin: MarginContainer = MarginContainer.new()
	shell_margin = margin
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", px(24))
	margin.add_theme_constant_override("margin_right", px(24))
	margin.add_theme_constant_override("margin_top", px(18))
	margin.add_theme_constant_override("margin_bottom", px(18))
	add_child(margin)

	root = VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", px(10))
	margin.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header_bar = header
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", px(14))
	root.add_child(header)

	var title: Label = plain_label("Ashen Realms", 28, "#f2dfbd")
	title.custom_minimum_size = Vector2(px(360), px(42))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	status_bar = HBoxContainer.new()
	status_bar.alignment = BoxContainer.ALIGNMENT_END
	status_bar.custom_minimum_size = Vector2(px(280), px(38))
	header.add_child(status_bar)

	message_label = body_label("", 14, "#ff7b72")
	root.add_child(message_label)

	content = Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)

func clear_content(show_shell_chrome: bool = true, use_shell_margin: bool = true) -> void:
	discard_modal = null
	refresh_status()
	message_label.text = ""
	_set_shell_chrome(show_shell_chrome)
	_set_shell_margin(use_shell_margin)
	for child in content.get_children():
		child.queue_free()

func refresh_status() -> void:
	if status_bar == null:
		return
	for child in status_bar.get_children():
		status_bar.remove_child(child)
		child.queue_free()
	status_bar.add_child(AshenUi.currency_pair(SaveManager.data.get("vestiges", 0), SaveManager.token_label(), 19, 52))
	var options_margin: MarginContainer = MarginContainer.new()
	options_margin.add_theme_constant_override("margin_left", px(20))
	options_margin.add_theme_constant_override("margin_right", px(6))
	options_margin.add_child(AshenUi.gear_button(_show_options_screen))
	status_bar.add_child(options_margin)

func _set_shell_chrome(visible: bool) -> void:
	if header_bar != null:
		header_bar.visible = visible
	if message_label != null:
		message_label.visible = visible and not message_label.text.is_empty()

func _set_shell_margin(enabled: bool) -> void:
	if shell_margin == null:
		return
	var horizontal: int = px(24) if enabled else 0
	var vertical: int = px(18) if enabled else 0
	shell_margin.add_theme_constant_override("margin_left", horizontal)
	shell_margin.add_theme_constant_override("margin_right", horizontal)
	shell_margin.add_theme_constant_override("margin_top", vertical)
	shell_margin.add_theme_constant_override("margin_bottom", vertical)

func _show_main_menu() -> void:
	reward_locked = false
	AudioManager.play_menu()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = MainMenuScreenScript.new()
	screen.setup({
		"collection": _show_collection_screen,
		"dungeon": _show_dungeon_select,
		"decks": _show_decks_screen,
		"boosters": _show_boosters_screen,
		"shop": _show_shop_screen,
		"options": _show_options_screen,
		"vestiges": SaveManager.data.get("vestiges", 0),
		"tokens": SaveManager.token_label()
	})
	content.add_child(screen)

func _show_dungeon_select() -> void:
	AudioManager.play_dungeon_select()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = DungeonSelectScreenScript.new()
	screen.setup({
		"menu": _show_main_menu,
		"select_dungeon": _select_dungeon_and_prepare,
		"start_run": _try_start_run
	})
	content.add_child(screen)

func _select_dungeon_and_prepare(dungeon_id: String) -> void:
	RunManager.select_dungeon(dungeon_id)

func _show_collection_screen() -> void:
	AudioManager.play_collection()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = CollectionScreenScript.new()
	screen.setup(_show_main_menu)
	content.add_child(screen)

func _show_decks_screen() -> void:
	AudioManager.play_collection()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = DecksScreenScript.new()
	screen.setup(_show_main_menu, _show_deck_builder)
	content.add_child(screen)

func _show_deck_builder(deck_id: String = "") -> void:
	AudioManager.play_menu()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = DeckBuilderScreen.new()
	screen.setup(_show_decks_screen, deck_id)
	content.add_child(screen)

func _show_boosters_screen() -> void:
	AudioManager.play_collection()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = BoostersScreenScript.new()
	screen.setup(_show_main_menu)
	content.add_child(screen)

func _show_shop_screen() -> void:
	AudioManager.play_collection()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	var screen = ShopScreenScript.new()
	screen.setup(_show_main_menu, refresh_status)
	content.add_child(screen)

func _show_options_screen() -> void:
	if get_node_or_null("OptionsOverlay") != null:
		return
	var screen = OptionsScreenScript.new()
	screen.name = "OptionsOverlay"
	var abandon_callback: Callable = show_abandon_confirmation if RunManager.active else Callable()
	screen.setup(func(): screen.queue_free(), abandon_callback)
	add_child(screen)

func _try_start_run() -> void:
	if not RunManager.can_start():
		message_label.text = "Selection incomplete."
		return
	if not RunManager.start_run():
		message_label.text = "Impossible de lancer: aucun jeton ou donnees invalides."

func _show_combat() -> void:
	reward_locked = false
	draw_combat()

func _refresh_combat() -> void:
	if RunManager.active and not reward_locked:
		draw_combat()

func draw_combat() -> void:
	var is_event_boss: bool = RunManager.current_encounter_is_event and String(RunManager.current_event.get("id", "")) == "eclipse_herald"
	var custom_music = String(RunManager.dungeon.get("music", ""))
	var is_final_boss: bool = RunManager.encounter_index >= RunManager.encounters.size() - 1
	AudioManager.play_dungeon_combat(is_final_boss, custom_music, is_event_boss)
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	monster_visual_anchor = null
	hero_visual_anchor = null
	hero_health_bar = null
	hero_health_value_label = null
	enemy_hand_card_nodes = []
	enemy_draw_deck_anchor = null
	enemy_hand_visual_anchor = null
	enemy_discard_anchor = null
	add_screen_background(combat_background_path(), Color("#08070a"))

	var board: Control = Control.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(board)

	var top_line: HBoxContainer = HBoxContainer.new()
	top_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_line.offset_left = px(8)
	top_line.offset_top = px(6)
	top_line.offset_right = -px(8)
	# The 62 px gear must remain entirely inside its parent's input rectangle.
	top_line.offset_bottom = px(76)
	top_line.z_index = 1000
	top_line.alignment = BoxContainer.ALIGNMENT_END
	top_line.add_theme_constant_override("separation", px(12))
	board.add_child(top_line)
	top_line.add_child(_combat_status_row())

	var enemy_strip: PanelContainer = enemy_card_zones_panel() if RunManager.enemy_uses_card_ai() else enemy_hud_only_panel()
	enemy_strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	enemy_strip.offset_left = px(6)
	enemy_strip.offset_top = px(56 - ENEMY_AREA_RAISE)
	enemy_strip.offset_right = -px(6)
	enemy_strip.offset_bottom = px(256 - ENEMY_AREA_RAISE)
	board.add_child(enemy_strip)

	var arena: HBoxContainer = HBoxContainer.new()
	arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	arena.offset_left = px(6)
	arena.offset_top = px(260 - ENEMY_AREA_RAISE)
	arena.offset_right = -px(6)
	arena.offset_bottom = -px(241)
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.add_theme_constant_override("separation", px(14))
	board.add_child(arena)

	var left: VBoxContainer = VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size = Vector2(px(360), 0)
	left.add_theme_constant_override("separation", -px(60))
	arena.add_child(left)
	left.add_child(dungeon_progress_panel())
	left.add_child(log_panel())

	var center: VBoxContainer = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", px(12))
	arena.add_child(center)
	var enemy_row: HBoxContainer = HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(enemy_row)
	var enemy_panel: PanelContainer = monster_panel(RunManager.enemy)
	enemy_row.add_child(enemy_panel)
	# Balance the 360 px dungeon sidebar and arena separation so the enemy's
	# visual center matches the viewport center rather than the remaining column.
	var enemy_center_balance: Control = Control.new()
	enemy_center_balance.custom_minimum_size = Vector2(px(ENEMY_CENTER_BALANCE), 0)
	enemy_center_balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_row.add_child(enemy_center_balance)
	monster_visual_anchor = enemy_panel

	var battlefield: Control = Control.new()
	battlefield.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.custom_minimum_size = Vector2(0, px(6))
	center.add_child(battlefield)
	center.add_child(hero_equipment_area())

	var bottom_hand: PanelContainer = hand_panel()
	bottom_hand.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_hand.offset_left = px(6)
	bottom_hand.offset_top = -px(235)
	bottom_hand.offset_right = -px(6)
	bottom_hand.offset_bottom = 0
	board.add_child(bottom_hand)
	var draw_count: int = RunManager.pending_draw_animation_count
	if draw_count > 0 and not draw_animation_scheduled:
		draw_animation_scheduled = true
		call_deferred("_animate_drawn_cards", draw_count)
	var enemy_draw_count: int = RunManager.pending_enemy_draw_animation_count
	if enemy_draw_count > 0 and not enemy_draw_animation_scheduled:
		enemy_draw_animation_scheduled = true
		call_deferred("_animate_enemy_drawn_cards", enemy_draw_count)
	if RunManager.is_tutorial_run():
		_add_tutorial_overlay(board)

func _combat_status_row() -> PanelContainer:
	var backdrop: PanelContainer = PanelContainer.new()
	var backdrop_style: StyleBoxFlat = StyleBoxFlat.new()
	backdrop_style.bg_color = Color(0.02, 0.015, 0.035, 0.55)
	backdrop_style.set_corner_radius_all(px(14))
	backdrop_style.content_margin_left = px(16)
	backdrop_style.content_margin_right = px(16)
	backdrop_style.content_margin_top = px(8)
	backdrop_style.content_margin_bottom = px(8)
	backdrop.add_theme_stylebox_override("panel", backdrop_style)
	backdrop.size_flags_horizontal = Control.SIZE_SHRINK_END
	var status: HBoxContainer = AshenUi.currency_pair(SaveManager.data.get("vestiges", 0), SaveManager.token_label(), 17, 44)
	status.size_flags_horizontal = Control.SIZE_SHRINK_END
	var options_margin: MarginContainer = MarginContainer.new()
	options_margin.add_theme_constant_override("margin_left", px(16))
	options_margin.add_child(AshenUi.gear_button(_show_options_screen))
	status.add_child(options_margin)
	backdrop.add_child(status)
	return backdrop

func combat_player_hud() -> VBoxContainer:
	return combatant_hud(
		RunManager.hero_hp,
		RunManager.hero_max_hp,
		"#8f2835",
		"",
		RunManager.hero_statuses,
		true,
		true
	)

func combat_enemy_hud() -> VBoxContainer:
	return combatant_hud(
		RunManager.enemy_hp,
		int(RunManager.enemy.get("pv", 1)),
		"#8f2835",
		"",
		RunManager.enemy_statuses,
		false
	)

func combatant_hud(current_hp: int, maximum_hp: int, health_color: String, extra_text: String = "", statuses: Array = [], statuses_before_health: bool = false, track_hero_health: bool = false) -> VBoxContainer:
	var hud: VBoxContainer = VBoxContainer.new()
	hud.custom_minimum_size = Vector2(px(340), 0)
	hud.alignment = BoxContainer.ALIGNMENT_END if statuses_before_health else BoxContainer.ALIGNMENT_BEGIN
	hud.add_theme_constant_override("separation", px(2))
	if statuses_before_health:
		var sgrid = status_icon_grid(statuses, "#ffb86b", PLAYER_STATUS_ICON_SIZE)
		hud.add_child(sgrid)
		if track_hero_health:
			hero_status_grid = sgrid
		else:
			enemy_status_grid = sgrid
	var health_stack: Control = combat_health_bar(current_hp, maximum_hp, health_color, 320)
	hud.add_child(health_stack)
	if track_hero_health:
		hero_health_bar = health_stack.get_meta("health_bar") as ProgressBar
		hero_health_value_label = health_stack.get_meta("health_value_label") as Label
	var stats_text: String = extra_text
	var stats_label: Label = technical_label(stats_text, 11, "#c9b99b")
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.visible = extra_text != ""
	hud.add_child(stats_label)
	if not statuses_before_health:
		var sgrid = status_icon_grid(statuses, "#ff7b72")
		hud.add_child(sgrid)
		if track_hero_health:
			hero_status_grid = sgrid
		else:
			enemy_status_grid = sgrid
	return hud

func combat_health_bar(current_hp: int, maximum_hp: int, health_color: String, bar_width: int) -> Control:
	var stack: Control = Control.new()
	var frame_height: int = int(round(float(bar_width) * 500.0 / 990.0))
	stack.custom_minimum_size = Vector2(px(bar_width), px(frame_height))
	var slot_position: Vector2 = Vector2(px(int(round(float(bar_width) * 0.128))), px(int(round(float(frame_height) * 0.28))))
	var slot_size: Vector2 = Vector2(px(int(round(float(bar_width) * 0.82))), px(int(round(float(frame_height) * 0.44))))
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0
	bar.max_value = max(1, maximum_hp)
	bar.value = clamp(current_hp, 0, maximum_hp)
	bar.show_percentage = false
	bar.position = slot_position
	bar.size = slot_size
	bar.custom_minimum_size = slot_size
	var background: StyleBoxFlat = StyleBoxFlat.new()
	background.bg_color = Color("#160b0dca")
	background.corner_radius_top_left = px(10)
	background.corner_radius_top_right = px(10)
	background.corner_radius_bottom_left = px(10)
	background.corner_radius_bottom_right = px(10)
	bar.add_theme_stylebox_override("background", background)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(health_color)
	fill.corner_radius_top_left = px(10)
	fill.corner_radius_top_right = px(10)
	fill.corner_radius_bottom_left = px(10)
	fill.corner_radius_bottom_right = px(10)
	bar.add_theme_stylebox_override("fill", fill)
	# The life gauge sits behind the transparent dragon frame so its metallic
	# borders naturally mask the rounded ends and remain perfectly crisp.
	stack.add_child(bar)
	if ResourceLoader.exists(HEALTH_BAR_FRAME):
		var frame: TextureRect = TextureRect.new()
		frame.texture = AshenUi.load_texture_region(HEALTH_BAR_FRAME, HEALTH_BAR_FRAME_REGION)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(frame)
	var value_label: Label = technical_label("PV %s / %s" % [current_hp, maximum_hp], 13, "#fff1e8")
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.position = slot_position
	value_label.size = slot_size
	value_label.custom_minimum_size = slot_size
	value_label.add_theme_color_override("font_shadow_color", Color("#24080c"))
	value_label.add_theme_constant_override("shadow_offset_x", 1)
	value_label.add_theme_constant_override("shadow_offset_y", 1)
	stack.add_child(value_label)
	stack.set_meta("health_bar", bar)
	stack.set_meta("health_value_label", value_label)
	return stack

func _refresh_combat_status_huds() -> void:
	if is_instance_valid(hero_status_grid) and hero_status_grid.get_parent() != null:
		var parent = hero_status_grid.get_parent()
		var idx = hero_status_grid.get_index()
		hero_status_grid.queue_free()
		hero_status_grid = status_icon_grid(RunManager.hero_statuses, "#ffb86b", PLAYER_STATUS_ICON_SIZE)
		parent.add_child(hero_status_grid)
		parent.move_child(hero_status_grid, idx)
	if is_instance_valid(enemy_status_grid) and enemy_status_grid.get_parent() != null:
		var parent = enemy_status_grid.get_parent()
		var idx = enemy_status_grid.get_index()
		enemy_status_grid.queue_free()
		enemy_status_grid = status_icon_grid(RunManager.enemy_statuses, "#ff7b72")
		parent.add_child(enemy_status_grid)
		parent.move_child(enemy_status_grid, idx)

func _refresh_hero_health_hud() -> void:
	if not is_instance_valid(hero_health_bar) or not is_instance_valid(hero_health_value_label):
		return
	hero_health_bar.max_value = max(1, RunManager.hero_max_hp)
	hero_health_bar.value = clamp(RunManager.hero_hp, 0, RunManager.hero_max_hp)
	hero_health_value_label.text = "PV %s / %s" % [RunManager.hero_hp, RunManager.hero_max_hp]

func hand_panel() -> PanelContainer:
	hand_card_nodes = []
	draw_deck_anchor = null
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(0, px(235))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outer: HBoxContainer = HBoxContainer.new()
	outer.add_theme_constant_override("separation", px(12))
	panel.add_child(outer)

	var deck_area: VBoxContainer = pile_column(RunManager.draw_pile.size(), true, "")
	outer.add_child(deck_area)
	draw_deck_anchor = deck_area

	outer.add_child(combat_player_hud())

	var hand_area: VBoxContainer = VBoxContainer.new()
	hand_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_area.add_theme_constant_override("separation", px(8))
	outer.add_child(hand_area)

	var hand_overlay: Control = Control.new()
	hand_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_overlay.clip_contents = false
	panel.add_child(hand_overlay)
	var row_center: CenterContainer = CenterContainer.new()
	row_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_center.clip_contents = false
	hand_overlay.add_child(row_center)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", px(10))
	row_center.add_child(row)
	var animated_start_index: int = max(0, RunManager.hand.size() - RunManager.pending_draw_animation_count)
	for i in range(RunManager.hand.size()):
		var card_id: String = String(RunManager.hand[i])
		var card: Dictionary = GameData.card(card_id)
		var card_panel_node: PanelContainer = play_card_panel(card, i)
		if i >= animated_start_index and RunManager.pending_draw_animation_count > 0:
			card_panel_node.modulate.a = 0.0
		hand_card_nodes.append(card_panel_node)
		row.add_child(card_panel_node)

	# Keep the end-turn control anchored to a full five-card hand so playing or
	# discarding cards never makes the button drift toward the remaining cards.
	var fixed_hand_size: int = RunManager.HAND_SIZE
	var hand_width: int = fixed_hand_size * PLAYER_HAND_CARD_WIDTH + max(0, fixed_hand_size - 1) * 10
	var fixed_icon_gap: int = 44
	var resource_icon: Control = resource_counter_icon()
	resource_icon.set_anchors_preset(Control.PRESET_CENTER)
	var resource_icon_right: int = -int(ceil(float(hand_width) / 2.0)) - fixed_icon_gap
	resource_icon.offset_left = px(resource_icon_right - 128)
	resource_icon.offset_right = px(resource_icon_right)
	resource_icon.offset_top = -px(64)
	resource_icon.offset_bottom = px(64)
	hand_overlay.add_child(resource_icon)

	var end_button: TextureButton = end_turn_button()
	end_button.set_anchors_preset(Control.PRESET_CENTER)
	var end_button_left: int = int(ceil(float(hand_width) / 2.0)) + fixed_icon_gap
	end_button.offset_left = px(end_button_left)
	end_button.offset_right = px(end_button_left + 128)
	end_button.offset_top = -px(64)
	end_button.offset_bottom = px(64)
	hand_overlay.add_child(end_button)

	var discard_area: VBoxContainer = pile_column(RunManager.discard_pile.size(), false, last_discard_id())
	outer.add_child(discard_area)
	return panel

func resource_counter_icon() -> Control:
	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(px(128), px(128))
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: TextureRect = TextureRect.new()
	icon.texture = AshenUi.load_texture_region(RESOURCE_ICON, RESOURCE_ICON_REGION)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(icon)
	var value_label: Label = technical_label(str(RunManager.resources), 32, "#fff0d0")
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(RESOURCE_COUNTER_FONT):
		value_label.add_theme_font_override("font", load(RESOURCE_COUNTER_FONT) as Font)
	value_label.add_theme_color_override("font_shadow_color", Color("#210809"))
	value_label.add_theme_constant_override("shadow_offset_x", px(2))
	value_label.add_theme_constant_override("shadow_offset_y", px(2))
	stack.add_child(value_label)
	return stack

func end_turn_button() -> TextureButton:
	var texture: Texture2D = AshenUi.load_texture_region(END_TURN_ICON, END_TURN_ICON_REGION)
	var button: TextureButton = TextureButton.new()
	button.texture_normal = texture
	button.texture_hover = texture
	button.texture_pressed = texture
	button.texture_disabled = texture
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.custom_minimum_size = Vector2(px(128), px(128))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = "Terminer le tour"
	button.disabled = not RunManager.tutorial_allows("end_turn")
	if RunManager.is_tutorial_guidance_active() and String(RunManager.tutorial_step().get("action", "")) == "end_turn":
		_add_end_turn_tutorial_ring(button)
	button.resized.connect(func(): button.pivot_offset = button.size / 2.0)
	button.mouse_entered.connect(AudioManager.play_button_hover)
	button.mouse_entered.connect(func(): button.self_modulate = Color(1.12, 1.08, 1.16))
	button.mouse_exited.connect(func(): button.self_modulate = Color.WHITE)
	button.button_down.connect(AudioManager.play_button_click)
	button.pressed.connect(_flip_end_turn_button.bind(button))
	return button

func _add_end_turn_tutorial_ring(button: TextureButton) -> void:
	var ring: PanelContainer = PanelContainer.new()
	ring.name = "TutorialEndTurnHighlight"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 5
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -px(8)
	ring.offset_top = -px(8)
	ring.offset_right = px(8)
	ring.offset_bottom = px(8)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("#00000000")
	style.border_color = Color("#ffd76a")
	style.set_border_width_all(px(4))
	var radius: int = px(72)
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	ring.add_theme_stylebox_override("panel", style)
	ring.pivot_offset = ring.size / 2.0
	button.add_child(ring)
	_animate_tutorial_highlight(ring)

func _animate_tutorial_highlight(node: Control) -> void:
	node.modulate.a = 0.7
	var tween: Tween = create_tween()
	tween.set_loops()
	tween.tween_property(node, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node, "modulate:a", 0.4, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _flip_end_turn_button(button: TextureButton) -> void:
	if button.disabled:
		return
	if not RunManager.prepare_end_turn():
		return
	button.disabled = true
	button.pivot_offset = button.size / 2.0
	var tween: Tween = button.create_tween()
	tween.tween_property(button, "rotation", button.rotation + PI, 0.32).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_animate_enemy_turn.bind(button))

func _animate_drawn_cards(draw_count: int) -> void:
	if draw_count <= 0 or draw_deck_anchor == null or hand_card_nodes.is_empty():
		RunManager.pending_draw_animation_count = 0
		draw_animation_scheduled = false
		return
	RunManager.pending_draw_animation_count = 0
	draw_animation_scheduled = false
	var start_index: int = max(0, hand_card_nodes.size() - draw_count)
	var start_rect: Rect2 = draw_deck_anchor.get_global_rect()
	var start_center: Vector2 = start_rect.get_center()
	for i in range(start_index, hand_card_nodes.size()):
		var target: Control = hand_card_nodes[i]
		if target == null:
			continue
		target.modulate.a = 0.0
		var ghost: TextureRect = card_back_rect(Vector2(px(110), px(165)))
		ghost.size = Vector2(px(110), px(165))
		ghost.z_index = 100
		content.add_child(ghost)
		var target_rect: Rect2 = target.get_global_rect()
		var start_position: Vector2 = start_center - ghost.size / 2.0
		var target_position: Vector2 = target_rect.get_center() - ghost.size / 2.0
		ghost.global_position = start_position
		ghost.modulate.a = 0.95
		var tween: Tween = create_tween()
		tween.tween_interval(float(i - start_index) * 0.055)
		tween.tween_property(ghost, "global_position", target_position, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(ghost, "scale", Vector2(1.08, 1.08), 0.12).set_ease(Tween.EASE_OUT)
		tween.tween_property(ghost, "modulate:a", 0.0, 0.08)
		var final_y: float = target.position.y
		var start_y: float = final_y - px(15)
		tween.parallel().tween_callback(func(): target.position.y = start_y)
		tween.parallel().tween_property(target, "modulate:a", 1.0, 0.15)
		tween.parallel().tween_property(target, "position:y", final_y, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_callback(ghost.queue_free)

func _animate_enemy_drawn_cards(draw_count: int) -> void:
	if draw_count <= 0 or enemy_draw_deck_anchor == null or enemy_hand_card_nodes.is_empty():
		RunManager.pending_enemy_draw_animation_count = 0
		enemy_draw_animation_scheduled = false
		return
	RunManager.pending_enemy_draw_animation_count = 0
	enemy_draw_animation_scheduled = false
	var start_index: int = max(0, enemy_hand_card_nodes.size() - draw_count)
	var start_center: Vector2 = enemy_draw_deck_anchor.get_global_rect().get_center()
	AudioManager.play_card_draw()
	for i in range(start_index, enemy_hand_card_nodes.size()):
		var target: Control = enemy_hand_card_nodes[i]
		if target == null:
			continue
		target.modulate.a = 0.0
		var ghost: TextureRect = card_back_rect(Vector2(px(96), px(144)))
		ghost.size = Vector2(px(96), px(144))
		ghost.z_index = 100
		content.add_child(ghost)
		var target_center: Vector2 = target.get_global_rect().get_center()
		ghost.global_position = start_center - ghost.size / 2.0
		ghost.modulate.a = 0.95
		var tween: Tween = create_tween()
		tween.tween_interval(float(i - start_index) * 0.055)
		tween.tween_property(ghost, "global_position", target_center - ghost.size / 2.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(ghost, "modulate:a", 0.0, 0.08)
		var final_y: float = target.position.y
		var start_y: float = final_y - px(12)
		tween.parallel().tween_callback(func(): target.position.y = start_y)
		tween.parallel().tween_property(target, "modulate:a", 1.0, 0.15)
		tween.parallel().tween_property(target, "position:y", final_y, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tween.tween_callback(ghost.queue_free)

func hero_equipment_area() -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(px(860), px(291))
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var outer: VBoxContainer = VBoxContainer.new()
	outer.add_theme_constant_override("separation", px(6))
	panel.add_child(outer)

	var top: HBoxContainer = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", px(12))
	outer.add_child(top)
	top.add_child(equipment_slot_widget("Arme", String(RunManager.equipment_slots.get("weapon", "")), Vector2(px(170), px(255))))
	top.add_child(hero_combat_card())
	top.add_child(equipment_slot_widget("Armure", String(RunManager.equipment_slots.get("defense", "")), Vector2(px(170), px(255))))
	top.add_child(talisman_slots_widget())
	return panel

func equipment_slot_widget(title: String, card_id: String, size: Vector2 = Vector2.ZERO) -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = size if size != Vector2.ZERO else Vector2(px(150), px(88))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = title + " : emplacement vide"
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(7))
	panel.add_child(box)
	var well: PanelContainer = panel_box("#00000000", "#00000000", 0)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(well)
	var inside: VBoxContainer = VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", px(3))
	well.add_child(inside)
	if card_id == "":
		var plus: Label = plain_label("+", 36, "#d6c6a8")
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.add_theme_color_override("font_shadow_color", Color("#130f14"))
		plus.add_theme_constant_override("shadow_offset_x", px(2))
		plus.add_theme_constant_override("shadow_offset_y", px(2))
		inside.add_child(plus)
		var empty_label: Label = body_label("Vide", 13, "#b8a88d")
		empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_color_override("font_shadow_color", Color("#130f14"))
		empty_label.add_theme_constant_override("shadow_offset_x", px(1))
		empty_label.add_theme_constant_override("shadow_offset_y", px(1))
		inside.add_child(empty_label)
	else:
		var card: Dictionary = GameData.card(card_id)
		panel.tooltip_text = equipped_card_tooltip(card, title)
		var art_path: String = String(card.get("illustration", ""))
		if art_path != "" and ResourceLoader.exists(art_path):
			var art: TextureRect = TextureRect.new()
			art.texture = load(art_path)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			art.size_flags_vertical = Control.SIZE_EXPAND_FILL
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inside.add_child(art)
		else:
			var card_name: Label = plain_label(String(card.get("name", card.get("nom", card_id))), 11, "#f2dfbd")
			card_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			inside.add_child(card_name)
			var card_type: Label = plain_label(AshenUi.card_type_label(String(card.get("type", ""))), 9, "#9f927c")
			card_type.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card_type.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			inside.add_child(card_type)
	_add_card_shadow(panel, px(12))
	return panel

func talisman_slots_widget() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", px(8))
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slot_size: Vector2 = Vector2(px(120), px(180))
	for i in range(3):
		var talisman_id: String = ""
		if i < RunManager.active_talismans.size():
			talisman_id = String(RunManager.active_talismans[i])
		var slot: PanelContainer = equipment_slot_widget("Talisman %s" % (i + 1), talisman_id, slot_size)
		row.add_child(slot)
	return row

func talisman_slot_content(index: int, card_id: String, slot_size: Vector2) -> Control:
	var slot: PanelContainer = panel_box("#00000000", "#08070a99", 2)
	slot.custom_minimum_size = slot_size
	slot.size = slot_size
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	if card_id == "":
		slot.tooltip_text = "Talisman %s : emplacement vide" % (index + 1)
		var plus: Label = plain_label("+", 14, "#6f6675")
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(plus)
		return slot
	var card: Dictionary = GameData.card(card_id)
	slot.tooltip_text = equipped_card_tooltip(card, "Talisman %s" % (index + 1))
	var art_path: String = String(card.get("illustration", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		var art: TextureRect = TextureRect.new()
		art.texture = load(art_path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot.add_child(art)
	else:
		var initial: Label = plain_label(String(card.get("nom", "?")).left(1), 14, "#d7b6ff")
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(initial)
	return slot

func equipped_card_tooltip(card: Dictionary, slot_title: String) -> String:
	if card.is_empty():
		return slot_title + " : emplacement vide"
	var lines: Array[String] = []
	lines.append(String(card.get("nom", card.get("name", "Équipement"))))
	var card_type: String = String(card.get("type", slot_title))
	if card_type != "":
		lines.append(AshenUi.card_type_label(card_type))
	var bonuses: Array[String] = []
	var attack_bonus: int = int(card.get("bonusAttack", card.get("bonus_attaque", 0)))
	var defense_bonus: int = int(card.get("bonusDefense", card.get("bonus_defense", 0)))
	var initiative_bonus: int = int(card.get("bonusInitiative", card.get("bonus_initiative", 0)))
	var hp_bonus: int = int(card.get("bonusHp", card.get("bonus_pv", 0)))
	if attack_bonus != 0:
		bonuses.append(("+" if attack_bonus > 0 else "") + str(attack_bonus) + " Attaque")
	if defense_bonus != 0:
		bonuses.append(("+" if defense_bonus > 0 else "") + str(defense_bonus) + " Armure")
	if initiative_bonus != 0:
		bonuses.append(("+" if initiative_bonus > 0 else "") + str(initiative_bonus) + " Initiative")
	if hp_bonus != 0:
		bonuses.append(("+" if hp_bonus > 0 else "") + str(hp_bonus) + " PV")
	if not bonuses.is_empty():
		lines.append(", ".join(bonuses))
	var description: String = String(card.get("description", "")).strip_edges()
	if description != "" and bonuses.is_empty():
		lines.append(description)
	var passive: String = String(card.get("passif", "")).strip_edges()
	if passive != "":
		lines.append("Passif : " + passive)
	return "\n".join(lines)

func pile_column(count: int, show_back: bool, card_id: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(px(150), 0)
	box.add_theme_constant_override("separation", px(8))
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(pile_widget(count, show_back, card_id))
	return box

func enemy_card_zones_panel() -> PanelContainer:
	var state: CombatDeckState = RunManager.enemy_deck_state
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(0, px(108))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer: HBoxContainer = HBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_theme_constant_override("separation", px(12))
	panel.add_child(outer)

	var last_enemy_discard: String = ""
	if not state.discard_pile.is_empty():
		last_enemy_discard = String(state.discard_pile[state.discard_pile.size() - 1])
	var enemy_draw_pile: VBoxContainer = enemy_compact_pile(state.draw_pile.size(), true, "")
	outer.add_child(enemy_draw_pile)
	enemy_draw_deck_anchor = enemy_draw_pile
	outer.add_child(combat_enemy_hud())

	var hand_box: VBoxContainer = VBoxContainer.new()
	hand_box.custom_minimum_size = Vector2(px(550), 0)
	hand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_box.add_theme_constant_override("separation", px(4))
	var hand_center: CenterContainer = CenterContainer.new()
	hand_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_box.add_child(hand_center)
	var hidden_cards: HBoxContainer = HBoxContainer.new()
	hidden_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	hidden_cards.add_theme_constant_override("separation", px(8))
	hand_center.add_child(hidden_cards)
	enemy_hand_visual_anchor = hidden_cards
	if state.hand.is_empty():
		for i in range(state.hand_size):
			var empty_slot: Control = empty_pile_card(Vector2(px(96), px(144)))
			empty_slot.modulate.a = 0.28
			hidden_cards.add_child(empty_slot)
	else:
		var animated_start_index: int = max(0, state.hand.size() - RunManager.pending_enemy_draw_animation_count)
		for i in range(state.hand.size()):
			var hidden_card: TextureRect = card_back_rect(Vector2(px(96), px(144)))
			hidden_card.tooltip_text = "Carte ennemie cachée"
			hidden_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if i >= animated_start_index and RunManager.pending_enemy_draw_animation_count > 0:
				hidden_card.modulate.a = 0.0
			enemy_hand_card_nodes.append(hidden_card)
			hidden_cards.add_child(hidden_card)
	outer.add_child(hand_box)

	# The health HUD exists only on the left of the enemy hand. Mirror its width
	# invisibly before the discard: the hand stays centered while both discard
	# piles share the same right-hand column.
	var hand_center_balance: Control = Control.new()
	hand_center_balance.custom_minimum_size = Vector2(px(340), 0)
	hand_center_balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(hand_center_balance)
	var enemy_discard_pile: VBoxContainer = enemy_compact_pile(state.discard_pile.size(), false, last_enemy_discard)
	outer.add_child(enemy_discard_pile)
	enemy_discard_anchor = enemy_discard_pile
	return panel

func enemy_hud_only_panel() -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(0, px(108))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_child(center)
	center.add_child(combat_enemy_hud())
	return panel

func enemy_compact_pile(count: int, show_back: bool, card_id: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(px(150), 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(3))
	var stack: Control = Control.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.custom_minimum_size = Vector2(px(130), px(194))
	stack.clip_contents = false
	var visual_size: Vector2 = Vector2(px(96), px(144))
	var visual: Control
	if show_back and count > 0:
		visual = card_back_rect(visual_size)
	elif not show_back and card_id != "":
		visual = mini_discard_card(card_id, visual_size)
	else:
		visual = empty_pile_card(visual_size)
	visual.position = Vector2(px(17), px(27))
	visual.size = visual_size
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(visual)
	# Enemy discard cards remain purely informational: no zoom and no invisible
	# oversized hover hitbox near the options button in the upper-right corner.
	if not show_back and card_id != "":
		visual.mouse_filter = Control.MOUSE_FILTER_STOP
		visual.tooltip_text = "Voir la défausse ennemie"
		visual.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		visual.gui_input.connect(_on_discard_pile_input.bind(true))
	var count_label: Label = technical_label(str(count), 20, "#d4af37")
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.custom_minimum_size = Vector2(px(42), px(34))
	count_label.position = Vector2(px(8), px(151))
	count_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	count_label.add_theme_constant_override("shadow_offset_x", 1)
	count_label.add_theme_constant_override("shadow_offset_y", 1)
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(count_label)
	box.add_child(stack)
	return box

func pile_widget(count: int, show_back: bool, card_id: String) -> Control:
	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(px(130), px(194))
	stack.clip_contents = false

	var visual_size: Vector2 = Vector2(px(96), px(144))
	var visual: Control
	if show_back and count > 0:
		visual = card_back_rect(visual_size)
	elif card_id != "":
		visual = mini_discard_card(card_id, visual_size)
	else:
		visual = empty_pile_card(visual_size)
	visual.position = Vector2(px(17), px(27))
	visual.size = visual_size
	stack.add_child(visual)
	if not show_back and card_id != "":
		_bind_hover_zoom(visual, 2.0)
		visual.tooltip_text = "Voir la défausse"
		visual.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		visual.gui_input.connect(_on_discard_pile_input.bind(false))

	var count_label: Label = technical_label(str(count), 20, "#d4af37")
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count_label.custom_minimum_size = Vector2(px(42), px(34))
	count_label.position = Vector2(px(8), px(151))
	count_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	count_label.add_theme_constant_override("shadow_offset_x", 2)
	count_label.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(count_label)
	_add_card_shadow(stack)
	return stack

func mini_discard_card(card_id: String, size: Vector2) -> Control:
	var card: Dictionary = GameData.combat_card(card_id)
	var art_path: String = String(card.get("illustration", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		var rect: TextureRect = TextureRect.new()
		rect.texture = load(art_path)
		# Ignore the texture's native minimum before assigning the thumbnail size.
		# Otherwise a 688x1024 card keeps that full size inside the discard slot.
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.custom_minimum_size = size
		rect.size = size
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		AshenUi.apply_card_texture_rounding(rect)
		return rect
	return card_back_rect(size)

func _on_discard_pile_input(event: InputEvent, enemy_pile: bool) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	var cards: Array = []
	var title: String = "Défausse"
	if enemy_pile:
		title = "Défausse ennemie"
		if RunManager.enemy_deck_state != null:
			cards = RunManager.enemy_deck_state.discard_pile.duplicate()
	else:
		cards = RunManager.discard_pile.duplicate()
	_show_discard_modal(cards, title)
	accept_event()

func _show_discard_modal(card_ids: Array, title: String) -> void:
	_close_discard_modal()
	var overlay: ColorRect = ColorRect.new()
	discard_modal = overlay
	overlay.color = Color(0, 0, 0, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 2000
	content.add_child(overlay)

	var modal: PanelContainer = panel_box("#6d5944", "#0b090df5", 14)
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -px(790)
	modal.offset_top = -px(450)
	modal.offset_right = px(790)
	modal.offset_bottom = px(450)
	overlay.add_child(modal)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", px(24))
	margin.add_theme_constant_override("margin_right", px(24))
	margin.add_theme_constant_override("margin_top", px(20))
	margin.add_theme_constant_override("margin_bottom", px(20))
	modal.add_child(margin)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", px(14))
	margin.add_child(layout)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", px(12))
	layout.add_child(header)
	var title_label: Label = plain_label("%s — %s carte%s" % [title, card_ids.size(), "s" if card_ids.size() > 1 else ""], 24, "#f2dfbd")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	header.add_child(AshenUi.close_button(_close_discard_modal))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	layout.add_child(scroll)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 6
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", px(16))
	grid.add_theme_constant_override("v_separation", px(18))
	scroll.add_child(grid)

	if card_ids.is_empty():
		var empty_label: Label = body_label("La défausse est vide.", 16, "#c9b99b")
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(empty_label)
		return
	for index in range(card_ids.size() - 1, -1, -1):
		var card_id: String = String(card_ids[index])
		var card: Dictionary = GameData.combat_card(card_id)
		var card_size: Vector2 = Vector2(px(180), px(273))
		var visual: Control = mini_discard_card(card_id, card_size)
		visual.size = card_size
		visual.mouse_filter = Control.MOUSE_FILTER_STOP
		visual.tooltip_text = "%s\n%s" % [card.get("nom", card_id), card.get("description", "")]
		grid.add_child(visual)

func _close_discard_modal() -> void:
	if discard_modal == null or not is_instance_valid(discard_modal):
		discard_modal = null
		return
	var modal_to_close: Control = discard_modal
	discard_modal = null
	modal_to_close.queue_free()

func empty_pile_card(size: Vector2) -> Control:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = size
	var inside: VBoxContainer = VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(inside)
	inside.add_child(plain_label("VIDE", 12, "#8f8370"))
	_add_card_shadow(panel)
	return panel

func last_discard_id() -> String:
	if RunManager.discard_pile.is_empty():
		return ""
	return String(RunManager.discard_pile[RunManager.discard_pile.size() - 1])

func dungeon_progress_panel() -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(px(360), px(220))
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var stack_host: Control = Control.new()
	stack_host.custom_minimum_size = Vector2(px(360), px(220))
	stack_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack_host)

	var dark_bg: PanelContainer = PanelContainer.new()
	var dark_style: StyleBoxFlat = StyleBoxFlat.new()
	dark_style.bg_color = Color(0.02, 0.015, 0.035, 0.55)
	dark_style.set_corner_radius_all(px(14))
	dark_bg.add_theme_stylebox_override("panel", dark_style)
	dark_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack_host.add_child(dark_bg)

	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(px(360), px(220))
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.offset_top = px(18)
	stack.offset_bottom = px(18)
	stack_host.add_child(stack)

	if ResourceLoader.exists(DUNGEON_PROGRESS_PANEL):
		var bg: TextureRect = TextureRect.new()
		bg.texture = load(DUNGEON_PROGRESS_PANEL)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", px(62))
	margin.add_theme_constant_override("margin_right", px(55))
	margin.add_theme_constant_override("margin_top", px(58))
	margin.add_theme_constant_override("margin_bottom", px(55))
	stack.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", px(4))
	margin.add_child(box)
	var dungeon_name: String = String(RunManager.dungeon.get("nom", "Donjon"))
	var progress_title: Label = plain_label(dungeon_name, 17, "#edf5f7")
	progress_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(progress_title)

	var encounter_scroll: ScrollContainer = ScrollContainer.new()
	encounter_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encounter_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	encounter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	encounter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(encounter_scroll)
	var encounter_list: VBoxContainer = VBoxContainer.new()
	encounter_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encounter_list.alignment = BoxContainer.ALIGNMENT_CENTER
	encounter_list.add_theme_constant_override("separation", px(4))
	encounter_scroll.add_child(encounter_list)
	var current_encounter_line: Label = null
	for i in range(RunManager.encounters.size()):
		var encounter: Dictionary = RunManager.encounters[i] as Dictionary
		var monster: Dictionary = GameData.monster(String(encounter.get("monster_id", "")))
		var encounter_text: String = "%s. %s" % [i + 1, monster.get("nom", "Inconnu")]
		var line_color: String = "#80eaff" if i == RunManager.encounter_index else "#c2cdd0"
		var line: Label = body_label(encounter_text, 11, line_color)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_color_override("font_shadow_color", Color("#071014"))
		line.add_theme_constant_override("shadow_offset_x", 1)
		line.add_theme_constant_override("shadow_offset_y", 1)
		encounter_list.add_child(line)
		if i == RunManager.encounter_index:
			current_encounter_line = line
		var completed_floor: int = i + 1
		if RunManager.scheduled_events.has(completed_floor):
			var event_data: Dictionary = RunManager.scheduled_events[completed_floor] as Dictionary
			var event_id: String = String(event_data.get("id", ""))
			var event_done: bool = event_id in RunManager.completed_event_ids
			var event_active: bool = String(RunManager.current_event.get("id", "")) == event_id
			var event_text: String = "  - %s" % (String(event_data.get("nom", "Evenement")) if event_done or event_active else "Evenement aleatoire")
			var event_line: Label = body_label(event_text, 10, "#80eaff" if event_active else ("#8f8370" if event_done else "#d6b07a"))
			event_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			encounter_list.add_child(event_line)
	if current_encounter_line != null:
		encounter_scroll.call_deferred("ensure_control_visible", current_encounter_line)
	return panel

func play_card_panel(card: Dictionary, index: int) -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	var card_size: Vector2 = Vector2(px(PLAYER_HAND_CARD_WIDTH), px(PLAYER_HAND_CARD_HEIGHT))
	panel.custom_minimum_size = card_size
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var visual: TextureRect
	if _card_has_illustration(card):
		visual = TextureRect.new()
		visual.texture = load(String(card.get("illustration", "")))
		visual.custom_minimum_size = card_size
		visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		AshenUi.apply_card_texture_rounding(visual)
	else:
		visual = card_back_rect(card_size)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(visual)

	var base_cost: int = int(card.get("cost", card.get("cout", 0)))
	var eff_cost: int = RunManager.effective_card_cost(card)
	if eff_cost != base_cost:
		var badge_layer: Control = Control.new()
		badge_layer.name = "ModifiedCostLayer"
		badge_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel.add_child(badge_layer)
		var increased_cost: bool = eff_cost > base_cost
		var accent_color: String = "#8de8ff" if increased_cost else "#8de39d"
		var cost_badge: PanelContainer = PanelContainer.new()
		var badge_style: StyleBoxFlat = StyleBoxFlat.new()
		badge_style.bg_color = Color("#111a2bee" if increased_cost else "#102016ee")
		badge_style.border_color = Color(accent_color)
		badge_style.set_border_width_all(px(1))
		badge_style.corner_radius_top_left = px(16)
		badge_style.corner_radius_top_right = px(16)
		badge_style.corner_radius_bottom_left = px(16)
		badge_style.corner_radius_bottom_right = px(16)
		cost_badge.add_theme_stylebox_override("panel", badge_style)
		cost_badge.name = "ModifiedCostBadge"
		cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_badge.tooltip_text = ("Gel : coût augmenté" if increased_cost else "Coût réduit") + " (%s → %s)" % [base_cost, eff_cost]
		cost_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
		cost_badge.position = Vector2(px(7), px(6))
		cost_badge.size = Vector2(px(32), px(32))
		cost_badge.custom_minimum_size = Vector2(px(32), px(32))
		badge_layer.add_child(cost_badge)
		var cost_label: Label = technical_label(str(eff_cost), 17, accent_color)
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cost_badge.add_child(cost_label)

	var action_help: String = "Clic gauche : jouer · Clic droit : défausser (+%s)" % AshenUi.clean_number(card.get("resourceValue", card.get("valeur_de_ressource", 0)))
	if RunManager.effective_card_cost(card) > RunManager.resources:
		action_help += "\nRessources insuffisantes pour jouer cette carte."
	panel.tooltip_text = action_help
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(_on_hand_card_input.bind(index, panel, card))
	if RunManager.is_tutorial_guidance_active():
		var card_id: String = String(card.get("id", ""))
		var expected_card_id: String = String(RunManager.tutorial_step().get("card_id", ""))
		if expected_card_id != "" and card_id == expected_card_id:
			var highlight: PanelContainer = PanelContainer.new()
			highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
			highlight.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var highlight_style: StyleBoxFlat = StyleBoxFlat.new()
			highlight_style.bg_color = Color("#00000000")
			highlight_style.border_color = Color("#ffd76a")
			highlight_style.set_border_width_all(px(4))
			highlight_style.corner_radius_top_left = px(CARD_CORNER_RADIUS)
			highlight_style.corner_radius_top_right = px(CARD_CORNER_RADIUS)
			highlight_style.corner_radius_bottom_left = px(CARD_CORNER_RADIUS)
			highlight_style.corner_radius_bottom_right = px(CARD_CORNER_RADIUS)
			highlight.add_theme_stylebox_override("panel", highlight_style)
			panel.add_child(highlight)
			_animate_tutorial_highlight(highlight)
		else:
			panel.self_modulate = Color(0.48, 0.48, 0.48, 0.78)
	_bind_hover_zoom(panel, 2.0)
	_add_card_shadow(panel, px(CARD_CORNER_RADIUS))
	return panel

func _on_hand_card_input(event: InputEvent, index: int, panel: Control, card: Dictionary) -> void:
	if not (event is InputEventMouseButton):
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if not mouse_event.pressed:
		return
	if mouse_event.button_index == MOUSE_BUTTON_LEFT:
		if RunManager.effective_card_cost(card) <= RunManager.resources:
			_animate_play_card(index, panel)
		else:
			RunManager.play_card(index)
		accept_event()
	elif mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		RunManager.discard_card(index)
		accept_event()

func _card_has_illustration(card: Dictionary) -> bool:
	var art_path: String = String(card.get("illustration", ""))
	return art_path != "" and ResourceLoader.exists(art_path)

func hero_combat_card() -> Control:
	var art_path: String = String(RunManager.hero.get("illustration", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		var card: Control = AshenUi.render_full_card(RunManager.hero, "#7bd88f")
		card.custom_minimum_size = Vector2(px(HERO_COMBAT_CARD_WIDTH), px(HERO_COMBAT_CARD_HEIGHT))
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bind_hover_zoom(card, 1.4)
		hero_visual_anchor = card
		_add_card_shadow(card, px(CARD_CORNER_RADIUS))
		return card

	var virtual_card: PanelContainer = panel_box("#7bd88f", "#101611", CARD_CORNER_RADIUS)
	virtual_card.custom_minimum_size = Vector2(px(HERO_COMBAT_CARD_WIDTH), px(HERO_COMBAT_CARD_HEIGHT))
	virtual_card.tooltip_text = "Carte virtuelle : illustration indisponible."
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(9))
	virtual_card.add_child(box)
	var type_label: Label = plain_label("HEROS", 11, "#7bd88f")
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(type_label)
	var name_label: Label = plain_label(String(RunManager.hero.get("nom", "Heros")), 16, "#f2dfbd")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var init: int = int(RunManager.hero.get("initiative", 0))
	var stats_label: Label = technical_label("PV %s/%s\nDEF %s  ATQ %s\nINIT %s" % [RunManager.hero_hp, RunManager.hero_max_hp, RunManager.effective_hero_defense(), RunManager.effective_hero_attack(), init], 12, "#e6d8bd")
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stats_label)
	var passive_label: Label = body_label(String(RunManager.hero.get("passif", "")), 10, "#9f927c")
	passive_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(passive_label)
	_bind_hover_zoom(virtual_card, 1.4)
	hero_visual_anchor = virtual_card
	_add_card_shadow(virtual_card, px(CARD_CORNER_RADIUS))
	return virtual_card

func monster_panel(monster: Dictionary) -> PanelContainer:
	var uses_card_ai: bool = RunManager.enemy_uses_card_ai()
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.custom_minimum_size = Vector2(px(580), px(245 if uses_card_ai else 350))
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", px(8))
	panel.add_child(box)
	box.add_child(monster_portrait(monster, 278 if uses_card_ai else 309))

	if not uses_card_ai and not RunManager.enemy_intent.is_empty():
		var type = String(RunManager.enemy_intent.get("type", ""))
		var raw_value: int = int(RunManager.enemy_intent.get("valeur", 0))
		var val: String = str(RunManager.effective_enemy_attack(raw_value) if type == "attaque" else raw_value)
		var intent_str = "Intention : "
		if type == "attaque":
			intent_str += "Attaque " + val
			var applied_status: String = String(RunManager.enemy_intent.get("statut", ""))
			if applied_status != "":
				intent_str += " + " + applied_status + " " + str(int(RunManager.enemy_intent.get("valeur_statut", 1)))
		elif type == "defense":
			intent_str += "Defense " + val
		elif type == "buff":
			intent_str += "Buff " + String(RunManager.enemy_intent.get("statut", "")) + " " + val
		var intent_label: Label = technical_label(intent_str, 14, "#ff9999" if type == "attaque" else "#99ccff")
		intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(intent_label)
	return panel

func monster_portrait(monster: Dictionary, portrait_height: int = 309) -> Control:
	var frame_height: int = px(portrait_height)
	var frame_width: int = px(int(round(float(portrait_height) * 1024.0 / 576.0)))
	var frame_size: Vector2 = Vector2(frame_width, frame_height)
	var stack: Control = Control.new()
	stack.custom_minimum_size = frame_size
	stack.size = frame_size
	stack.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bind_hover_zoom(stack, 1.28)

	var art_path: String = String(monster.get("illustration", ""))
	if art_path == "" or not ResourceLoader.exists(art_path):
		var fallback: PanelContainer = avatar_box("MONSTRE", "#4a1519", "#ff6b6b")
		fallback.custom_minimum_size = frame_size
		fallback.size = frame_size
		stack.add_child(fallback)
	else:
		var art: TextureRect = TextureRect.new()
		art.texture = load(art_path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(art)
	_add_card_shadow(stack, px(CARD_CORNER_RADIUS))
	return stack

func avatar_box(text: String, bg: String, accent: String) -> PanelContainer:
	var panel: PanelContainer = panel_box(accent, bg)
	panel.custom_minimum_size = Vector2(px(120), px(120))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	box.add_child(plain_label(text, 12, accent))
	return panel

func resource_panel() -> PanelContainer:
	var panel: PanelContainer = panel_box("#79c0ff", "#10151b")
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", px(6))
	panel.add_child(box)
	box.add_child(plain_label("Ressources", 16, "#79c0ff"))
	box.add_child(technical_label(str(RunManager.resources), 32, "#f2dfbd"))
	box.add_child(body_label("Defausser une carte ajoute sa valeur de ressource.", 11, "#9f927c"))
	return panel

func log_panel() -> PanelContainer:
	var panel: PanelContainer = panel_box("#00000000", "#00000000", 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.custom_minimum_size = Vector2(px(360), px(295))

	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(px(360), px(295))
	panel.add_child(stack)

	if ResourceLoader.exists(DUNGEON_LOG_BG):
		var bg: TextureRect = TextureRect.new()
		bg.texture = load(DUNGEON_LOG_BG)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.offset_left = px(76)
		bg.offset_top = px(72)
		bg.offset_right = -px(75)
		bg.offset_bottom = -px(76)
		stack.add_child(bg)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.97, 0.78, 0.42, 0.13)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = px(76)
	shade.offset_top = px(72)
	shade.offset_right = -px(75)
	shade.offset_bottom = -px(76)
	stack.add_child(shade)

	if ResourceLoader.exists(DUNGEON_LOG_FRAME):
		var frame: TextureRect = TextureRect.new()
		frame.texture = load(DUNGEON_LOG_FRAME)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(frame)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", px(88))
	margin.add_theme_constant_override("margin_right", px(87))
	margin.add_theme_constant_override("margin_top", px(86))
	margin.add_theme_constant_override("margin_bottom", px(88))
	stack.add_child(margin)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", px(5))
	margin.add_child(box)
	var log_title: Label = plain_label("Journal", 18, "#352313")
	log_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(log_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var log_box: VBoxContainer = VBoxContainer.new()
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.add_theme_constant_override("separation", px(5))
	scroll.add_child(log_box)
	for line in RunManager.log_lines:
		log_box.add_child(body_label("- " + String(line), 12, "#422b18"))
	scroll.set_deferred("scroll_vertical", 1000000)
	return panel

func status_icon_row(statuses: Array, accent: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", px(7))
	for item in statuses:
		if item is StatusEffect:
			row.add_child(status_icon(item as StatusEffect, accent))
	return row

func status_icon_grid(statuses: Array, accent: String, icon_size: int = COMBAT_STATUS_ICON_SIZE) -> ScrollContainer:
	var valid_statuses: Array[StatusEffect] = []
	for item in statuses:
		if item is StatusEffect:
			valid_statuses.append(item as StatusEffect)
	var gap: int = px(5)
	var tray_width: int = px(COMBAT_STATUS_COLUMNS * icon_size) + gap * (COMBAT_STATUS_COLUMNS - 1) + px(16)
	# Keep the combat layout stable: additional status rows scroll inside this
	# single-row tray instead of increasing the HUD height.
	var tray_height: int = px(icon_size)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(tray_width, tray_height)
	scroll.size = Vector2(tray_width, tray_height)
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scroll.clip_contents = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var grid: GridContainer = GridContainer.new()
	grid.columns = COMBAT_STATUS_COLUMNS
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	scroll.add_child(grid)
	for effect in valid_statuses:
		grid.add_child(status_icon(effect, accent, icon_size))
	return scroll

func status_icon(effect: StatusEffect, accent: String, icon_size: int = 56) -> Control:
	var stack: Control = Control.new()
	stack.custom_minimum_size = Vector2(px(icon_size), px(icon_size))
	stack.tooltip_text = effect.tooltip_text()
	stack.mouse_filter = Control.MOUSE_FILTER_STOP

	if effect.icon_path != "" and effect.icon_region.size != Vector2.ZERO and ResourceLoader.exists(effect.icon_path):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = load(effect.icon_path) as Texture2D
		atlas.region = effect.icon_region
		atlas.filter_clip = true
		var icon: TextureRect = TextureRect.new()
		icon.texture = atlas
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = px(2)
		icon.offset_top = px(2)
		icon.offset_right = -px(2)
		icon.offset_bottom = -px(2)
		stack.add_child(icon)
	else:
		var fallback: PanelContainer = panel_box(accent, "#151116ee", 26)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var initial: Label = plain_label(effect.display_name.left(1), 20, "#f2dfbd")
		initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fallback.add_child(initial)
		stack.add_child(fallback)

	if effect.value != 0:
		var value_label: Label = technical_label(str(effect.value), 9 if icon_size <= 40 else 11, "#fff0c8")
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value_label.custom_minimum_size = Vector2(px(17), px(15))
		value_label.position = Vector2(px(icon_size - 17), px(icon_size - 15))
		value_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		value_label.add_theme_constant_override("shadow_offset_x", 1)
		value_label.add_theme_constant_override("shadow_offset_y", 1)
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(value_label)

	if effect.remaining_turns > 0:
		var duration_label: Label = technical_label(str(effect.remaining_turns), 8 if icon_size <= 40 else 9, "#d6c6a8")
		duration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		duration_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		duration_label.custom_minimum_size = Vector2(px(18), px(16))
		duration_label.position = Vector2(px(2), px(2))
		duration_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		duration_label.add_theme_constant_override("shadow_offset_x", 1)
		duration_label.add_theme_constant_override("shadow_offset_y", 1)
		duration_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(duration_label)
	return stack

func _show_dungeon_event() -> void:
	if RunManager.current_event.is_empty():
		return
	reward_locked = true
	var custom_music = String(RunManager.dungeon.get("music", ""))
	AudioManager.play_dungeon_combat(false, custom_music, false)
	clear_content(false, false)
	var event_art: String = String(RunManager.current_event.get("illustration", ""))
	var dungeon_art: String = String(RunManager.dungeon.get("illustration", ""))
	var background_art: String = event_art if ResourceLoader.exists(event_art) else dungeon_art
	add_screen_background(background_art if ResourceLoader.exists(background_art) else combat_background_path(), Color("#08070a"))
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_child(shade)

	var event_id: String = String(RunManager.current_event.get("id", ""))
	var box: VBoxContainer = centered_box()
	var event_size: Vector2 = Vector2(px(1120 if event_id == "merchant" else 780), px(560 if event_id == "merchant" else 400))
	box.custom_minimum_size = event_size
	box.offset_left = -event_size.x / 2.0
	box.offset_right = event_size.x / 2.0
	box.offset_top = -event_size.y / 2.0
	box.offset_bottom = event_size.y / 2.0
	box.add_theme_constant_override("separation", px(18))
	content.add_child(box)

	var title: Label = plain_label(String(RunManager.current_event.get("nom", "Evenement aleatoire")), 34, "#f2dfbd")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var probability: Label = technical_label("Chance d'apparition : %s %%" % int(RunManager.current_event.get("probability", 0)), 13, "#b59a72")
	probability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(probability)
	var description: Label = body_label(String(RunManager.current_event.get("description", "")), 17, "#d8c7a8")
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)

	if event_id == "campfire":
		var camp_panel: PanelContainer = panel_box("#c47a42", "#17100ddd")
		camp_panel.custom_minimum_size = Vector2(0, px(120))
		var camp_text: Label = body_label("La chaleur rend %s PV.\nSante : %s / %s" % [RunManager.campfire_healed, RunManager.hero_hp, RunManager.hero_max_hp], 21, "#efc58f")
		camp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		camp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		camp_panel.add_child(camp_text)
		box.add_child(camp_panel)
	elif event_id == "merchant":
		var balance: Label = technical_label("Bourse disponible : %s Oboles" % RunManager.merchant_available_oboles(), 18, "#d6b07a")
		balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(balance)
		var offers: HBoxContainer = HBoxContainer.new()
		offers.alignment = BoxContainer.ALIGNMENT_CENTER
		offers.add_theme_constant_override("separation", px(18))
		box.add_child(offers)
		for offer_value in RunManager.merchant_inventory:
			offers.add_child(_merchant_offer_panel(offer_value as Dictionary))

	var combat_event: bool = event_id in ["ambush", "eclipse_herald"]
	var continue_button: Button = ui_button("Affronter" if combat_event else "Continuer", RunManager.continue_current_dungeon_event)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
	AshenUi.add_currency_overlay(content, SaveManager.data.get("vestiges", 0), SaveManager.token_label())

func _merchant_offer_panel(offer: Dictionary) -> PanelContainer:
	var card_id: String = String(offer.get("card_id", ""))
	var card: Dictionary = GameData.card(card_id)
	var panel: PanelContainer = panel_box("#7c6042", "#151116ee")
	panel.custom_minimum_size = Vector2(px(330), px(230))
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", px(16))
	margin.add_theme_constant_override("margin_right", px(16))
	margin.add_theme_constant_override("margin_top", px(14))
	margin.add_theme_constant_override("margin_bottom", px(14))
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(10))
	margin.add_child(box)
	var name_label: Label = plain_label(String(card.get("nom", "Objet inconnu")), 20, "#f2dfbd")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var type_label: Label = technical_label("%s - %s" % [card.get("type", "Objet"), String(card.get("rarity", "common")).to_upper()], 12, "#a99575")
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(type_label)
	var description: Label = body_label(String(card.get("description", "")), 15, "#d8c7a8")
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(description)
	var bought: bool = bool(offer.get("bought", false))
	var cost: int = int(offer.get("cost", 0))
	var button: Button = ui_button("Achete" if bought else "%s Oboles" % cost, RunManager.purchase_merchant_item.bind(card_id))
	button.disabled = bought or RunManager.merchant_available_oboles() < cost
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(button)
	return panel

func _show_encounter_reward() -> void:
	reward_locked = true
	# The reward screen is full-bleed: its own currency overlay replaces the
	# global title/status header and the background reaches every viewport edge.
	clear_content(false, false)
	add_screen_background(combat_background_path(), Color("#08070a"))
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.54)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_child(shade)

	var box: VBoxContainer = centered_box()
	content.add_child(box)
	var encounter: Dictionary = RunManager.active_encounter
	var monster: Dictionary = RunManager.enemy
	var title_label: Label = plain_label("Evenement termine" if RunManager.current_encounter_is_event else "Rencontre terminée", 30, "#f2dfbd")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	var subtitle: Label = body_label(String(monster.get("nom", "Adversaire vaincu")), 16, "#c9b99b")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)

	var base_reward: int = int(encounter.get("reward", 0))
	var reward_panel: PanelContainer = panel_box("#8a6a3c", "#151116dd")
	reward_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reward_box: VBoxContainer = VBoxContainer.new()
	reward_box.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_box.add_theme_constant_override("separation", px(8))
	reward_panel.add_child(reward_box)
	if RunManager.current_encounter_reward == base_reward:
		reward_box.add_child(body_label("Recompense de la rencontre", 15, "#c9b99b"))
	else:
		reward_box.add_child(body_label("Recompense (%s de base)" % base_reward, 15, "#c9b99b"))
	var encounter_rewards: HBoxContainer = HBoxContainer.new()
	encounter_rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	encounter_rewards.add_theme_constant_override("separation", px(28))
	reward_box.add_child(encounter_rewards)
	var reward_label: HBoxContainer = AshenUi.vestiges_label(RunManager.current_encounter_reward, 22, "#d4af37", 48)
	reward_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	encounter_rewards.add_child(reward_label)
	var obole_label: HBoxContainer = AshenUi.obole_label("+%s" % RunManager.current_encounter_oboles, 21, "#d6b07a", 48)
	obole_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	encounter_rewards.add_child(obole_label)
	if RunManager.current_encounter_token_reward > 0:
		var token_label: HBoxContainer = AshenUi.dungeon_token_label("+%s" % RunManager.current_encounter_token_reward, 20, "#d4af37", 46)
		token_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		encounter_rewards.add_child(token_label)
	reward_box.add_child(body_label("Total du donjon : %s Vestiges · %s Oboles" % [RunManager.vestiges_earned, RunManager.oboles_earned], 15, "#c9b99b"))
	box.add_child(reward_panel)

	var completed_floors: int = RunManager.encounter_index if RunManager.current_encounter_is_event else RunManager.encounter_index + 1
	var progress_label: Label = body_label("Progression: %s / %s rencontre terminées" % [completed_floors, RunManager.encounters.size()], 15, "#c9b99b")
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(progress_label)

	var continue_button: Button = ui_button("Continuer", RunManager.continue_after_reward)
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(continue_button)
	AshenUi.add_currency_overlay(content, SaveManager.data.get("vestiges", 0), SaveManager.token_label())

func _show_run_end(victory: bool) -> void:
	if RunManager.end_reason == "tutorial_skipped":
		_show_dungeon_select()
		return
	reward_locked = false
	if victory:
		AudioManager.play_victory()
	else:
		AudioManager.play_defeat()
	clear_content()
	_set_shell_chrome(false)
	_set_shell_margin(false)
	add_screen_background(VICTORY_BG if victory else DEFEAT_BG, Color("#09070a"))
	var box: VBoxContainer = centered_box()
	var result_size: Vector2 = Vector2(px(760), px(440))
	box.custom_minimum_size = result_size
	box.offset_left = -result_size.x / 2.0
	box.offset_right = result_size.x / 2.0
	box.offset_top = -result_size.y / 2.0
	box.offset_bottom = result_size.y / 2.0
	box.add_theme_constant_override("separation", px(20))
	content.add_child(box)
	var title: String = "Tutoriel termine" if victory and RunManager.is_tutorial_run() else ("Donjon termine" if victory else ("Retraite" if RunManager.end_reason == "abandon" else "Defaite"))
	
	var lbl_title = plain_label(title, 30, "#f2dfbd")
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl_title)
	
	var summary_panel: PanelContainer = panel_box("#8a6a3c", "#151116dd")
	summary_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_panel.custom_minimum_size = Vector2(0, px(118))
	var summary: VBoxContainer = VBoxContainer.new()
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.add_theme_constant_override("separation", px(12))
	summary_panel.add_child(summary)

	var floors_text: String = "Apprentissage termine" if RunManager.is_tutorial_run() else "Rencontres terminées: %s / %s" % [RunManager.encounter_index, RunManager.encounters.size()]
	var lbl_etages = body_label(floors_text, 16, "#c9b99b")
	lbl_etages.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_child(lbl_etages)
	
	var rewards: HBoxContainer = HBoxContainer.new()
	rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	rewards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rewards.add_theme_constant_override("separation", px(48))
	summary.add_child(rewards)

	if not RunManager.is_tutorial_run():
		var pnl_vestiges = AshenUi.vestiges_label(RunManager.vestiges_earned, 20, "#d4af37", 44)
		pnl_vestiges.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rewards.add_child(pnl_vestiges)
	var total_token_reward: int = RunManager.tier_token_reward + RunManager.event_tokens_earned
	if total_token_reward > 0:
		var token_row: HBoxContainer = AshenUi.dungeon_token_label("+%s" % total_token_reward, 17, "#d4af37", 38)
		token_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rewards.add_child(token_row)
	if RunManager.tier_booster_reward > 0:
		var booster_label: Label = technical_label("+%s Booster%s" % [RunManager.tier_booster_reward, "s" if RunManager.tier_booster_reward > 1 else ""], 18, "#d4af37")
		booster_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rewards.add_child(booster_label)
	if RunManager.oboles_earned > 0:
		var obole_row: HBoxContainer = AshenUi.obole_label("+%s" % RunManager.oboles_earned, 19, "#d6b07a", 44)
		obole_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rewards.add_child(obole_row)
	box.add_child(summary_panel)
	
	var reward_explanation: String = "Le palier 1 est maintenant accessible. Le tutoriel n'accorde aucune recompense." if RunManager.is_tutorial_run() else ("Palier termine pour la premiere fois : 1 jeton et %s Booster%s." % [RunManager.tier_booster_reward, "s" if RunManager.tier_booster_reward > 1 else ""] if RunManager.tier_booster_reward > 0 else "Chaque victoire de rencontre rapporte des Oboles. Les jetons et Boosters recompensent le premier achevement d'un palier.")
	var lbl_desc = body_label(reward_explanation, 14, "#c9b99b")
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl_desc)
	
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", px(18))
	box.add_child(actions)
	var retry_button: Button = AshenUi.main_button("Rejouer", _try_start_run, 220, 80, 17)
	retry_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	actions.add_child(retry_button)
	var dungeon_button: Button = AshenUi.main_button("Donjons", _show_dungeon_select, 220, 80, 17)
	dungeon_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	actions.add_child(dungeon_button)
	var menu_button: Button = AshenUi.main_button("Menu", _show_main_menu, 220, 80, 17)
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	actions.add_child(menu_button)
	AshenUi.add_currency_overlay(content, SaveManager.data.get("vestiges", 0), SaveManager.token_label())

func _add_tutorial_overlay(board: Control) -> void:
	var step: Dictionary = RunManager.tutorial_step()
	if step.is_empty():
		return
	var panel: PanelContainer = panel_box("#d4af37", "#100d10f2", 10)
	panel.name = "TutorialOverlay"
	panel.z_index = 1600
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = px(12)
	panel.offset_right = px(550)
	panel.offset_top = px(78)
	panel.offset_bottom = px(205)
	board.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", px(20))
	margin.add_theme_constant_override("margin_right", px(20))
	margin.add_theme_constant_override("margin_top", px(12))
	margin.add_theme_constant_override("margin_bottom", px(12))
	panel.add_child(margin)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", px(18))
	margin.add_child(row)
	var copy: VBoxContainer = VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", px(6))
	row.add_child(copy)
	copy.add_child(plain_label(String(step.get("title", "TUTORIEL")), 17, "#ffd76a"))
	var instruction: Label = body_label(String(step.get("text", "")), 15, "#f2dfbd")
	instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(instruction)
	var skip_button: Button = small_button("Passer", _confirm_skip_tutorial)
	skip_button.custom_minimum_size = Vector2(px(110), px(46))
	skip_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(skip_button)

func _confirm_skip_tutorial() -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Passer le tutoriel"
	dialog.dialog_text = "Quitter le tutoriel et debloquer le palier 1 ?"
	dialog.confirmed.connect(RunManager.skip_tutorial)
	dialog.get_ok_button().text = "Passer"
	dialog.get_cancel_button().text = "Continuer"
	AshenUi.apply_button_style(dialog.get_ok_button(), 12)
	AshenUi.apply_button_style(dialog.get_cancel_button(), 12)
	add_child(dialog)
	dialog.popup_centered(Vector2(px(520), px(180)))

func show_abandon_confirmation() -> void:
	var dialog: ConfirmationDialog = ConfirmationDialog.new()
	dialog.title = "Quitter le donjon"
	dialog.dialog_text = "Abandonner ce donjon ? Tu conserveras uniquement les recompenses des etages deja termines."
	dialog.confirmed.connect(confirm_abandon_dungeon)
	add_child(dialog)
	dialog.get_ok_button().text = "Abandonner"
	dialog.get_cancel_button().text = "Continuer"
	AshenUi.apply_button_style(dialog.get_ok_button(), 12)
	AshenUi.apply_button_style(dialog.get_cancel_button(), 12)
	dialog.popup_centered(Vector2(px(520), px(180)))

func confirm_abandon_dungeon() -> void:
	RunManager.abandon_dungeon()

func centered_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	var box_size: Vector2 = Vector2(px(760), px(360))
	box.custom_minimum_size = box_size
	box.offset_left = -box_size.x / 2.0
	box.offset_right = box_size.x / 2.0
	box.offset_top = -box_size.y / 2.0
	box.offset_bottom = box_size.y / 2.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(12))
	return box

func combat_background_path() -> String:
	if RunManager.combat_board_path != "" and ResourceLoader.exists(RunManager.combat_board_path):
		return RunManager.combat_board_path
	return DUNGEON_BG

func add_screen_background(path: String, fallback: Color) -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = fallback
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(bg)
	if ResourceLoader.exists(path):
		var texture_rect: TextureRect = TextureRect.new()
		texture_rect.texture = load(path)
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		content.add_child(texture_rect)
	
	var ambient_effects: Control = Control.new()
	ambient_effects.name = "AmbientEffects"
	ambient_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambient_effects.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(ambient_effects)

func card_back_rect(size: Vector2) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.custom_minimum_size = size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	AshenUi.apply_card_texture_rounding(rect)
	if ResourceLoader.exists(CARD_BACK):
		rect.texture = load(CARD_BACK)
	return rect

func _add_card_shadow(parent: Control, corner_radius: int = 16) -> void:
	var shadow: PanelContainer = PanelContainer.new()
	shadow.name = "CardShadow"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = px(12)
	style.shadow_offset = Vector2(0, px(6))
	style.corner_radius_top_left = corner_radius
	style.corner_radius_top_right = corner_radius
	style.corner_radius_bottom_left = corner_radius
	style.corner_radius_bottom_right = corner_radius
	shadow.add_theme_stylebox_override("panel", style)
	shadow.show_behind_parent = true
	parent.add_child(shadow)
	parent.move_child(shadow, 0)

func _bind_hover_zoom(element: Control, zoom_scale: float) -> void:
	if element.has_meta("hover_zoom_bound"):
		return
	element.set_meta("hover_zoom_bound", true)
	element.mouse_filter = Control.MOUSE_FILTER_STOP
	element.resized.connect(_center_hover_pivot.bind(element))
	element.mouse_entered.connect(AudioManager.play_card_hover)
	element.mouse_entered.connect(_start_hover_zoom.bind(element, zoom_scale))
	element.mouse_exited.connect(_stop_hover_zoom.bind(element))
	element.call_deferred("set_pivot_offset", element.size / 2.0)

func _center_hover_pivot(element: Control) -> void:
	if is_instance_valid(element):
		element.pivot_offset = element.size / 2.0

func _start_hover_zoom(element: Control, zoom_scale: float) -> void:
	if not is_instance_valid(element):
		return
	_kill_hover_tween(element)
	_center_hover_pivot(element)
	if not element.has_meta("hover_original_scale"):
		element.set_meta("hover_original_scale", element.scale)
		element.set_meta("hover_original_position", element.position)
		element.set_meta("hover_original_z_index", element.z_index)
		element.set_meta("hover_original_z_relative", element.z_as_relative)
	element.z_as_relative = false
	element.z_index = 900
	var original_scale: Vector2 = element.get_meta("hover_original_scale", Vector2.ONE)
	var original_position: Vector2 = element.get_meta("hover_original_position", element.position)
	var viewport_shift: Vector2 = _hover_viewport_shift(element, zoom_scale)
	var tween: Tween = create_tween()
	element.set_meta("hover_zoom_tween", tween)
	tween.tween_property(element, "scale", original_scale * zoom_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(element, "position", original_position + viewport_shift, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var shadow_node: Node = element.get_node_or_null("CardShadow")
	if shadow_node != null:
		var style: StyleBox = shadow_node.get_theme_stylebox("panel")
		if style is StyleBoxFlat:
			tween.parallel().tween_property(style, "shadow_color", Color(0.55, 0.9, 1.0, 0.25), 0.14)
			tween.parallel().tween_property(style, "shadow_size", px(24), 0.14)

	var empty_label: Node = element.find_child("EmptyLabel", true, false)
	if empty_label != null:
		tween.parallel().tween_property(empty_label, "modulate:a", 1.0, 0.14)

func _hover_viewport_shift(element: Control, zoom_scale: float) -> Vector2:
	var visible_rect: Rect2 = get_viewport().get_visible_rect()
	var safe_margin: float = float(px(12))
	var global_rect: Rect2 = element.get_global_rect()
	var scaled_size: Vector2 = global_rect.size * zoom_scale
	var scaled_rect: Rect2 = Rect2(global_rect.get_center() - scaled_size / 2.0, scaled_size)
	var shift: Vector2 = Vector2.ZERO
	var safe_left: float = visible_rect.position.x + safe_margin
	var safe_top: float = visible_rect.position.y + safe_margin
	var safe_right: float = visible_rect.end.x - safe_margin
	var safe_bottom: float = visible_rect.end.y - safe_margin
	if scaled_rect.position.x < safe_left:
		shift.x += safe_left - scaled_rect.position.x
	elif scaled_rect.end.x > safe_right:
		shift.x -= scaled_rect.end.x - safe_right
	if scaled_rect.position.y < safe_top:
		shift.y += safe_top - scaled_rect.position.y
	elif scaled_rect.end.y > safe_bottom:
		shift.y -= scaled_rect.end.y - safe_bottom
	return shift

func _stop_hover_zoom(element: Control) -> void:
	if not is_instance_valid(element) or not element.has_meta("hover_original_scale"):
		return
	_kill_hover_tween(element)
	var original_scale: Vector2 = element.get_meta("hover_original_scale", Vector2.ONE)
	var original_position: Vector2 = element.get_meta("hover_original_position", element.position)
	var tween: Tween = create_tween()
	element.set_meta("hover_zoom_tween", tween)
	tween.tween_property(element, "scale", original_scale, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(element, "position", original_position, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var shadow_node: Node = element.get_node_or_null("CardShadow")
	if shadow_node != null:
		var style: StyleBox = shadow_node.get_theme_stylebox("panel")
		if style is StyleBoxFlat:
			tween.parallel().tween_property(style, "shadow_color", Color(0, 0, 0, 0.45), 0.10)
			tween.parallel().tween_property(style, "shadow_size", px(12), 0.10)

	var empty_label: Node = element.find_child("EmptyLabel", true, false)
	if empty_label != null:
		tween.parallel().tween_property(empty_label, "modulate:a", 0.0, 0.10)
	tween.tween_callback(_restore_hover_drawing_order.bind(element))

func _kill_hover_tween(element: Control) -> void:
	if not element.has_meta("hover_zoom_tween"):
		return
	var previous_tween: Variant = element.get_meta("hover_zoom_tween")
	if previous_tween is Tween and (previous_tween as Tween).is_valid():
		(previous_tween as Tween).kill()

func _restore_hover_drawing_order(element: Control) -> void:
	if not is_instance_valid(element):
		return
	element.z_index = int(element.get_meta("hover_original_z_index", 0))
	element.z_as_relative = bool(element.get_meta("hover_original_z_relative", true))
	element.remove_meta("hover_original_scale")
	element.remove_meta("hover_original_position")
	element.remove_meta("hover_original_z_index")
	element.remove_meta("hover_original_z_relative")
	element.remove_meta("hover_zoom_tween")

func plain_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", AshenUi.title_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

func body_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", AshenUi.body_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

func technical_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", AshenUi.technical_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

func ui_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(px(140), px(42))
	AshenUi.apply_button_style(button, 12)
	button.button_down.connect(AudioManager.play_button_click)
	button.pressed.connect(AudioManager.play_button_click)
	button.pressed.connect(callback)
	button.mouse_entered.connect(AudioManager.play_button_hover)
	return button

func small_button(text: String, callback: Callable) -> Button:
	var button: Button = ui_button(text, callback)
	button.custom_minimum_size = Vector2(px(70), px(34))
	AshenUi.apply_button_style(button, 10)
	return button

func panel_box(accent: String, fill: String, radius: int = 6) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.border_color = Color(accent)
	var border_width: int = 0 if Color(accent).a <= 0.01 else 1
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = px(radius)
	style.corner_radius_top_right = px(radius)
	style.corner_radius_bottom_left = px(radius)
	style.corner_radius_bottom_right = px(radius)
	style.set_content_margin(SIDE_LEFT, px(10))
	style.set_content_margin(SIDE_RIGHT, px(10))
	style.set_content_margin(SIDE_TOP, px(10))
	style.set_content_margin(SIDE_BOTTOM, px(10))
	panel.add_theme_stylebox_override("panel", style)
	return panel

func rarity_color(rarity: String) -> String:
	return AshenUi.rarity_color(rarity)

func _card_targets_enemy(card: Dictionary) -> bool:
	for effect in card.get("effets", []):
		if String((effect as Dictionary).get("cible", "")) == "ennemi":
			return true
	for effect in card.get("effects", []):
		if String((effect as Dictionary).get("cible", "")) == "ennemi":
			return true
	return false

func _animate_combat_strike(_from: Vector2, _to: Vector2, _color: Color) -> void:
	# Le VFX propre a l'attaque (griffes, magie, etc.) est emis par RunManager.
	# Cette courte attente conserve le rythme sans superposer un impact circulaire.
	await get_tree().create_timer(0.28).timeout

func _animate_play_card(index: int, panel_node: Control) -> void:
	if index < 0 or index >= RunManager.hand.size():
		return
	var card_id: String = String(RunManager.hand[index])
	var card: Dictionary = GameData.card(card_id)
	
	var blocker = ColorRect.new()
	blocker.color = Color(0,0,0,0)
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(blocker)
	
	var source_rect: Rect2 = panel_node.get_global_rect()
	var dup: Control = panel_node.duplicate(8)
	content.add_child(dup)
	dup.set_anchors_preset(Control.PRESET_TOP_LEFT)
	dup.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dup.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dup.custom_minimum_size = source_rect.size
	dup.size = source_rect.size
	dup.pivot_offset = source_rect.size / 2.0
	dup.global_position = source_rect.position
	panel_node.modulate.a = 0.0
	
	var tween = create_tween()
	var center_pos: Vector2 = content.get_global_rect().get_center() - source_rect.size / 2.0
	tween.tween_property(dup, "global_position", center_pos, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(dup, "scale", Vector2(1.2, 1.2), 0.25)
	
	tween.tween_interval(0.35)
	
	var target_anchor: Control = monster_visual_anchor if _card_targets_enemy(card) else hero_visual_anchor
	var dest_center: Vector2 = content.get_global_rect().get_center()
	if target_anchor != null:
		dest_center = target_anchor.get_global_rect().get_center()
	var dest_pos: Vector2 = dest_center - source_rect.size / 2.0
		
	tween.tween_property(dup, "global_position", dest_pos, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(dup, "scale", Vector2(0.5, 0.5), 0.25)
	tween.parallel().tween_property(dup, "modulate:a", 0.0, 0.25)
	
	tween.tween_callback(func():
		dup.queue_free()
		blocker.queue_free()
		RunManager.play_card(index)
	)

func _animate_enemy_turn(end_button: TextureButton = null) -> void:
	var blocker = ColorRect.new()
	blocker.color = Color(0,0,0,0)
	blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.add_child(blocker)

	var hero_attack_damage: int = RunManager.preview_hero_attack_damage()
	var hero_will_defeat_enemy: bool = hero_attack_damage > 0 and RunManager.enemy_hp - hero_attack_damage <= 0
	if hero_attack_damage > 0 and hero_visual_anchor != null and monster_visual_anchor != null:
		await _animate_combat_strike(
			hero_visual_anchor.get_global_rect().get_center(),
			monster_visual_anchor.get_global_rect().get_center(),
			Color("#d4af37")
		)
	if RunManager.enemy_uses_card_ai():
		var turn_start: Dictionary = RunManager.begin_animated_enemy_card_turn()
		if not bool(turn_start.get("active", false)):
			if end_button != null and is_instance_valid(end_button):
				var anim = create_tween()
				anim.tween_property(end_button, "rotation", end_button.rotation + PI, 0.32).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
				await anim.finished
			if is_instance_valid(blocker):
				_remove_combat_blocker(blocker)
			return
		var drawn: int = int(turn_start.get("drawn", 0))
		if drawn > 0:
			await _animate_enemy_turn_draw_cards(drawn)
		if bool(turn_start.get("blocked", false)):
			await get_tree().create_timer(0.45).timeout
		else:
			while true:
				var plan: Dictionary = RunManager.preview_animated_enemy_card_action()
				if plan.is_empty():
					break
				var event: Dictionary = await _animate_enemy_card_play(plan)
				if event.is_empty():
					break
				await get_tree().create_timer(0.18).timeout
		if end_button != null and is_instance_valid(end_button):
			var anim = create_tween()
			anim.tween_property(end_button, "rotation", end_button.rotation + PI, 0.32).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
			await anim.finished
		if is_instance_valid(blocker):
			_remove_combat_blocker(blocker)
		RunManager.finish_animated_enemy_card_turn()
		return

	var type = String(RunManager.enemy_intent.get("type", ""))
	var enemy_attack_blocked: bool = RunManager.is_enemy_attack_prevented()

	if type == "attaque" and not enemy_attack_blocked and not hero_will_defeat_enemy:
		if monster_visual_anchor != null and hero_visual_anchor != null:
			var taken: int = RunManager.preview_enemy_attack_damage()
			if taken > 0:
				await _animate_combat_strike(
					monster_visual_anchor.get_global_rect().get_center(),
					hero_visual_anchor.get_global_rect().get_center(),
					Color("#ff5555")
				)
		var tween = create_tween()
		var orig_pos = content.position
		for i in range(3):
			tween.tween_property(content, "position", orig_pos + Vector2(randf_range(-5, 5), randf_range(-5, 5)), 0.04)
			tween.tween_property(content, "position", orig_pos, 0.05)
		await tween.finished

	if end_button != null and is_instance_valid(end_button):
		var anim = create_tween()
		anim.tween_property(end_button, "rotation", end_button.rotation + PI, 0.32).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		await anim.finished
	if is_instance_valid(blocker):
		_remove_combat_blocker(blocker)
	RunManager.resolve_prepared_end_turn()

func _animate_enemy_turn_draw_cards(draw_count: int) -> void:
	if draw_count <= 0:
		return
	var source_center: Vector2 = content.get_global_rect().get_center()
	if enemy_draw_deck_anchor != null:
		source_center = enemy_draw_deck_anchor.get_global_rect().get_center()
	var target_center: Vector2 = content.get_global_rect().get_center()
	if enemy_hand_visual_anchor != null:
		target_center = enemy_hand_visual_anchor.get_global_rect().get_center()
	AudioManager.play_card_draw()
	for i in range(draw_count):
		var ghost: TextureRect = card_back_rect(Vector2(px(96), px(144)))
		ghost.size = Vector2(px(96), px(144))
		ghost.z_index = 145
		ghost.global_position = source_center - ghost.size / 2.0
		content.add_child(ghost)
		var tween: Tween = create_tween()
		tween.tween_property(ghost, "global_position", target_center - ghost.size / 2.0 + Vector2(px(i * 6), 0), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(ghost, "scale", Vector2(0.8, 0.8), 0.2)
		await tween.finished
		ghost.queue_free()

func _animate_enemy_card_play(plan: Dictionary) -> Dictionary:
	var source_center: Vector2 = content.get_global_rect().get_center()
	if enemy_hand_visual_anchor != null:
		source_center = enemy_hand_visual_anchor.get_global_rect().get_center()
	var discard_center: Vector2 = source_center
	if enemy_discard_anchor != null:
		discard_center = enemy_discard_anchor.get_global_rect().get_center()
	for sacrificed_id in plan.get("sacrificed_card_ids", []):
		var sacrifice_ghost: TextureRect = card_back_rect(Vector2(px(96), px(144)))
		sacrifice_ghost.size = Vector2(px(96), px(144))
		sacrifice_ghost.z_index = 146
		sacrifice_ghost.global_position = source_center - sacrifice_ghost.size / 2.0
		content.add_child(sacrifice_ghost)
		_hide_one_enemy_hand_back()
		var sacrifice_tween: Tween = create_tween()
		sacrifice_tween.tween_property(sacrifice_ghost, "global_position", discard_center - sacrifice_ghost.size / 2.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		sacrifice_tween.parallel().tween_property(sacrifice_ghost, "modulate:a", 0.15, 0.2)
		await sacrifice_tween.finished
		sacrifice_ghost.queue_free()

	var card_id: String = String(plan.get("card_id", ""))
	var card: Dictionary = GameData.combat_card(card_id)
	if card.is_empty():
		return {}
	var visual: Control = enemy_action_card_visual(card)
	visual.z_index = 150
	visual.size = visual.custom_minimum_size
	visual.scale = Vector2(0.38, 0.38)
	visual.modulate.a = 0.72
	visual.global_position = source_center - visual.size / 2.0
	content.add_child(visual)
	_hide_one_enemy_hand_back()
	AudioManager.play_card_draw()
	var reveal_position: Vector2 = content.get_global_rect().get_center() - visual.size / 2.0
	var reveal_tween: Tween = create_tween()
	reveal_tween.tween_property(visual, "global_position", reveal_position, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	reveal_tween.parallel().tween_property(visual, "scale", Vector2.ONE, 0.26)
	reveal_tween.parallel().tween_property(visual, "modulate:a", 1.0, 0.18)
	reveal_tween.tween_interval(0.42)
	await reveal_tween.finished

	var event: Dictionary = RunManager.commit_animated_enemy_card_action(plan)
	if event.is_empty():
		visual.queue_free()
		return {}
	var targets_hero: bool = enemy_event_targets_hero(event)
	var target_anchor: Control = hero_visual_anchor if targets_hero else monster_visual_anchor
	var target_center: Vector2 = content.get_global_rect().get_center()
	if target_anchor != null:
		target_center = target_anchor.get_global_rect().get_center()
	var resolve_tween: Tween = create_tween()
	resolve_tween.tween_property(visual, "global_position", target_center - visual.size / 2.0, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	resolve_tween.parallel().tween_property(visual, "scale", Vector2(0.52, 0.52), 0.24)
	resolve_tween.parallel().tween_property(visual, "modulate:a", 0.0, 0.24)
	await resolve_tween.finished
	visual.queue_free()

	var showed_damage: bool = false
	for effect_value in event.get("effects", []):
		var effect: Dictionary = effect_value as Dictionary
		if String(effect.get("type", "")) in ["degats", "damage"] and String(effect.get("target", "")) == "hero" and int(effect.get("value", 0)) > 0:
			if not showed_damage:
				_refresh_hero_health_hud()
			showed_damage = true
			if monster_visual_anchor != null and hero_visual_anchor != null:
				await _animate_combat_strike(
					monster_visual_anchor.get_global_rect().get_center(),
					hero_visual_anchor.get_global_rect().get_center(),
					Color("#ff5555")
				)
	_refresh_hero_health_hud()
	_refresh_combat_status_huds()
	if not showed_damage:
		pass  # VFX handled by signal system
		await get_tree().create_timer(0.22).timeout
	return event

func enemy_action_card_visual(card: Dictionary) -> Control:
	var card_size: Vector2 = Vector2(px(180), px(273))
	if _card_has_illustration(card):
		var visual: TextureRect = TextureRect.new()
		visual.texture = load(String(card.get("illustration", "")))
		visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		visual.custom_minimum_size = card_size
		visual.size = card_size
		visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		AshenUi.apply_card_texture_rounding(visual)
		return visual
	var back: TextureRect = card_back_rect(card_size)
	back.size = card_size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return back

func enemy_event_targets_hero(event: Dictionary) -> bool:
	for effect_value in event.get("effects", []):
		if String((effect_value as Dictionary).get("target", "")) == "hero":
			return true
	return false

func _hide_one_enemy_hand_back() -> void:
	for i in range(enemy_hand_card_nodes.size() - 1, -1, -1):
		var node: Control = enemy_hand_card_nodes[i]
		if node != null and node.modulate.a > 0.05:
			node.modulate.a = 0.0
			return

func _remove_combat_blocker(blocker) -> void:
	if blocker == null or not is_instance_valid(blocker):
		return
	if blocker is Control and blocker.get_parent() != null:
		blocker.get_parent().remove_child(blocker)
	blocker.queue_free()

func px(value: int) -> int:
	return int(round(float(value) * UI_SCALE))

func _spawn_floating_text(entity_type: String, amount: int) -> void:
	if amount <= 0:
		return
		
	var target_anchor = hero_visual_anchor if entity_type == "hero" else monster_visual_anchor
	if target_anchor == null:
		return
		
	var label = plain_label(str(amount), 48, "#ff3333")
	label.z_index = 175
	label.z_as_relative = false
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	
	# Shake effect on the main content
	var shake_tween = create_tween()
	shake_tween.tween_property(content, "position", Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), 0.05)
	shake_tween.tween_property(content, "position", Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), 0.05)
	shake_tween.tween_property(content, "position", Vector2(0, 0), 0.05)
	
	content.add_child(label)
	var spawn_pos = target_anchor.get_global_rect().get_center()
	label.global_position = spawn_pos - Vector2(label.size.x / 2.0, label.size.y / 2.0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position:y", label.global_position.y - px(100), 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)

func _spawn_vfx(vfx_name: String, target_entity: String) -> void:
	if vfx_name == "":
		return
		
	var target_anchor = hero_visual_anchor if target_entity == "hero" else monster_visual_anchor
	if target_anchor == null:
		return
		
	var texture_path: String = "res://assets/vfx/vfx_" + vfx_name + ".png"
	var tex: Texture2D = load(texture_path) as Texture2D
	if tex == null:
		push_warning("VFX texture not found: " + texture_path)
		return
		
	var vfx_rect: TextureRect = TextureRect.new()
	vfx_rect.name = "DamageVfx"
	vfx_rect.texture = tex
	vfx_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vfx_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vfx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vfx_rect.z_index = 165
	vfx_rect.z_as_relative = false
	
	var material = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	vfx_rect.material = material
	
	var vfx_size: Vector2 = Vector2(px(320), px(320))
	vfx_rect.custom_minimum_size = vfx_size
	vfx_rect.size = vfx_size
	# Le combat est redessine juste apres la resolution d'une carte. Le VFX vit
	# donc sur Main pour ne pas etre supprime avec l'ancien contenu du plateau.
	add_child(vfx_rect)
	vfx_rect.pivot_offset = vfx_size / 2.0
	
	var spawn_pos = target_anchor.get_global_rect().get_center()
	# Randomize position slightly for repeated hits
	spawn_pos += Vector2(randf_range(-40.0, 40.0), randf_range(-40.0, 40.0))
	vfx_rect.global_position = spawn_pos - vfx_size / 2.0
	
	vfx_rect.scale = Vector2(0.5, 0.5)
	vfx_rect.modulate.a = 0.0
	
	# Randomize rotation slightly
	vfx_rect.rotation = randf_range(-0.5, 0.5)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(vfx_rect, "scale", Vector2(1.2, 1.2), 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(vfx_rect, "modulate:a", 1.0, 0.1)
	
	var fade_tween = create_tween()
	fade_tween.tween_interval(0.2)
	fade_tween.tween_property(vfx_rect, "modulate:a", 0.0, 0.2)
	fade_tween.tween_callback(vfx_rect.queue_free)
