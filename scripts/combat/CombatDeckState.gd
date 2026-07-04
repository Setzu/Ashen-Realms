class_name CombatDeckState
extends RefCounted

var draw_pile: Array = []
var hand: Array = []
var discard_pile: Array = []
var permanents: Array = []
var resources: int = 0
var base_resources: int = 1
var hand_size: int = 5

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func setup(card_ids: Array, seed_value: int, starting_resources: int = 1, target_hand_size: int = 5) -> void:
	draw_pile = []
	for card_id in card_ids:
		draw_pile.append(String(card_id))
	hand = []
	discard_pile = []
	permanents = []
	resources = 0
	base_resources = max(0, starting_resources)
	hand_size = max(1, target_hand_size)
	_rng.seed = seed_value
	_shuffle_draw_pile()

func start_turn() -> int:
	resources = base_resources
	return draw_to(hand_size)

func draw_to(target_size: int) -> int:
	return draw(max(0, target_size - hand.size()))

func draw(amount: int) -> int:
	var drawn: int = 0
	for i in range(max(0, amount)):
		if draw_pile.is_empty():
			_reshuffle_discard()
		if draw_pile.is_empty():
			break
		hand.append(draw_pile.pop_back())
		drawn += 1
	return drawn

func move_to_discard(card_id: String) -> void:
	if card_id != "":
		discard_pile.append(card_id)

func move_to_permanents(card_id: String) -> void:
	if card_id != "":
		permanents.append(card_id)

func _reshuffle_discard() -> void:
	if discard_pile.is_empty():
		return
	draw_pile = discard_pile.duplicate()
	discard_pile.clear()
	_shuffle_draw_pile()

func _shuffle_draw_pile() -> void:
	for i in range(draw_pile.size() - 1, 0, -1):
		var swap_index: int = _rng.randi_range(0, i)
		var held: Variant = draw_pile[i]
		draw_pile[i] = draw_pile[swap_index]
		draw_pile[swap_index] = held
