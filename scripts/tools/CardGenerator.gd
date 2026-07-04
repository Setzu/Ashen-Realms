extends Control

const DEFAULT_FRAME_PATH = "res://ai/skills/generate-card/empty_frame.png"
const COMMON_SPELL_FRAME_PATH = "res://assets/cards/frames/spells/common_frame.png"
const UNCOMMON_SPELL_FRAME_PATH = "res://assets/cards/frames/spells/uncommon_frame.png"
const RARE_SPELL_FRAME_PATH = "res://assets/cards/frames/spells/rare_frame.png"
const LEGENDARY_SPELL_FRAME_PATH = "res://assets/cards/frames/spells/legendary_frame.png"
const TITLE_FONT_PATH = "res://assets/fonts/Cinzel/static/Cinzel-Medium.ttf"
const BODY_FONT_PATH = "res://assets/fonts/Crimson_Text/CrimsonText-Regular.ttf"
const TECHNICAL_FONT_PATH = "res://assets/fonts/Alegreya_Sans_SC/AlegreyaSansSC-Bold.ttf"
const EXPORT_DIR = "res://generated/card-previews/"
const CARD_SIZE = Vector2i(687, 1024)
const LEGACY_ILLUSTRATION_POSITION = Vector2(73, 151)
const LEGACY_ILLUSTRATION_SIZE = Vector2(540, 510)
const SPELL_ILLUSTRATION_POSITION = Vector2(73, 68)
const SPELL_ILLUSTRATION_SIZE = Vector2(540, 592)
const GENERATOR_PREVIEW_DIR_ENV = "ASHEN_CARD_GENERATOR_PREVIEW_DIR"
const GRADIENT_TEXT_SLICES: int = 24

var cards_to_generate = []
const JSON_PATH = "res://data/cards.json"
const BOOSTERS_JSON_PATH = "res://data/boosters.json"
const DEFAULT_BOOSTER_ID = "regne_de_malakor"

func _ready():
	print("Lancement du générateur de cartes Godot...")
	cards_to_generate = load_json(JSON_PATH)
	_filter_default_booster_spells()
	_filter_requested_cards()
	if cards_to_generate.size() == 0:
		print("Erreur: JSON vide ou introuvable à ", JSON_PATH)
		get_tree().quit()
		return
	generate_cards()

func _filter_default_booster_spells() -> void:
	var allowed_ids: Dictionary = {}
	for booster_value in load_json(BOOSTERS_JSON_PATH):
		var booster_data: Dictionary = booster_value as Dictionary
		if String(booster_data.get("id", "")) != DEFAULT_BOOSTER_ID:
			continue
		for card_id_value in booster_data.get("card_ids", []):
			allowed_ids[String(card_id_value)] = true
		break
	var filtered_cards: Array = []
	for card_value in cards_to_generate:
		var card_data: Dictionary = card_value as Dictionary
		if allowed_ids.has(String(card_data.get("id", ""))) and String(card_data.get("type", "")) == "Sort":
			filtered_cards.append(card_data)
	cards_to_generate = filtered_cards

func _filter_requested_cards() -> void:
	var requested_csv: String = OS.get_environment("ASHEN_CARD_GENERATOR_IDS").strip_edges()
	if requested_csv == "":
		return
	var requested_ids: Dictionary = {}
	for requested_value in requested_csv.split(",", false):
		requested_ids[String(requested_value).strip_edges()] = true
	var filtered_cards: Array = []
	for card_value in cards_to_generate:
		var card_data: Dictionary = card_value as Dictionary
		if requested_ids.has(String(card_data.get("id", ""))):
			filtered_cards.append(card_data)
	cards_to_generate = filtered_cards

func load_json(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var file = FileAccess.open(path, FileAccess.READ)
	var json = JSON.new()
	var error = json.parse(file.get_as_text())
	if error == OK and typeof(json.data) == TYPE_ARRAY:
		return json.data
	return []

func create_gradient_number(parent: Control, font: Font, position: Vector2, size: Vector2, top_color: Color, bottom_color: Color) -> Array[Label]:
	var container: Control = Control.new()
	container.position = position
	container.size = size
	parent.add_child(container)
	var labels: Array[Label] = []
	for slice_index in range(GRADIENT_TEXT_SLICES):
		var start_y: float = floor(size.y * float(slice_index) / float(GRADIENT_TEXT_SLICES))
		var end_y: float = ceil(size.y * float(slice_index + 1) / float(GRADIENT_TEXT_SLICES))
		var clip: Control = Control.new()
		clip.position = Vector2(0, start_y)
		clip.size = Vector2(size.x, max(1.0, end_y - start_y))
		clip.clip_contents = true
		container.add_child(clip)
		var settings: LabelSettings = LabelSettings.new()
		settings.font = font
		settings.font_size = 48
		settings.font_color = top_color.lerp(bottom_color, float(slice_index) / float(GRADIENT_TEXT_SLICES - 1))
		settings.shadow_color = Color(0, 0, 0, 0.9)
		settings.shadow_offset = Vector2(4, 4)
		settings.outline_size = 5
		settings.outline_color = Color("#140d12")
		var label: Label = Label.new()
		label.label_settings = settings
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.position = Vector2(0, -start_y)
		label.size = size
		clip.add_child(label)
		labels.append(label)
	return labels

func set_gradient_number(labels: Array[Label], value: String) -> void:
	for label in labels:
		label.text = value

func generate_cards():
	var absolute_export_dir: String = ProjectSettings.globalize_path(EXPORT_DIR)
	var directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_export_dir)
	if directory_error != OK:
		push_error("Impossible de créer le dossier d'export : " + absolute_export_dir)
		get_tree().quit(1)
		return

	var viewport = SubViewport.new()
	viewport.size = CARD_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	
	var illustration = TextureRect.new()
	illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	illustration.position = SPELL_ILLUSTRATION_POSITION
	illustration.size = SPELL_ILLUSTRATION_SIZE
	viewport.add_child(illustration)

	var frame = TextureRect.new()
	frame.texture = load(DEFAULT_FRAME_PATH)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP
	frame.position = Vector2.ZERO
	frame.size = Vector2(CARD_SIZE)
	viewport.add_child(frame)
	
	var title_font: Font = load(TITLE_FONT_PATH) as Font
	var body_font: Font = load(BODY_FONT_PATH) as Font
	var technical_font: Font = load(TECHNICAL_FONT_PATH) as Font
	
	# Le titre reste integre a l'illustration, avec un contour sombre marque.
	var title_settings = LabelSettings.new()
	title_settings.font = title_font
	title_settings.font_size = 33
	title_settings.font_color = Color("#dcb99f")
	title_settings.shadow_color = Color(0.01, 0.005, 0.01, 0.95)
	title_settings.shadow_offset = Vector2(3, 4)
	title_settings.outline_size = 8
	title_settings.outline_color = Color("#21151a")
	
	# Paramètres pour les chiffres (Boucliers)
	var stat_settings = LabelSettings.new()
	stat_settings.font = technical_font
	stat_settings.font_size = 48
	stat_settings.font_color = Color.WHITE
	stat_settings.shadow_color = Color(0, 0, 0, 0.9)
	stat_settings.shadow_offset = Vector2(4, 4)
	stat_settings.outline_size = 5
	stat_settings.outline_color = Color.BLACK
	
	# L'effet est clair sur la pierre sombre de la nouvelle frame.
	var desc_settings = LabelSettings.new()
	desc_settings.font = body_font
	desc_settings.font_size = 34
	desc_settings.font_color = Color("#f0e7da")
	desc_settings.shadow_color = Color(0.02, 0.01, 0.02, 0.9)
	desc_settings.shadow_offset = Vector2(2, 3)
	desc_settings.outline_size = 4
	desc_settings.outline_color = Color("#171012")
	
	# Paramètres pour le type (Cartouche du bas)
	var type_settings = LabelSettings.new()
	type_settings.font = title_font
	type_settings.font_size = 26
	type_settings.font_color = Color.WHITE
	type_settings.shadow_color = Color(0, 0, 0, 0.8)
	type_settings.shadow_offset = Vector2(2, 2)
	
	# Création des éléments d'interface
	var title_label = Label.new()
	title_label.label_settings = title_settings
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.position = Vector2(158, 58)
	title_label.size = Vector2(371, 104)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(title_label)
	
	var cost_label = Label.new()
	cost_label.label_settings = stat_settings
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.position = Vector2(43, 54) # Médaillon violet gauche
	cost_label.size = Vector2(110, 110)
	cost_label.visible = false
	frame.add_child(cost_label)

	var resource_label = Label.new()
	resource_label.label_settings = stat_settings
	resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resource_label.position = Vector2(CARD_SIZE.x - 153, 54) # Médaillon rouge droit
	resource_label.size = Vector2(110, 110)
	resource_label.visible = false
	frame.add_child(resource_label)
	var cost_labels: Array[Label] = create_gradient_number(
		frame, technical_font, Vector2(43, 54), Vector2(110, 110), Color("#c8adff"), Color("#f8efff")
	)
	var resource_labels: Array[Label] = create_gradient_number(
		frame, technical_font, Vector2(CARD_SIZE.x - 153, 54), Vector2(110, 110), Color("#ffe58a"), Color("#ff9d55")
	)
	
	var desc_label = Label.new()
	desc_label.label_settings = desc_settings
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_label.position = Vector2(108, 688)
	desc_label.size = Vector2(471, 218)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(desc_label)
	
	var type_label = Label.new()
	type_label.label_settings = type_settings
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	type_label.position = Vector2(0, 897) # À AJUSTER (Cartouche bas)
	type_label.size = Vector2(687, 45)
	frame.add_child(type_label)
	
	for card in cards_to_generate:
		var frame_path: String = frame_path_for_card(card as Dictionary)
		frame.texture = load(frame_path)
		_configure_layout_for_frame(frame_path, illustration, title_label, title_settings, desc_label, desc_settings)
		_configure_text_for_card(card as Dictionary, frame_path, title_settings, desc_settings)
		var artwork_path: String = String(card.get("artwork", card.get("illustration", "")))
		if artwork_path == "" or not ResourceLoader.exists(artwork_path):
			print("Illustration source absente, carte ignoree : ", card.get("id", "sans_id"), " (", artwork_path, ")")
			continue
		illustration.texture = load(artwork_path)
		title_label.text = card.get("nom", "Sans Nom")
		cost_label.text = str(int(card.get("cout", 0)))
		resource_label.text = str(int(card.get("valeur_de_ressource", 0)))
		set_gradient_number(cost_labels, cost_label.text)
		set_gradient_number(resource_labels, resource_label.text)
		desc_label.text = card.get("description", "")
		type_label.text = card.get("type", "").to_upper()
		type_label.visible = frame_path == DEFAULT_FRAME_PATH
		
		# On attend 2 frames pour s'assurer que le SubViewport a bien rendu l'image
		await get_tree().process_frame
		await get_tree().process_frame
		
		var img: Image = viewport.get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Rendu indisponible. Relancer le générateur avec un renderer graphique, sans --headless.")
			get_tree().quit(1)
			return
		var preview_dir: String = OS.get_environment(GENERATOR_PREVIEW_DIR_ENV).strip_edges()
		var save_path: String
		if preview_dir != "":
			if not preview_dir.ends_with("/"):
				preview_dir += "/"
			save_path = preview_dir + String(card["id"]) + ".png"
		else:
			save_path = String(card.get("illustration", EXPORT_DIR + String(card["id"]) + ".png"))
		var absolute_save_path: String = ProjectSettings.globalize_path(save_path)
		var save_directory_error: Error = DirAccess.make_dir_recursive_absolute(absolute_save_path.get_base_dir())
		if save_directory_error != OK:
			push_error("Impossible de creer le dossier de la carte : " + absolute_save_path.get_base_dir())
			continue
		var save_error: Error = img.save_png(save_path)
		if save_error != OK:
			push_error("Impossible d'enregistrer la carte : " + save_path)
			continue
		print("Carte générée avec succès : ", save_path)
		
	print("Génération terminée ! Vous pouvez fermer la scène.")
	get_tree().quit()

func _configure_layout_for_frame(frame_path: String, illustration: TextureRect, title_label: Label, title_settings: LabelSettings, desc_label: Label, desc_settings: LabelSettings) -> void:
	var uses_new_spell_frame: bool = frame_path != DEFAULT_FRAME_PATH
	if uses_new_spell_frame:
		illustration.position = SPELL_ILLUSTRATION_POSITION
		illustration.size = SPELL_ILLUSTRATION_SIZE
		title_label.position = Vector2(158, 58)
		title_label.size = Vector2(371, 104)
		title_settings.font_size = 33
		title_settings.font_color = Color("#dcb99f")
		title_settings.shadow_color = Color(0.01, 0.005, 0.01, 0.95)
		title_settings.shadow_offset = Vector2(3, 4)
		title_settings.outline_size = 8
		title_settings.outline_color = Color("#21151a")
		desc_label.position = Vector2(108, 688)
		desc_label.size = Vector2(471, 218)
		desc_settings.font_size = 34
		desc_settings.font_color = Color("#f0e7da")
		desc_settings.shadow_color = Color(0.02, 0.01, 0.02, 0.9)
		desc_settings.shadow_offset = Vector2(2, 3)
		desc_settings.outline_size = 4
		desc_settings.outline_color = Color("#171012")
		return
	illustration.position = LEGACY_ILLUSTRATION_POSITION
	illustration.size = LEGACY_ILLUSTRATION_SIZE
	title_label.position = Vector2(150, 58)
	title_label.size = Vector2(387, 95)
	title_settings.font_size = 32
	title_settings.font_color = Color("#4a1720")
	title_settings.shadow_color = Color(0.08, 0.03, 0.04, 0.65)
	title_settings.shadow_offset = Vector2(2, 2)
	title_settings.outline_size = 2
	title_settings.outline_color = Color("#d5a956")
	desc_label.position = Vector2(80, 660)
	desc_label.size = Vector2(527, 210)
	desc_settings.font_size = 32
	desc_settings.font_color = Color.BLACK
	desc_settings.shadow_color = Color.TRANSPARENT
	desc_settings.shadow_offset = Vector2.ZERO
	desc_settings.outline_size = 0

func _configure_text_for_card(card: Dictionary, frame_path: String, title_settings: LabelSettings, desc_settings: LabelSettings) -> void:
	if frame_path == DEFAULT_FRAME_PATH:
		return
	var title_length: int = String(card.get("nom", "")).length()
	if title_length > 26:
		title_settings.font_size = 27
	elif title_length > 18:
		title_settings.font_size = 30
	else:
		title_settings.font_size = 33
	var description_length: int = String(card.get("description", "")).length()
	desc_settings.font_size = 31 if description_length > 54 else 34

func frame_path_for_card(card: Dictionary) -> String:
	var card_type: String = String(card.get("type", "")).to_lower()
	var rarity: String = String(card.get("rarity", "common")).to_lower()
	if card_type == "sort" and rarity == "common":
		return COMMON_SPELL_FRAME_PATH
	if card_type == "sort" and rarity == "uncommon":
		return UNCOMMON_SPELL_FRAME_PATH
	if card_type == "sort" and rarity == "rare":
		return RARE_SPELL_FRAME_PATH
	if card_type == "sort" and rarity == "legendary":
		return LEGENDARY_SPELL_FRAME_PATH
	return DEFAULT_FRAME_PATH
