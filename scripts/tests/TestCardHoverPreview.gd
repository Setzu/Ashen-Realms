extends Node

const MAIN_SCENE: PackedScene = preload("res://scenes/Main.tscn")
const DECK_BUILDER_SCRIPT: Script = preload("res://scripts/ui/DeckBuilderScreen.gd")

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	var title_font_label: Label = AshenUi.plain_label("Titre", 16, "#ffffff")
	var body_font_label: Label = AshenUi.body_label("Effet", 16, "#ffffff")
	var technical_font_label: Label = AshenUi.technical_label("20", 16, "#ffffff")
	_expect(title_font_label.get_theme_font("font").resource_path == AshenUi.TITLE_FONT_PATH, "Les titres doivent utiliser Cinzel Medium.")
	_expect(body_font_label.get_theme_font("font").resource_path == AshenUi.BODY_FONT_PATH, "Les textes d'effet doivent utiliser Crimson Text Regular.")
	_expect(technical_font_label.get_theme_font("font").resource_path == AshenUi.TECHNICAL_FONT_PATH, "Les chiffres doivent utiliser Alegreya Sans SC Bold.")
	var parsed_statuses: String = AshenUi.parse_keywords("Garde Poison Brûlure Brulure Gel Saignement Fragilité Fragilite Égide Egide")
	_expect(parsed_statuses.count("[hint=") == 10, "Tous les statuts, accentues ou non, doivent recevoir un descriptif au survol.")
	_expect(parsed_statuses.contains("[color=#ffdd99]Brûlure[/color]") and parsed_statuses.contains("[color=#ffdd99]Égide[/color]"), "Brûlure et Égide doivent être soulignées comme les autres statuts.")
	var status_description: String = "Garde, Poison, Brûlure, Gel, Saignement, Fragilité, Égide"
	var status_rich_label: RichTextLabel = AshenUi.rich_body_label(status_description, 16, "#ffffff")
	add_child(status_rich_label)
	_expect(status_rich_label.get_parsed_text() == status_description, "Le BBCode des sept statuts doit être interprété sans apparaître dans le texte.")
	status_rich_label.free()
	title_font_label.free()
	body_font_label.free()
	technical_font_label.free()
	var initiation_builder = DECK_BUILDER_SCRIPT.new()
	initiation_builder.setup(Callable(), GameData.INITIATION_DECK_ID)
	main.content.add_child(initiation_builder)
	await get_tree().process_frame
	_expect(initiation_builder.is_initiation_view, "Le deck d'initiation doit utiliser sa vue de composition dediee.")
	_expect(initiation_builder.btn_tab_heros == null and initiation_builder.btn_tab_cartes == null, "La vue d'initiation ne doit afficher aucun onglet Heros ou Cartes.")
	_expect(initiation_builder.find_child("InitiationDeckComposition", true, false) != null, "La composition agrandie du deck d'initiation doit etre affichee.")
	initiation_builder.free()
	var original_collection: Dictionary = (SaveManager.data.get("collection", {}) as Dictionary).duplicate(true)
	SaveManager.data["collection"] = {"hero_sister_elyse": 1}
	var deck_builder = DECK_BUILDER_SCRIPT.new()
	var available_heroes: Array = deck_builder._available_owned_heroes()
	_expect(available_heroes.size() == 1 and String((available_heroes[0] as Dictionary).get("id", "")) == "hero_sister_elyse", "Un nouveau deck ne doit proposer que les Heros reellement possedes.")
	_expect(deck_builder._get_max_copies(GameData.hero("hero_warden")) == 0, "Le Heros d'initiation doit rester reserve a son deck.")
	_expect(deck_builder._get_max_copies(GameData.card("proto_potion")) == 0, "Une carte Starter non possedee ne doit pas apparaitre gratuitement dans un deck personnalise.")
	var stacked_column: Control = deck_builder._create_stacked_card_column([
		GameData.card("lueur_du_bucher"),
		GameData.card("marteau_spectral")
	], 220)
	main.content.add_child(stacked_column)
	await get_tree().process_frame
	_expect(stacked_column.get_child_count() == 2, "La bibliotheque du deck doit afficher de vraies cartes empilees.")
	var first_stacked_card: Control = stacked_column.get_child(0) as Control
	var second_stacked_card: Control = stacked_column.get_child(1) as Control
	_expect(second_stacked_card.position.y == 62.0, "Seul le bandeau superieur de la carte suivante doit rester visible.")
	var stacked_button: Button = first_stacked_card.get_child(1) as Button
	stacked_button.mouse_entered.emit()
	_expect(first_stacked_card.z_index == deck_builder.STACK_FOCUS_Z_INDEX and first_stacked_card.scale.x > 1.0, "La carte survolee doit passer entierement au premier plan.")
	stacked_button.mouse_exited.emit()
	_expect(first_stacked_card.z_index == 0 and first_stacked_card.scale.is_equal_approx(Vector2.ONE), "La carte empilee doit retrouver sa place apres le survol.")
	SaveManager.data["collection"] = original_collection
	stacked_column.free()
	deck_builder.free()

	var player_source: Control = Control.new()
	player_source.custom_minimum_size = Vector2(120, 182)
	player_source.size = Vector2(120, 182)
	main.content.add_child(player_source)
	main._bind_hover_zoom(player_source, 1.5)
	var player_original_position: Vector2 = player_source.position
	player_source.mouse_entered.emit()
	await get_tree().create_timer(0.18).timeout
	_expect(player_source.scale.x > 1.45, "La carte survolee doit agrandir l'element lui-meme.")
	_expect(player_source.pivot_offset.is_equal_approx(player_source.size / 2.0), "Le pivot du zoom doit rester centre.")
	_expect(player_source.z_index == 900 and not player_source.z_as_relative, "La carte survolee doit passer au-dessus de ses voisines.")
	player_source.mouse_exited.emit()
	await get_tree().create_timer(0.14).timeout
	_expect(player_source.scale.is_equal_approx(Vector2.ONE), "La carte doit retrouver sa taille initiale a la sortie.")
	_expect(player_source.position.is_equal_approx(player_original_position), "La carte doit retrouver sa position initiale a la sortie.")
	_expect(player_source.z_index == 0 and player_source.z_as_relative, "L'ordre d'affichage initial doit etre restaure.")

	var illustrated_hand_card: PanelContainer = main.play_card_panel(GameData.card("proto_strike"), 0)
	_expect(illustrated_hand_card.custom_minimum_size.is_equal_approx(Vector2(140, 212)), "Les cartes de la main doivent utiliser le grand format 140x212.")
	var illustrated_visual: TextureRect = illustrated_hand_card.get_child(0) as TextureRect
	_expect(illustrated_visual != null and illustrated_visual.texture != null, "Une carte illustrée en main doit afficher directement son visuel.")
	var hidden_hand_card: PanelContainer = main.play_card_panel(GameData.card("proto_guard"), 0)
	var hidden_visual: TextureRect = hidden_hand_card.get_child(0) as TextureRect
	_expect(hidden_visual != null and hidden_visual.texture != null, "Une carte sans illustration doit afficher le verso.")
	RunManager.hero_statuses = []
	StatusSystem.apply(RunManager.hero_statuses, GameData.status("gel"), "hero")
	var frozen_hand_card: PanelContainer = main.play_card_panel(GameData.card("proto_strike"), 0)
	main.content.add_child(frozen_hand_card)
	await get_tree().process_frame
	var modified_cost_layer: Control = frozen_hand_card.find_child("ModifiedCostLayer", true, false) as Control
	var modified_cost_badge: PanelContainer = frozen_hand_card.find_child("ModifiedCostBadge", true, false) as PanelContainer
	_expect(modified_cost_layer != null and modified_cost_badge != null, "Le Gel doit afficher un indicateur de cout modifie.")
	_expect(modified_cost_badge.size.is_equal_approx(Vector2(32, 32)), "Le cout modifie doit rester limite au medaillon de la carte.")
	_expect(modified_cost_badge.size.x < frozen_hand_card.size.x * 0.5, "Le Gel ne doit jamais creer un bandeau sur toute la largeur de la carte.")
	var modified_cost_label: Label = modified_cost_badge.get_child(0) as Label
	_expect(modified_cost_label != null and modified_cost_label.text == "2", "Le medaillon gele doit afficher le cout effectif.")
	RunManager.hero_statuses = []
	frozen_hand_card.free()
	for vfx_name in ["slash", "magic", "impact"]:
		_expect(ResourceLoader.exists("res://assets/vfx/vfx_%s.png" % vfx_name), "Le VFX %s doit etre importable par Godot." % vfx_name)
	var vfx_target: Control = Control.new()
	vfx_target.size = Vector2(160, 160)
	main.content.add_child(vfx_target)
	main.monster_visual_anchor = vfx_target
	RunManager.play_vfx.emit("slash", "enemy")
	var damage_vfx: TextureRect = main.find_child("DamageVfx", true, false) as TextureRect
	_expect(damage_vfx != null and damage_vfx.texture != null, "Le VFX de degats doit etre cree avec sa texture.")
	_expect(damage_vfx != null and damage_vfx.get_parent() == main, "Le VFX doit survivre au redessin immediat du plateau.")
	var damage_vfx_material: CanvasItemMaterial = damage_vfx.material as CanvasItemMaterial if damage_vfx != null else null
	_expect(damage_vfx_material != null and damage_vfx_material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "Le VFX doit utiliser la fusion additive.")
	_expect(damage_vfx != null and damage_vfx.z_index == 165 and not damage_vfx.z_as_relative, "Le VFX doit rester au-dessus de l'interface de combat.")
	_expect(damage_vfx != null and damage_vfx.pivot_offset.is_equal_approx(damage_vfx.size / 2.0), "Le VFX doit grandir depuis son centre.")
	main.clear_content()
	await get_tree().process_frame
	_expect(is_instance_valid(damage_vfx) and damage_vfx.get_parent() == main, "Le VFX doit rester visible lorsque la resolution de la carte redessine le combat.")
	if damage_vfx != null:
		damage_vfx.free()
	if is_instance_valid(vfx_target):
		vfx_target.free()
	var illustrated_discard: Control = main.mini_discard_card("proto_strike", Vector2(96, 144))
	_expect(illustrated_discard is TextureRect and (illustrated_discard as TextureRect).texture != null, "La défausse doit afficher l'illustration sans cadre supplémentaire.")
	var discard_pile: Control = main.pile_widget(1, false, "proto_strike")
	main.content.add_child(discard_pile)
	var discard_visual: Control = discard_pile.get_child(0) as Control
	await get_tree().process_frame
	_expect(discard_visual.size.is_equal_approx(Vector2(96, 144)), "La miniature de defausse ne doit jamais conserver la taille native de son illustration.")
	discard_visual.mouse_entered.emit()
	await get_tree().create_timer(0.18).timeout
	_expect(discard_visual.scale.x > 1.65, "La carte de la defausse doit s'agrandir sur place.")
	_expect(discard_visual.get_global_rect().size.is_equal_approx(Vector2(192, 288)), "Le zoom de defausse doit partir de la miniature 96x144, pas de la texture native.")
	discard_visual.mouse_exited.emit()
	await get_tree().create_timer(0.14).timeout
	var enemy_discard_pile: VBoxContainer = main.enemy_compact_pile(1, false, "proto_strike")
	var enemy_discard_stack: Control = enemy_discard_pile.get_child(0) as Control
	var enemy_discard_visual: Control = enemy_discard_stack.get_child(0) as Control
	_expect(not enemy_discard_visual.has_meta("hover_zoom_bound"), "La defausse ennemie ne doit plus posseder de zone de zoom.")
	_expect(enemy_discard_visual.mouse_filter == Control.MOUSE_FILTER_STOP, "La carte de defausse ennemie doit seulement accepter le clic d'ouverture.")
	_expect(enemy_discard_stack.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Le conteneur de defausse ennemi ne doit pas bloquer les options.")
	enemy_discard_pile.free()
	var enemy_action_back: Control = main.enemy_action_card_visual(GameData.combat_card("enemy_ash_swipe"))
	_expect(enemy_action_back is TextureRect and (enemy_action_back as TextureRect).texture != null, "Une carte ennemie sans illustration doit afficher le verso pendant son action.")
	var enemy_action_art: Control = main.enemy_action_card_visual(GameData.card("proto_strike"))
	_expect(enemy_action_art is TextureRect and (enemy_action_art as TextureRect).texture != null, "Une carte ennemie illustree doit afficher directement son visuel pendant son action.")
	enemy_action_back.free()
	enemy_action_art.free()
	main._show_discard_modal(["proto_strike", "proto_guard"], "Defausse de test")
	_expect(main.discard_modal != null and is_instance_valid(main.discard_modal), "Un clic sur la defausse doit ouvrir une modal.")
	main._close_discard_modal()
	_expect(main.discard_modal == null, "La croix doit refermer la modal de defausse.")
	RunManager.resources = 7
	var resource_counter: Control = main.resource_counter_icon()
	var resource_value: Label = resource_counter.get_child(1) as Label
	_expect(resource_counter.custom_minimum_size.is_equal_approx(Vector2(128, 128)), "L'icone de ressources doit conserver sa taille fixe.")
	_expect(resource_value != null and resource_value.text == "7", "La quantite de ressources doit etre centree dans l'icone.")
	_expect(resource_value.has_theme_font_override("font") and resource_value.get_theme_font("font").resource_path == AshenUi.TECHNICAL_FONT_PATH, "Le compteur de ressources doit utiliser Alegreya Sans SC Bold.")
	resource_counter.free()

	RunManager.hero = GameData.hero("hero_warden")
	var hero_visual: Control = main.hero_combat_card()
	_expect(hero_visual.custom_minimum_size.is_equal_approx(Vector2(187, 281)), "La carte du heros doit etre agrandie de 10 pour cent.")
	main.content.add_child(hero_visual)
	await get_tree().process_frame
	hero_visual.mouse_entered.emit()
	await get_tree().create_timer(0.18).timeout
	_expect(hero_visual.scale.x > 1.25, "L'illustration du heros doit s'agrandir sur place.")
	hero_visual.mouse_exited.emit()
	await get_tree().create_timer(0.14).timeout

	var enemy_hand_source: Control = Control.new()
	enemy_hand_source.custom_minimum_size = Vector2(96, 144)
	enemy_hand_source.size = Vector2(96, 144)
	main.content.add_child(enemy_hand_source)
	main._bind_hover_zoom(enemy_hand_source, 1.5)
	enemy_hand_source.mouse_entered.emit()
	await get_tree().create_timer(0.18).timeout
	_expect(enemy_hand_source.scale.x > 1.45, "Une carte ennemie face verso doit s'agrandir sur place.")
	enemy_hand_source.mouse_exited.emit()
	await get_tree().create_timer(0.14).timeout

	var monster_source: Control = main.monster_portrait(GameData.monster("monster_ash_thrall"), 278)
	main.content.add_child(monster_source)
	await get_tree().process_frame
	monster_source.mouse_entered.emit()
	await get_tree().create_timer(0.18).timeout
	_expect(monster_source.scale.x > 1.15, "La carte de l'ennemi doit s'agrandir sur place.")
	_expect(monster_source.tooltip_text.is_empty(), "L'infobulle de l'ennemi doit etre retiree.")

	var many_statuses: Array = []
	for i in range(11):
		var effect: StatusEffect = StatusEffect.new()
		effect.display_name = "Statut %s" % (i + 1)
		effect.value = i + 1
		effect.remaining_turns = 2
		many_statuses.append(effect)
	var status_tray: ScrollContainer = main.status_icon_grid(many_statuses, "#ffb86b")
	main.content.add_child(status_tray)
	await get_tree().process_frame
	var status_grid: GridContainer = status_tray.get_child(0) as GridContainer
	_expect(status_grid != null and status_grid.columns == 5 and status_grid.get_child_count() == 11, "Le plateau de statuts doit former des lignes de cinq icones.")
	var single_status_tray: ScrollContainer = main.status_icon_grid([many_statuses[0]], "#ffb86b")
	main.content.add_child(single_status_tray)
	await get_tree().process_frame
	_expect(status_tray.custom_minimum_size.y == single_status_tray.custom_minimum_size.y, "Le plateau de statuts doit conserver une hauteur fixe quel que soit le nombre de lignes.")
	_expect(status_tray.custom_minimum_size.y == float(main.px(main.COMBAT_STATUS_ICON_SIZE)), "Le plateau de statuts doit rester haut d'une seule ligne.")
	_expect(status_tray.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO, "Une deuxieme ligne de statuts doit activer le scroll automatique.")
	single_status_tray.free()
	illustrated_hand_card.free()
	hidden_hand_card.free()
	illustrated_discard.free()
	main.free()

	if failures.is_empty():
		print("CARD_HOVER_PREVIEW_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
