class_name TutorialController
extends RefCounted

signal updated

const STEPS: Array[Dictionary] = [
	{
		"action": "discard",
		"card_id": "hex",
		"title": "1 / 6  CREER UNE RESSOURCE",
		"text": "Fais un clic droit sur Malefice pour le défausser. Sa valeur ajoute 1 ressource.",
	},
	{
		"action": "play",
		"card_id": "dague_noire",
		"title": "2 / 6  S'EQUIPER",
		"text": "Joue Dague Noire avec un clic gauche. Une Arme reste equipee et augmente ton Attaque.",
	},
	{
		"action": "end_turn",
		"card_id": "",
		"title": "3 / 6  TERMINER LE TOUR",
		"text": "A droite de ta main, clique sur le bouton au sablier pour terminer le tour. Ton heros attaque automatiquement, puis l'ennemi agit.",
	},
	{
		"action": "play",
		"card_id": "guard",
		"title": "4 / 6  SE PROTEGER",
		"text": "Joue Garde. Elle absorbera les prochaines blessures recues.",
	},
	{
		"action": "end_turn",
		"card_id": "",
		"title": "5 / 6  LIRE L'INTENTION",
		"text": "Clique à nouveau sur le bouton au sablier, puis observe les cartes jouées par l'ennemi et l'effet de ta Garde.",
	},
	{
		"action": "play",
		"card_id": "strike",
		"title": "6 / 6  JOUER UN SORT",
		"text": "Joue Frappe pour infliger directement des blessures.",
	},
]

const STARTING_HAND: Array[String] = [
	"hex",
	"dague_noire",
	"guard",
	"strike",
	"talisman_fendu",
]

var active: bool = false
var step_index: int = 0

func begin() -> void:
	active = true
	step_index = 0
	updated.emit()

func finish_guidance() -> void:
	active = false
	updated.emit()

func current_step() -> Dictionary:
	if not active or step_index < 0 or step_index >= STEPS.size():
		return {}
	return STEPS[step_index]

func expected_action() -> String:
	return String(current_step().get("action", ""))

func expected_card_id() -> String:
	return String(current_step().get("card_id", ""))

func allows(action: String, card_id: String = "") -> bool:
	if not active:
		return true
	if action != expected_action():
		return false
	return expected_card_id() == "" or expected_card_id() == card_id

func rejection_message() -> String:
	var step: Dictionary = current_step()
	return String(step.get("text", "Suis l'etape affichee pour poursuivre le tutoriel."))

func record(action: String, card_id: String = "") -> bool:
	if not allows(action, card_id):
		return false
	step_index += 1
	if step_index >= STEPS.size():
		finish_guidance()
	else:
		updated.emit()
	return true

func arrange_draw_pile(card_ids: Array) -> Array:
	var remaining: Array = card_ids.duplicate()
	for forced_id in STARTING_HAND:
		var index: int = remaining.find(forced_id)
		if index >= 0:
			remaining.remove_at(index)
	remaining.shuffle()
	# RunManager pioche avec pop_back : l'ordre force est donc empile a l'envers.
	for index in range(STARTING_HAND.size() - 1, -1, -1):
		remaining.append(STARTING_HAND[index])
	return remaining
