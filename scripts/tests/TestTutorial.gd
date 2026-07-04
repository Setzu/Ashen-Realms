extends Node

const MAIN_SCRIPT: Script = preload("res://scripts/Main.gd")

var failures: Array[String] = []
var saved_data: Dictionary
var saved_dungeon_id: String
var saved_deck_id: String
var saved_hero_id: String

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	saved_data = SaveManager.data.duplicate(true)
	saved_dungeon_id = RunManager.selected_dungeon_id
	saved_deck_id = RunManager.selected_deck_id
	saved_hero_id = RunManager.selected_hero_id
	_test_guided_run()
	_restore_state()
	_test_skip()
	_restore_state()
	if failures.is_empty():
		print("TUTORIAL_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _test_guided_run() -> void:
	var tokens_before: int = int(SaveManager.data.get("expedition_tokens", 0))
	RunManager.select_dungeon("dungeon_tutorial")
	_expect(RunManager.start_run(), "Le tutoriel doit pouvoir demarrer sans selection manuelle du deck")
	_expect(RunManager.is_tutorial_run(), "Le run doit etre identifie comme tutoriel")
	_expect(int(SaveManager.data.get("expedition_tokens", 0)) == tokens_before, "Le tutoriel ne doit consommer aucun jeton")
	_expect(RunManager.encounters.size() == 1 and String(RunManager.enemy.get("id", "")) == "monster_tutorial_effigy", "Le tutoriel doit contenir uniquement l'Effigie")
	_expect(RunManager.enemy_uses_card_ai() and RunManager.enemy_deck_state != null and RunManager.enemy_deck_state.hand.size() == 5, "L'Effigie doit piocher et jouer des cartes avec l'IA animee")
	_expect(RunManager.hand == TutorialController.STARTING_HAND, "La main initiale du tutoriel doit etre deterministe")
	_test_tutorial_overlay()

	var starting_hand_size: int = RunManager.hand.size()
	RunManager.play_card(_card_index("proto_strike"))
	_expect(RunManager.hand.size() == starting_hand_size and int(RunManager.tutorial_controller.step_index) == 0, "Une action hors consigne doit etre bloquee")

	RunManager.discard_card(_card_index("proto_hex"))
	_expect(int(RunManager.tutorial_controller.step_index) == 1 and RunManager.resources == 2, "La défausse guidée doit fournir une ressource")
	RunManager.play_card(_card_index("proto_dagger"))
	_expect(int(RunManager.tutorial_controller.step_index) == 2 and String(RunManager.equipment_slots.get("weapon", "")) == "proto_dagger", "La Dague doit etre equipee")
	_test_end_turn_highlight()
	RunManager.end_turn()
	_expect(int(RunManager.tutorial_controller.step_index) == 3, "La premiere fin de tour doit avancer le tutoriel")
	_expect(not RunManager.enemy_action_events.is_empty(), "L'ennemi doit jouer au moins une carte pendant son tour")
	RunManager.play_card(_card_index("proto_guard"))
	_expect(int(RunManager.tutorial_controller.step_index) == 4, "La Garde doit avancer le tutoriel")
	RunManager.end_turn()
	_expect(int(RunManager.tutorial_controller.step_index) == 5, "La seconde fin de tour doit avancer le tutoriel")
	RunManager.play_card(_card_index("proto_strike"))
	_expect(not RunManager.is_tutorial_guidance_active() and RunManager.tutorial_allows("discard", "n'importe_laquelle"), "Le combat doit devenir libre apres les six jalons")

	RunManager.enemy_hp = 0
	RunManager._check_combat_end()
	_expect(not RunManager.active and RunManager.victory, "Vaincre l'ennemi doit terminer le tutoriel")
	_expect(SaveManager.tutorial_status() == "completed" and SaveManager.is_dungeon_completed("dungeon_tutorial"), "La réussite du tutoriel doit etre sauvegardée")
	_expect(RunManager.vestiges_earned == 0 and RunManager.oboles_earned == 0 and RunManager.tier_token_reward == 0 and RunManager.tier_booster_reward == 0, "Le tutoriel ne doit fournir aucune recompense")

func _test_skip() -> void:
	RunManager.select_dungeon("dungeon_tutorial")
	_expect(RunManager.start_run(), "Le tutoriel doit pouvoir etre relancé")
	RunManager.skip_tutorial()
	_expect(not RunManager.active and RunManager.end_reason == "tutorial_skipped", "Passer doit quitter immediatement le tutoriel")
	_expect(SaveManager.tutorial_status() == "skipped" and SaveManager.is_dungeon_completed("dungeon_tutorial"), "Passer doit debloquer la suite et memoriser ce choix")

func _card_index(card_id: String) -> int:
	return RunManager.hand.find(card_id)

func _test_tutorial_overlay() -> void:
	var main: Control = MAIN_SCRIPT.new()
	add_child(main)
	main.draw_combat()
	var overlay: Node = main.find_child("TutorialOverlay", true, false)
	_expect(overlay != null, "Le combat tutoriel doit afficher le panneau de guidage")
	if overlay != null:
		_expect((overlay as Control).z_index > 1000, "Le panneau de guidage doit rester au-dessus du plateau")
	remove_child(main)
	main.free()

func _test_end_turn_highlight() -> void:
	var main: Control = MAIN_SCRIPT.new()
	add_child(main)
	main.draw_combat()
	var highlight: Node = main.find_child("TutorialEndTurnHighlight", true, false)
	_expect(highlight != null, "Le bouton sablier doit etre entoure en jaune quand la fin de tour est attendue")
	remove_child(main)
	main.free()

func _restore_state() -> void:
	if RunManager.active:
		RunManager.active = false
	SaveManager.data = saved_data.duplicate(true)
	RunManager.selected_dungeon_id = saved_dungeon_id
	RunManager.selected_deck_id = saved_deck_id
	RunManager.selected_hero_id = saved_hero_id

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
