class_name AshenUi
extends RefCounted

const UI_SCALE: float = 1.0
const TITLE_FONT_PATH: String = "res://assets/fonts/Cinzel/static/Cinzel-Medium.ttf"
const BODY_FONT_PATH: String = "res://assets/fonts/Crimson_Text/CrimsonText-Regular.ttf"
const TECHNICAL_FONT_PATH: String = "res://assets/fonts/Alegreya_Sans_SC/AlegreyaSansSC-Bold.ttf"
const CARD_BACK: String = "res://assets/cards/cards_back.png"
const LOGO: String = "res://assets/logo/ashen_realms_menu_logo.png"
const MENU_BUTTON_NORMAL: String = "res://assets/ui/btn_menu_normal.png"
const MENU_BUTTON_HOVER: String = "res://assets/ui/btn_menu_hover.png"
const MENU_BUTTON_PRESSED: String = "res://assets/ui/btn_menu_pressed.png"
const MAIN_BUTTON_SHEET: String = "res://assets/ui/button_sheets/buttons_main_states.png"
const CLOSE_BUTTON_SHEET: String = "res://assets/ui/button_sheets/buttons_close_states.png"
const ICON_VESTIGES: String = "res://assets/ui/icon_vestiges.png"
const ICON_DUNGEON_TOKEN: String = "res://assets/ui/icon_dungeon_token.png"
const ICON_BRAISES: String = "res://assets/ui/icon_braises.png"
const ICON_OBOLE: String = "res://assets/ui/icon_obole.png"
const ICON_OBOLE_REGION: Array = [500, 70, 1250, 1160]
const CARD_CORNER_RADIUS: int = 16
const FOOTER_RESERVED_HEIGHT: int = 150
const VESTIGES_TOOLTIP: String = "Vestiges\nMonnaie principale gagnee en terminant un donjon. Sert notamment a acheter des boosters."
const DUNGEON_TOKEN_TOOLTIP: String = "Jetons de donjon\nRessource pour entrer ou relancer certains contenus de donjon."
const BRAISES_TOOLTIP: String = "Braises\nMonnaie rare dont l'usage sera revele ulterieurement."
const OBOLE_TOOLTIP: String = "Oboles\nMonnaie courante gagnée en terminant des donjons. Elle servira notamment à générer des cartes communes et peu communes."
const RARITY_IDS: Array[String] = ["common", "uncommon", "rare", "legendary", "primordial"]
const RARITY_LABELS: Dictionary = {
	"common": "Commune",
	"uncommon": "Peu commune",
	"rare": "Rare",
	"legendary": "Légendaire",
	"primordial": "Primordiale",
	"forbidden": "Interdite"
}
const CARD_TYPE_IDS: Array[String] = ["Heros", "Sort", "Arme", "Armure", "Talisman"]
const CARD_TYPE_LABELS: Dictionary = {
	"Heros": "Héros",
	"Sort": "Sort",
	"Arme": "Arme",
	"Armure": "Armure",
	"Talisman": "Talisman"
}

const KEYWORDS: Dictionary = {
	"Garde": {
		"pattern": "Garde",
		"tooltip": "Garde\nAugmente la Défense et disparaît après la prochaine blessure subie."
	},
	"Poison": {
		"pattern": "Poison",
		"tooltip": "Poison\nInflige des dégâts directs au début du tour pendant 3 tours. Chaque pile est indépendante."
	},
	"Brûlure": {
		"pattern": "Br[ûu]lure",
		"tooltip": "Brûlure\nRéduit l'Attaque de sa valeur pendant 3 tours. Chaque pile est indépendante."
	},
	"Gel": {
		"pattern": "Gel",
		"tooltip": "Gel\nEmpêche la prochaine attaque automatique. Ne se cumule pas et disparaît après un tour."
	},
	"Saignement": {
		"pattern": "Saignement",
		"tooltip": "Saignement\nInflige des dégâts chaque fois que le personnage attaque pendant 3 tours. Chaque pile est indépendante."
	},
	"Fragilité": {
		"pattern": "Fragilit[ée]",
		"tooltip": "Fragilité\nAugmente les dégâts reçus de sa valeur pendant 2 tours. Chaque pile est indépendante."
	},
	"Égide": {
		"pattern": "[ÉE]gide",
		"tooltip": "Égide\nImmunise contre tous les statuts ennemis jusqu'au début du prochain tour."
	}
}

static func px(value: int) -> int:
	return int(round(float(value) * UI_SCALE))

static func title_font() -> Font:
	return load(TITLE_FONT_PATH) as Font

static func body_font() -> Font:
	return load(BODY_FONT_PATH) as Font

static func technical_font() -> Font:
	return load(TECHNICAL_FONT_PATH) as Font

static func game_theme() -> Theme:
	var result: Theme = Theme.new()
	result.default_font = title_font()
	return result

static func clean_number(value: Variant) -> String:
	if typeof(value) == TYPE_FLOAT:
		var number: float = float(value)
		if is_equal_approx(number, round(number)):
			return str(int(round(number)))
		return str(number)
	if typeof(value) == TYPE_INT:
		return str(int(value))
	var text: String = str(value)
	if text.ends_with(".0"):
		return text.substr(0, text.length() - 2)
	return text

static func card_type_label(type_id: String) -> String:
	return String(CARD_TYPE_LABELS.get(type_id, type_id))

static func load_texture_region(path: String, region_data: Variant = null) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var source: Texture2D = load(path) as Texture2D
	if source == null or typeof(region_data) != TYPE_ARRAY:
		return source
	var values: Array = region_data as Array
	if values.size() < 4:
		return source
	var region: Rect2 = Rect2(
		float(values[0]),
		float(values[1]),
		float(values[2]),
		float(values[3])
	)
	if region.size.x <= 0.0 or region.size.y <= 0.0:
		return source
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	return atlas

static func plain_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", title_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

static func body_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", body_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

static func technical_label(text: String, size: int, color: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", technical_font())
	label.add_theme_font_size_override("font_size", px(size))
	label.add_theme_color_override("font_color", Color(color))
	return label

static func parse_keywords(text: String) -> String:
	var parsed: String = text
	for keyword_value in KEYWORDS.values():
		var keyword: Dictionary = keyword_value as Dictionary
		var regex: RegEx = RegEx.new()
		var pattern: String = String(keyword.get("pattern", ""))
		regex.compile("(?<![\\p{L}\\p{N}_])(" + pattern + ")(?![\\p{L}\\p{N}_])")
		var hint_text: String = String(keyword.get("tooltip", ""))
		# Les guillemets doubles sont requis dès que l'infobulle contient une apostrophe.
		# Godot ne permet pas d'échapper un guillemet dans un attribut BBCode : le
		# remplacer par sa variante typographique préserve le texte et le balisage.
		var safe_hint_text: String = hint_text.replace("\"", "”")
		parsed = regex.sub(parsed, "[hint=\"" + safe_hint_text + "\"][color=#ffdd99]$1[/color][/hint]", true)
	return parsed

static func rich_body_label(text: String, size: int, color: String) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.text = parse_keywords(text)
	label.fit_content = true
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("normal_font", body_font())
	label.add_theme_font_size_override("normal_font_size", px(size))
	label.add_theme_color_override("default_color", Color(color))
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label

static func icon_texture(path: String, size: int) -> TextureRect:
	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(px(size), px(size))
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	return icon

static func currency_label(icon_path: String, value: Variant, size: int = 18, color: String = "#c1b39a", icon_size: int = 48, tooltip: String = "") -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tooltip
	row.add_theme_constant_override("separation", px(8))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon: TextureRect = icon_texture(icon_path, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.tooltip_text = tooltip
	row.add_child(icon)
	var label: Label = technical_label(clean_number(value), size, color)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.tooltip_text = tooltip
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var estimated_text_width: int = int(ceil(float(clean_number(value).length() * size) * 0.62))
	label.custom_minimum_size = Vector2(px(max(42, estimated_text_width)), px(icon_size))
	row.add_child(label)
	return row

static func vestiges_label(value: Variant, size: int = 18, color: String = "#c1b39a", icon_size: int = 48) -> HBoxContainer:
	return currency_label(ICON_VESTIGES, value, size, color, icon_size, VESTIGES_TOOLTIP)

static func dungeon_token_label(value: Variant, size: int = 18, color: String = "#c1b39a", icon_size: int = 48) -> HBoxContainer:
	var row = currency_label(ICON_DUNGEON_TOKEN, value, size, color, icon_size, DUNGEON_TOKEN_TOOLTIP)
	row.set_script(preload("res://scripts/ui/TokenTooltipUpdater.gd"))
	row.set_process(true)
	return row

static func braises_label(value: Variant, size: int = 18, color: String = "#e7a36b", icon_size: int = 48) -> HBoxContainer:
	return currency_label(ICON_BRAISES, value, size, color, icon_size, BRAISES_TOOLTIP)

static func obole_label(value: Variant, size: int = 18, color: String = "#d6b07a", icon_size: int = 48) -> HBoxContainer:
	var row: HBoxContainer = currency_label("", value, size, color, icon_size, OBOLE_TOOLTIP)
	var icon: TextureRect = row.get_child(0) as TextureRect
	icon.texture = load_texture_region(ICON_OBOLE, ICON_OBOLE_REGION)
	return row

static func currency_pair(vestiges: Variant, tokens: Variant, size: int = 18, icon_size: int = 48, braises: Variant = null) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", px(14))
	row.add_child(vestiges_label(vestiges, size, "#c1b39a", icon_size))
	row.add_child(dungeon_token_label(tokens, size, "#c1b39a", icon_size))
	var braises_value: Variant = SaveManager.data.get("braises", 0) if braises == null else braises
	row.add_child(braises_label(braises_value, size, "#e7a36b", icon_size))
	return row

static func add_currency_overlay(parent: Control, vestiges: Variant, tokens: Variant, show_options: bool = true) -> HBoxContainer:
	var status: HBoxContainer = currency_pair(vestiges, tokens, 19, 52)
	status.mouse_filter = Control.MOUSE_FILTER_PASS
	status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	status.offset_left = -px(700)
	status.offset_right = -px(28)
	status.offset_top = px(20)
	status.offset_bottom = px(78)
	
	if show_options:
		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", px(32))
		margin.add_theme_constant_override("margin_right", px(28))
		
		var open_opts = func():
			if parent.get_node_or_null("OptionsOverlay") != null:
				return
			var opt = load("res://scripts/ui/OptionsScreen.gd").new()
			opt.name = "OptionsOverlay"
			opt.setup(func(): opt.queue_free())
			parent.add_child(opt)
			
		var options_btn = gear_button(open_opts)
		margin.add_child(options_btn)
		
		status.add_child(margin)
		
	parent.add_child(status)
	return status

static func add_footer_back_button(parent: Control, text: String, callback: Callable) -> Button:
	var button: Button = main_button(text, callback)
	button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.offset_left = -px(140)
	button.offset_right = px(140)
	button.offset_top = -px(132)
	button.offset_bottom = -px(24)
	parent.add_child(button)
	return button

static func ui_button(text: String, callback: Callable, play_click_sound: bool = true) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(px(140), px(42))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	apply_button_style(button)
	if play_click_sound:
		button.button_down.connect(AudioManager.play_button_click)
		button.pressed.connect(AudioManager.play_button_click)
	if callback.is_valid():
		button.pressed.connect(callback)
	button.mouse_entered.connect(AudioManager.play_button_hover)
	return button

static func main_button(text: String, callback: Callable, width: int = 280, height: int = 108, font_size: int = 20, play_click_sound: bool = true) -> Button:
	var button: Button = ui_button(text, callback, play_click_sound)
	button.custom_minimum_size = Vector2(px(width), px(height))
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	apply_main_menu_button_style(button, font_size)
	return button

static func menu_button(text: String, callback: Callable) -> Button:
	var button: Button = ui_button(text, callback)
	button.custom_minimum_size = Vector2(px(300), px(54))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", px(17))
	return button

static func small_button(text: String, callback: Callable) -> Button:
	var button: Button = ui_button(text, callback)
	button.custom_minimum_size = Vector2(px(70), px(34))
	button.add_theme_font_size_override("font_size", px(10))
	return button

static func gear_button(callback: Callable) -> Button:
	var btn = load("res://scripts/ui/AnimatedGearButton.gd").new()
	btn.pressed.connect(callback)
	return btn

static func close_button(callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = ""
	button.custom_minimum_size = Vector2(px(61), px(64))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "Fermer"
	_apply_atlas_button_texture(button, "normal", CLOSE_BUTTON_SHEET, Rect2(48, 164, 212, 224))
	_apply_atlas_button_texture(button, "hover", CLOSE_BUTTON_SHEET, Rect2(286, 164, 214, 224))
	_apply_atlas_button_texture(button, "pressed", CLOSE_BUTTON_SHEET, Rect2(524, 164, 214, 224))
	_apply_atlas_button_texture(button, "focus", CLOSE_BUTTON_SHEET, Rect2(286, 164, 214, 224))
	_apply_atlas_button_texture(button, "disabled", CLOSE_BUTTON_SHEET, Rect2(764, 164, 214, 224))
	button.button_down.connect(AudioManager.play_button_click)
	button.pressed.connect(AudioManager.play_button_click)
	if callback.is_valid():
		button.pressed.connect(callback)
	button.mouse_entered.connect(AudioManager.play_button_hover)
	return button

static func apply_main_menu_button_style(button: Button, font_size: int = 24) -> void:
	button.add_theme_font_override("font", title_font())
	button.add_theme_font_size_override("font_size", px(font_size))
	button.add_theme_color_override("font_color", Color("#f1dfbd"))
	button.add_theme_color_override("font_hover_color", Color("#fff0c8"))
	button.add_theme_color_override("font_pressed_color", Color("#d9b26a"))
	button.add_theme_color_override("font_disabled_color", Color("#8a8178"))
	_apply_atlas_button_texture(button, "normal", MAIN_BUTTON_SHEET, Rect2(24, 46, 476, 184))
	_apply_atlas_button_texture(button, "hover", MAIN_BUTTON_SHEET, Rect2(524, 46, 476, 184))
	_apply_atlas_button_texture(button, "pressed", MAIN_BUTTON_SHEET, Rect2(24, 310, 476, 198))
	_apply_atlas_button_texture(button, "focus", MAIN_BUTTON_SHEET, Rect2(524, 46, 476, 184))
	_apply_atlas_button_texture(button, "disabled", MAIN_BUTTON_SHEET, Rect2(524, 310, 476, 198))

static func _apply_atlas_button_texture(button: Button, state: String, path: String, region: Rect2, texture_margins: Vector4 = Vector4.ZERO) -> void:
	var sheet: Texture2D = load(path) as Texture2D
	if sheet == null:
		return
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	atlas.filter_clip = true
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = atlas
	if texture_margins != Vector4.ZERO:
		style.set_texture_margin(SIDE_LEFT, texture_margins.x)
		style.set_texture_margin(SIDE_RIGHT, texture_margins.y)
		style.set_texture_margin(SIDE_TOP, texture_margins.z)
		style.set_texture_margin(SIDE_BOTTOM, texture_margins.w)
	style.set_content_margin(SIDE_LEFT, px(24))
	style.set_content_margin(SIDE_RIGHT, px(24))
	style.set_content_margin(SIDE_TOP, px(10))
	style.set_content_margin(SIDE_BOTTOM, px(10))
	button.add_theme_stylebox_override(state, style)

static func apply_button_style(button: Button, font_size: int = 12) -> void:
	button.add_theme_font_override("font", title_font())
	button.add_theme_font_size_override("font_size", px(font_size))
	button.add_theme_color_override("font_color", Color("#f1dfbd"))
	button.add_theme_color_override("font_hover_color", Color("#fff0c8"))
	button.add_theme_color_override("font_pressed_color", Color("#d9b26a"))
	button.add_theme_color_override("font_disabled_color", Color("#7f7468"))
	_apply_button_texture(button, "normal", MENU_BUTTON_NORMAL)
	_apply_button_texture(button, "hover", MENU_BUTTON_HOVER)
	_apply_button_texture(button, "pressed", MENU_BUTTON_PRESSED)
	_apply_button_texture(button, "focus", MENU_BUTTON_HOVER)
	_apply_button_texture(button, "disabled", MENU_BUTTON_PRESSED)

static func _apply_button_texture(button: Button, state: String, path: String) -> void:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.set_content_margin(SIDE_LEFT, px(14))
	style.set_content_margin(SIDE_RIGHT, px(14))
	style.set_content_margin(SIDE_TOP, px(6))
	style.set_content_margin(SIDE_BOTTOM, px(6))
	button.add_theme_stylebox_override(state, style)

static func panel_box(accent: String, fill: String, radius: int = 6) -> PanelContainer:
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

static func card_rounding_material() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = """
		shader_type canvas_item;
		uniform float corner_radius = 0.055;
		void fragment() {
			vec4 tex = texture(TEXTURE, UV);
			vec2 q = abs(UV - vec2(0.5)) - vec2(0.5 - corner_radius);
			float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner_radius;
			float edge = fwidth(dist) * 1.5;
			tex.a *= 1.0 - smoothstep(0.0, edge, dist);
			COLOR = tex;
		}
	"""
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material

static func apply_card_texture_rounding(rect: TextureRect) -> void:
	rect.material = card_rounding_material()

static func menu_separator() -> HSeparator:
	var sep: HSeparator = HSeparator.new()
	sep.custom_minimum_size = Vector2(0, px(12))
	return sep

static func centered_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(px(520), px(260))
	box.add_theme_constant_override("separation", px(12))
	return box

static func add_screen_background(parent: Control, path: String, fallback: Color) -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = fallback
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(bg)
	var texture: Texture2D = load(path) as Texture2D
	if texture != null:
		var texture_rect: TextureRect = TextureRect.new()
		texture_rect.texture = texture
		texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		parent.add_child(texture_rect)

static func card_back_rect(size: Vector2) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.custom_minimum_size = size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	apply_card_texture_rounding(rect)
	if ResourceLoader.exists(CARD_BACK):
		rect.texture = load(CARD_BACK)
	return rect

static func logo_or_title(size: Vector2) -> Control:
	if ResourceLoader.exists(LOGO):
		var rect: TextureRect = TextureRect.new()
		rect.custom_minimum_size = size
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.texture = load(LOGO)
		return rect
	return plain_label("Ashen Realms", 34, "#f2dfbd")

static func rarity_color(rarity: String) -> String:
	match rarity:
		"common":
			return "#b8a88d"
		"uncommon":
			return "#79c0ff"
		"rare":
			return "#d4af37"
		"legendary":
			return "#ff7b72"
		"primordial":
			return "#e040fb"
		"forbidden":
			return "#b392f0"
		_:
			return "#c9b99b"

static func rarity_label(rarity: String) -> String:
	return String(RARITY_LABELS.get(rarity, rarity.capitalize()))

static func card_summary(item: Dictionary, accent: String) -> PanelContainer:
	var panel: PanelContainer = panel_box(accent, "#11151a", CARD_CORNER_RADIUS)
	panel.custom_minimum_size = Vector2(px(250), px(110))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", px(5))
	panel.add_child(box)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", px(8))
	box.add_child(header)
	var name_label: Label = plain_label(String(item.get("name", item.get("nom", ""))), 16, accent)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)
	if item.has("cost") or item.has("cout"):
		var cost_label: Label = technical_label(clean_number(item.get("cost", item.get("cout", 0))), 16, "#79c0ff")
		cost_label.size_flags_horizontal = Control.SIZE_SHRINK_END
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_label.custom_minimum_size = Vector2(px(34), 0)
		header.add_child(cost_label)

	box.add_child(rich_body_label(String(item.get("description", "")), 12, "#d6c6a8"))
	return panel

static func render_full_card(item: Dictionary, accent: String = "#c9b99b") -> Control:
	var art_path: String = String(item.get("illustration", ""))
	if art_path != "" and ResourceLoader.exists(art_path):
		var rect: TextureRect = TextureRect.new()
		rect.texture = load(art_path)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.clip_contents = true
		apply_card_texture_rounding(rect)
		rect.custom_minimum_size = Vector2(px(200), px(300))
		rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var desc: String = String(item.get("passif", item.get("description", "")))
		if desc != "":
			rect.tooltip_text = desc
		return rect

	var panel: PanelContainer = panel_box(accent, "#201d22", CARD_CORNER_RADIUS)
	panel.custom_minimum_size = Vector2(px(200), px(300))
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	vbox.add_theme_constant_override("separation", px(8))
	panel.add_child(vbox)
	
	var rarity: String = String(item.get("rarity", "common"))
	var fallback_title: Label = plain_label(String(item.get("name", item.get("nom", ""))), 17, "#f2dfbd")
	fallback_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fallback_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fallback_title.custom_minimum_size = Vector2(0, px(34))
	vbox.add_child(fallback_title)
	var fallback_rarity: Label = plain_label(rarity_label(rarity), 13, rarity_color(rarity))
	fallback_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(fallback_rarity)
	var fallback_separator: HSeparator = HSeparator.new()
	vbox.add_child(fallback_separator)
	
	var desc_node: RichTextLabel = rich_body_label(String(item.get("description", "")), 12, "#aaaaaa")
	desc_node.custom_minimum_size = Vector2(px(180), 0)
	desc_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(desc_node)
	return panel

static func hero_portrait(hero: Dictionary, large: bool) -> PanelContainer:
	var panel: PanelContainer = panel_box("#7bd88f", "#101611")
	panel.custom_minimum_size = Vector2(px(190 if large else 120), px(190 if large else 130))
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", px(5))
	panel.add_child(box)
	box.add_child(plain_label("HEROS", 12, "#7bd88f"))
	box.add_child(plain_label(String(hero.get("nom", hero.get("name", "INCONNU"))).to_upper(), 16 if large else 12, "#f2dfbd"))
	box.add_child(technical_label("PV %s  ATQ %s  DEF %s" % [hero.get("pv", 0), hero.get("attaque", 0), hero.get("armure", hero.get("defense", 0))], 11, "#c9b99b"))
	return panel
