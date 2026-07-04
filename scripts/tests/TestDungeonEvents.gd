extends Node

const MAIN_SCRIPT: Script = preload("res://scripts/Main.gd")

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_tier_layouts()
	_test_new_dungeon_content()
	_test_dungeon_monster_uniqueness()
	_test_event_catalog_and_uniqueness()
	_test_encounter_building()
	_test_ambush_initiative()
	_test_special_event_rewards()
	_test_campfire_and_merchant()
	_test_event_windows()
	if failures.is_empty():
		print("DUNGEON_EVENT_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _test_tier_layouts() -> void:
	var expected_floors: Array[int] = [3, 3, 3, 5, 5, 5, 6, 6, 7]
	var expected_events: Array[int] = [0, 0, 0, 1, 1, 1, 2, 2, 3]
	for tier in range(1, 10):
		_expect(RunManager.dungeon_floor_count_for_tier(tier) == expected_floors[tier - 1], "Nombre de rencontres incorrect au palier %s" % tier)
		_expect(RunManager.dungeon_event_count_for_tier(tier) == expected_events[tier - 1], "Nombre d'evenements incorrect au palier %s" % tier)
	_expect(RunManager.dungeon_event_floor_positions(4) == [3], "Le palier 4 doit placer son evenement au milieu")
	_expect(RunManager.dungeon_event_floor_positions(7) == [2, 4], "Le palier 7 doit repartir ses evenements apres les rencontres 2 et 4")
	_expect(RunManager.dungeon_event_floor_positions(9) == [2, 4, 6], "Le palier 9 doit repartir ses trois evenements equitablement")

func _test_new_dungeon_content() -> void:
	_expect(ResourceLoader.exists(DungeonSelectScreen.DUNGEON_BG), "Le background de selection des donjons est introuvable")
	var expected_dungeons: Dictionary = {
		"dungeon_ashen_archives": 3,
		"dungeon_drowned_forges": 3,
		"dungeon_pale_king_gardens": 4
	}
	var monster_ids: Dictionary = {}
	for dungeon_id in expected_dungeons:
		var dungeon_data: Dictionary = GameData.dungeon(String(dungeon_id))
		_expect(not dungeon_data.is_empty(), "Nouveau donjon introuvable : " + String(dungeon_id))
		_expect(int(dungeon_data.get("difficulty", 0)) == int(expected_dungeons[dungeon_id]), "Palier incorrect pour " + String(dungeon_id))
		_expect(ResourceLoader.exists(String(dungeon_data.get("illustration", ""))), "Illustration de donjon introuvable : " + String(dungeon_id))
		for encounter_value in dungeon_data.get("encounters", []):
			monster_ids[String((encounter_value as Dictionary).get("monster_id", ""))] = true
		monster_ids[String(dungeon_data.get("boss_id", ""))] = true
	_expect(monster_ids.size() == 11, "Les trois nouveaux donjons doivent proposer onze ennemis distincts")
	for monster_id in monster_ids:
		var monster_data: Dictionary = GameData.monster(String(monster_id))
		_expect(not monster_data.is_empty(), "Ennemi introuvable : " + String(monster_id))
		_expect(ResourceLoader.exists(String(monster_data.get("illustration", ""))), "Illustration d'ennemi introuvable : " + String(monster_id))
	_expect(GameData.is_dungeon_tier_completed_with(4, ["dungeon_pale_king_gardens"]), "Un donjon verrouille ne doit pas bloquer l'achevement du palier 4")
	var chapel: Dictionary = GameData.dungeon("dungeon_fallen_chapel")
	var chapel_ids: Array[String] = []
	for encounter_value in chapel.get("encounters", []):
		chapel_ids.append(String((encounter_value as Dictionary).get("monster_id", "")))
	chapel_ids.append(String(chapel.get("boss_id", "")))
	_expect(chapel_ids == ["monster_cracked_bell_bearer", "monster_glass_penitent", "monster_voiceless_choir"], "La Chapelle Dechue doit contenir le Porte-Cloches, le Penitent de Verre et le Choeur Sans Voix en boss")

func _test_dungeon_monster_uniqueness() -> void:
	var owner_by_monster_id: Dictionary = {}
	for dungeon_value in GameData.dungeons:
		var dungeon_data: Dictionary = dungeon_value as Dictionary
		var dungeon_id: String = String(dungeon_data.get("id", ""))
		var local_ids: Dictionary = {}
		for encounter_value in dungeon_data.get("encounters", []):
			var monster_id: String = String((encounter_value as Dictionary).get("monster_id", ""))
			_expect(monster_id != "" and not local_ids.has(monster_id), "Rencontre dupliquee dans " + dungeon_id + " : " + monster_id)
			local_ids[monster_id] = true
		var boss_id: String = String(dungeon_data.get("boss_id", ""))
		if boss_id != "":
			_expect(not local_ids.has(boss_id), "Le boss est aussi utilise comme rencontre dans " + dungeon_id)
			local_ids[boss_id] = true
		for monster_id_value in local_ids:
			var monster_id: String = String(monster_id_value)
			_expect(not owner_by_monster_id.has(monster_id), "Monstre partage entre deux donjons : " + monster_id)
			owner_by_monster_id[monster_id] = dungeon_id
		if not bool(dungeon_data.get("locked", false)):
			if bool(dungeon_data.get("tutorial", false)):
				_expect((dungeon_data.get("encounters", []) as Array).is_empty(), "Le tutoriel doit utiliser uniquement son Effigie finale")
				continue
			var expected_normal_count: int = RunManager.dungeon_floor_count_for_tier(int(dungeon_data.get("difficulty", 1))) - 1
			_expect((dungeon_data.get("encounters", []) as Array).size() == expected_normal_count, "Nombre de rencontres uniques incorrect dans " + dungeon_id)

func _test_event_catalog_and_uniqueness() -> void:
	_expect(GameData.dungeon_events.size() == 4, "Le catalogue doit contenir quatre evenements")
	var probabilities: Dictionary = {}
	for event_value in GameData.dungeon_events:
		var event_data: Dictionary = event_value as Dictionary
		probabilities[String(event_data.get("id", ""))] = int(event_data.get("probability", 0))
		_expect(ResourceLoader.exists(String(event_data.get("illustration", ""))), "Illustration d'evenement introuvable : " + String(event_data.get("id", "")))
	_expect(probabilities == {"campfire": 40, "ambush": 30, "merchant": 20, "eclipse_herald": 10}, "Les probabilites d'evenement sont incorrectes")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7321
	for sample in range(100):
		var chosen: Array = RunManager._pick_unique_dungeon_events(3, rng)
		var ids: Dictionary = {}
		for event_value in chosen:
			ids[String((event_value as Dictionary).get("id", ""))] = true
		_expect(chosen.size() == 3 and ids.size() == 3, "Un meme evenement a ete tire deux fois dans un donjon")

func _test_encounter_building() -> void:
	RunManager.modifier = {}
	for tier in range(1, 10):
		var encounter_pool: Array = []
		for encounter_index in range(RunManager.dungeon_floor_count_for_tier(tier) - 1):
			encounter_pool.append({"monster_id": "test_monster_%s_%s" % [tier, encounter_index], "reward": 0})
		RunManager.dungeon = {
			"difficulty": tier,
			"encounters": encounter_pool,
			"boss_id": "monster_crypt_lord",
			"base_reward": 1
		}
		RunManager._build_encounters()
		_expect(RunManager.encounters.size() == RunManager.dungeon_floor_count_for_tier(tier), "Construction incorrecte du donjon de palier %s" % tier)
		var built_ids: Dictionary = {}
		for encounter_value in RunManager.encounters:
			built_ids[String((encounter_value as Dictionary).get("monster_id", ""))] = true
		_expect(built_ids.size() == RunManager.encounters.size(), "Un monstre a ete recycle dans le donjon de palier %s" % tier)
		_expect(RunManager.scheduled_events.size() == RunManager.dungeon_event_count_for_tier(tier), "Planification incorrecte des evenements du palier %s" % tier)

func _test_ambush_initiative() -> void:
	GameData.monsters_by_id["test_ambusher"] = {
		"id": "test_ambusher", "nom": "Embusqueur", "pv": 20, "attaque": 0, "armure": 0,
		"patterns": [{"type": "attaque", "valeur": 7}]
	}
	RunManager.active = true
	RunManager.encounter_index = 0
	RunManager.encounters = [{"monster_id": "test_ambusher"}]
	RunManager.hero = {"id": "test_hero", "nom": "Test"}
	RunManager.deck = {"cards": ["proto_strike"]}
	RunManager.hero_max_hp = 30
	RunManager.hero_hp = 30
	RunManager.hero_attack = 0
	RunManager.hero_armor_base = 2
	RunManager.hero_statuses = []
	RunManager.item_slots = ["", "", ""]
	RunManager._start_encounter({"monster_id": "test_ambusher", "ambush": true})
	_expect(RunManager.hero_hp == 25, "L'ennemi d'embuscade doit agir avant le premier tour du heros")
	_expect(RunManager.enemy_pattern_index == 1, "L'initiative d'embuscade ne doit jouer qu'un tour ennemi initial")
	RunManager.active = false
	GameData.monsters_by_id.erase("test_ambusher")

func _test_special_event_rewards() -> void:
	RunManager.active = true
	RunManager.dungeon = {"difficulty": 4, "obole_reward": 0}
	RunManager.encounters = [{"monster_id": "monster_ash_thrall"}]
	RunManager.encounter_index = 0
	RunManager.current_encounter_is_event = true
	RunManager.current_event = GameData.dungeon_event("eclipse_herald").duplicate(true)
	RunManager.active_encounter = {"monster_id": "monster_eclipse_herald", "reward": 1, "token_reward": 1}
	RunManager.enemy_hp = 0
	RunManager.reward_claimed = false
	RunManager.vestiges_earned = 0
	RunManager.oboles_earned = 0
	RunManager.event_tokens_earned = 0
	RunManager.modifier = {}
	RunManager._check_combat_end()
	_expect(RunManager.current_encounter_reward == 1 and RunManager.vestiges_earned == 1, "Le Heraut doit octroyer un Vestige")
	_expect(RunManager.current_encounter_token_reward == 1 and RunManager.event_tokens_earned == 1, "Le Heraut doit octroyer un jeton de donjon")
	RunManager.active = false

func _test_campfire_and_merchant() -> void:
	RunManager.hero_max_hp = 100
	RunManager.hero_hp = 40
	RunManager.current_encounter_is_event = false
	RunManager._start_dungeon_event(GameData.dungeon_event("campfire"))
	_expect(RunManager.hero_hp == 100 and RunManager.campfire_healed == 60, "Le feu de camp doit restaurer integralement les PV")
	RunManager.hero_attack = 0
	RunManager.hero_armor_base = 0
	RunManager.hero_max_hp = 100
	RunManager.hero_hp = 75
	RunManager.item_slots = ["", "", ""]
	RunManager.oboles_earned = 100
	RunManager.merchant_inventory = [{"card_id": "dague_de_braise", "cost": 75, "bought": false}]
	_expect(RunManager.purchase_merchant_item("dague_de_braise"), "L'achat d'un objet disponible doit reussir")
	_expect(RunManager.oboles_earned == 25 and String(RunManager.item_slots[0]) == "dague_de_braise", "Le marchand doit debiter les Oboles et equiper l'objet")
	_expect(not RunManager.purchase_merchant_item("dague_de_braise"), "Un objet deja achete ne doit pas pouvoir l'etre deux fois")

func _test_event_windows() -> void:
	var main = MAIN_SCRIPT.new()
	add_child(main)
	RunManager.dungeon = GameData.dungeon("dungeon_ashen_plain").duplicate(true)
	RunManager.current_event = GameData.dungeon_event("campfire").duplicate(true)
	RunManager.campfire_healed = 12
	RunManager.hero_hp = 42
	RunManager.hero_max_hp = 50
	main._show_dungeon_event()
	_expect(main.content.get_child_count() >= 3, "La fenetre dediee du feu de camp ne s'affiche pas")
	RunManager.current_event = GameData.dungeon_event("merchant").duplicate(true)
	RunManager.merchant_inventory = [{"card_id": "dague_de_braise", "cost": 75, "bought": false}]
	main._show_dungeon_event()
	_expect(main.content.get_child_count() >= 3, "La fenetre dediee du marchand ne s'affiche pas")
	RunManager.current_event = GameData.dungeon_event("ambush").duplicate(true)
	main._show_dungeon_event()
	_expect(main.content.get_child_count() >= 3, "L'illustration dediee de l'embuscade ne s'affiche pas")
	main.free()

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
