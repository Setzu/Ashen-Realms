extends Node

var failures: Array[String] = []

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_deck_state()
	_test_enemy_data()
	_test_new_enemy_roles()
	_test_vfx_resolution()
	_test_bone_crypt_balance()
	_test_brain_sacrifices()
	_test_pilot_turn()
	if failures.is_empty():
		print("ENEMY_CARD_AI_TESTS_OK")
		get_tree().quit(0)
		return
	for failure in failures:
		push_error(failure)
	get_tree().quit(1)

func _test_deck_state() -> void:
	var state: CombatDeckState = CombatDeckState.new()
	state.setup(["a", "b", "c"], 12345, 1, 5)
	_expect(state.start_turn() == 3, "CombatDeckState doit piocher tout le deck disponible.")
	_expect(state.hand.size() == 3, "La main doit contenir les trois cartes piochées.")
	state.discard_pile = state.hand.duplicate()
	state.hand.clear()
	_expect(state.draw_to(2) == 2, "La défausse doit etre remelangée quand la pioche est vide.")
	_expect(state.hand.size() == 2 and state.draw_pile.size() == 1, "Le remelange doit conserver toutes les cartes.")

func _test_enemy_data() -> void:
	_expect(GameData.enemy_cards.size() == 35, "Les trente-cinq cartes ennemies doivent etre chargées.")
	_expect(GameData.enemy_decks.size() == 13, "Un deck doit exister pour chacun des treize monstres.")
	for monster_value in GameData.monsters:
		var monster: Dictionary = monster_value as Dictionary
		var deck_id: String = String(monster.get("deck_id", ""))
		var brain_id: String = String(monster.get("role_id", ""))
		_expect(GameData.enemy_deck_cards(deck_id).size() == 20, "%s doit posseder un deck de vingt cartes." % monster.get("nom", monster.get("id", "Monstre")))
		_expect(not GameData.role(brain_id).is_empty(), "%s doit posseder un role valide." % monster.get("nom", monster.get("id", "Monstre")))

func _test_new_enemy_roles() -> void:
	var corrupteur: Dictionary = GameData.monster("monster_crypt_lord")
	var clerc: Dictionary = GameData.monster("monster_glass_penitent")
	var necromancien: Dictionary = GameData.monster("monster_morvane_bone_bishop")
	var herald: Dictionary = GameData.monster("monster_eclipse_herald")
	_expect(String(corrupteur.get("role_id", "")) == "corrupteur", "Le Seigneur de la Crypte doit referencer le role Corrupteur.")
	_expect(String(clerc.get("role_id", "")) == "clerc", "Le Penitent de Verre doit referencer le role Clerc.")
	_expect(String(necromancien.get("role_id", "")) == "necromancien", "Morvane doit referencer le role Necromancien.")
	_expect(String(herald.get("role_id", "")) == "equilibre", "Le Heraut doit réferencer le role Equilibre.")
	var balanced_profile: Dictionary = GameData.role("equilibre")
	var balanced_weights: Dictionary = balanced_profile.get("weights", {}) as Dictionary
	for key in ["damage", "defense", "healing", "draw", "resource", "buff", "control", "permanent"]:
		_expect(float(balanced_weights.get(key, 0.0)) >= 1.0 and float(balanced_weights.get(key, 0.0)) <= 1.15, "Le role Equilibre favorise excessivement " + String(key) + ".")

	var status_cards: int = 0
	for card_id_value in GameData.enemy_deck_cards("enemy_deck_crypt_lord"):
		if _enemy_card_has_effect(String(card_id_value), "statut"):
			status_cards += 1
	_expect(status_cards >= 17, "Le deck Corrupteur doit appliquer des Statuts avec la grande majorite de ses cartes.")

	var healing_cards: int = 0
	var cleric_damage_cards: int = 0
	for card_id_value in GameData.enemy_deck_cards("enemy_deck_glass_penitent"):
		var card_id: String = String(card_id_value)
		if _enemy_card_has_effect(card_id, "soin"):
			healing_cards += 1
		if _enemy_card_has_effect(card_id, "degats"):
			cleric_damage_cards += 1
	_expect(healing_cards >= 8, "Le deck Clerc doit etre fortement specialise dans les soins.")
	_expect(cleric_damage_cards >= 10, "Le Clerc doit conserver assez de cartes offensives pour gagner.")

	var drain_cards: int = 0
	for card_id_value in GameData.enemy_deck_cards("enemy_deck_morvane"):
		var card_id: String = String(card_id_value)
		if _enemy_card_has_effect(card_id, "degats") and _enemy_card_has_effect(card_id, "soin"):
			drain_cards += 1
	_expect(drain_cards >= 14, "Le deck Necromancien doit principalement infliger des blessures tout en se soignant.")

	var context: Dictionary = {
		"hero_hp": 40,
		"hero_max_hp": 40,
		"hero_defense": 7,
		"enemy_hp": 30,
		"enemy_max_hp": 40,
		"enemy_attack": 5,
		"enemy_defense": 0
	}
	_expect(_chosen_enemy_card(["enemy_affliction_burst", "enemy_frosted_doom"], 3, context, "corrupteur") == "enemy_frosted_doom", "Le Corrupteur doit preferer un Statut lorsque les degats sont contenus.")
	_expect(_chosen_enemy_card(["enemy_cleric_smite", "enemy_cleric_mend"], 2, context, "clerc") == "enemy_cleric_mend", "Le Clerc blesse doit prioriser son soin.")
	var full_health_context: Dictionary = context.duplicate(true)
	full_health_context["enemy_hp"] = full_health_context["enemy_max_hp"]
	_expect(_chosen_enemy_card(["enemy_cleric_smite", "enemy_cleric_mend"], 2, full_health_context, "clerc") == "enemy_cleric_smite", "Le Clerc en pleine sante doit attaquer pour pouvoir gagner.")
	_expect(_chosen_enemy_card(["enemy_soul_siphon", "enemy_death_mark"], 2, context, "necromancien") == "enemy_soul_siphon", "Le Necromancien blesse doit prioriser son drain de vie.")

func _enemy_card_has_effect(card_id: String, expected_type: String) -> bool:
	var card: Dictionary = GameData.combat_card(card_id)
	for group_name in ["effets", "effets_persistants", "effects", "persistentEffects"]:
		for effect_value in card.get(group_name, []):
			if String((effect_value as Dictionary).get("type", "")).to_lower() == expected_type:
				return true
	return false

func _test_vfx_resolution() -> void:
	var previous_enemy: Dictionary = RunManager.enemy
	RunManager.enemy = {}
	_expect(RunManager.resolve_card_vfx(GameData.card("proto_strike")) == "magic", "Un Sort joueur sans VFX explicite doit utiliser magic.")
	_expect(RunManager.resolve_card_vfx({"type": "Arme", "side": "player"}) == "slash", "Une Arme sans VFX explicite doit utiliser slash.")
	_expect(RunManager.resolve_card_vfx({"type": "Sort", "side": "enemy", "vfx": "impact"}) == "impact", "Le VFX explicite d'une carte ennemie doit etre respecte.")
	_expect(RunManager.resolve_card_vfx(GameData.combat_card("enemy_ash_swipe")) == "slash", "Une attaque ennemie sans VFX explicite doit utiliser slash.")
	RunManager.enemy = previous_enemy

func _chosen_enemy_card(card_ids: Array, resources: int, context: Dictionary, brain_id: String) -> String:
	var state: CombatDeckState = CombatDeckState.new()
	state.setup([], 71, 1, 5)
	state.hand = card_ids.duplicate()
	state.resources = resources
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 71
	var plan: Dictionary = EnemyUtilityBrain.new().choose_action(state, context, GameData.role(brain_id), rng)
	var card_index: int = int(plan.get("card_index", -1))
	return String(state.hand[card_index]) if card_index >= 0 and card_index < state.hand.size() else ""

func _test_bone_crypt_balance() -> void:
	var crypt: Dictionary = GameData.dungeon("dungeon_bone_crypt")
	var ash_plain: Dictionary = GameData.dungeon("dungeon_ashen_plain")
	var initiation: Dictionary = GameData.dungeon("dungeon_initiation")
	_expect(int(crypt.get("difficulty", 0)) == int(ash_plain.get("difficulty", -1)), "La Crypte des Os doit rester au palier de la Plaine des Cendres.")
	var crypt_ids: Array[String] = _dungeon_monster_ids(crypt)
	var initiation_ids: Array[String] = _dungeon_monster_ids(initiation)
	_expect(crypt_ids == ["monster_ossuary_stalker", "monster_marrowshell_sentinel", "monster_morvane_bone_bishop"], "La Crypte des Os doit utiliser son propre trio de monstres.")
	for monster_id in crypt_ids:
		_expect(not initiation_ids.has(monster_id), "La Crypte des Os ne doit reutiliser aucun ennemi du donjon d'Initiation.")
	var ash_ids: Array[String] = _dungeon_monster_ids(ash_plain)
	for index in range(min(crypt_ids.size(), ash_ids.size())):
		var crypt_hp: int = int(GameData.monster(crypt_ids[index]).get("pv", 0))
		var ash_hp: int = int(GameData.monster(ash_ids[index]).get("pv", 0))
		_expect(abs(crypt_hp - ash_hp) <= 2, "Les PV de la Crypte des Os doivent rester proches de ceux de la Plaine des Cendres.")

func _dungeon_monster_ids(dungeon: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for encounter_value in dungeon.get("encounters", []):
		ids.append(String((encounter_value as Dictionary).get("monster_id", "")))
	ids.append(String(dungeon.get("boss_id", "")))
	return ids

func _test_brain_sacrifices() -> void:
	var state: CombatDeckState = CombatDeckState.new()
	state.setup([], 77, 1, 5)
	state.hand = ["enemy_cinder_crush", "enemy_ash_swipe", "enemy_ember_hook"]
	state.resources = 1
	var context: Dictionary = {
		"hero_hp": 30,
		"hero_max_hp": 30,
		"hero_defense": 0,
		"enemy_hp": 22,
		"enemy_max_hp": 22,
		"enemy_attack": 5,
		"enemy_defense": 0
	}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var plan: Dictionary = EnemyUtilityBrain.new().choose_action(state, context, GameData.role("berserker"), rng)
	_expect(String(plan.get("type", "")) == "play", "Le brain doit proposer une carte a jouer.")
	if int(plan.get("card_index", -1)) == 0:
		_expect((plan.get("sacrifice_indices", []) as Array).size() == 2, "Le sort a 3 doit sacrifier deux cartes avec une seule ressource disponible.")

func _test_pilot_turn() -> void:
	RunManager.active = true
	RunManager.hero = {"nom": "Heros de test", "pv": 40, "attaque": 4, "armure": 0}
	RunManager.hero_max_hp = 40
	RunManager.hero_hp = 40
	RunManager.hero_attack = 4
	RunManager.hero_armor_base = 0
	RunManager.hero_armor_temp = 0
	RunManager.hero_statuses = []
	RunManager.enemy = GameData.monster("monster_ash_thrall").duplicate(true)
	RunManager.enemy_hp = int(RunManager.enemy.get("pv", 1))
	RunManager.enemy_armor = int(RunManager.enemy.get("armure", 0))
	RunManager.enemy_attack_bonus = 0
	RunManager.enemy_statuses = []
	RunManager._initialize_enemy_card_ai()
	_expect(RunManager.enemy_uses_card_ai(), "Le Serviteur des Cendres doit utiliser la nouvelle IA.")
	_expect(RunManager.enemy_deck_state.hand.size() == 5, "L'ennemi doit commencer la rencontre avec cinq cartes en main.")
	_expect(RunManager.enemy_deck_state.draw_pile.size() == 15, "La pioche ennemie doit contenir les quinze cartes restantes.")
	RunManager._execute_enemy_card_turn()
	_expect(not RunManager.enemy_action_events.is_empty(), "Le pilote doit produire au moins une action de carte.")
	var state: CombatDeckState = RunManager.enemy_deck_state
	var total_cards: int = state.draw_pile.size() + state.hand.size() + state.discard_pile.size() + state.permanents.size()
	_expect(total_cards == 20, "Les zones ennemies doivent conserver les vingt cartes du deck.")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
