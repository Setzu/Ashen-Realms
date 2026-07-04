class_name StatusSystem
extends RefCounted

static func apply(statuses: Array, definition: Dictionary, owner_id: String, value: int = -1, duration: int = -1, source_owner_id: String = "") -> StatusEffect:
	if definition.is_empty():
		return null
	var resolved_source_owner_id: String = owner_id if source_owner_id.is_empty() else source_owner_id
	if resolved_source_owner_id != owner_id:
		var receive_context: Dictionary = dispatch(statuses, "on_before_status_received", {
			"incoming_status_id": String(definition.get("id", "")),
			"source_owner_id": resolved_source_owner_id,
			"target_owner_id": owner_id,
			"status_prevented": false
		})
		if bool(receive_context.get("status_prevented", false)):
			return null
	var status_id: String = String(definition.get("id", ""))
	var management: String = String(definition.get("gestion", "independent"))
	if management == "unique":
		for existing in statuses:
			if existing is StatusEffect and (existing as StatusEffect).id == status_id:
				(existing as StatusEffect).refresh_from(definition, owner_id, value, duration)
				_dispatch_single(existing as StatusEffect, "on_apply", {})
				return existing as StatusEffect
	var effect: StatusEffect = StatusEffect.from_definition(definition, owner_id, value, duration)
	statuses.append(effect)
	_dispatch_single(effect, "on_apply", {})
	return effect

static func dispatch(statuses: Array, callback_name: String, context: Dictionary = {}) -> Dictionary:
	var result: Dictionary = context.duplicate(true)
	for item in statuses.duplicate():
		if not (item is StatusEffect):
			continue
		var effect: StatusEffect = item as StatusEffect
		_dispatch_single(effect, callback_name, result)
		if effect.duration_tick == callback_name and effect.remaining_turns > 0:
			effect.remaining_turns -= 1
	_prune(statuses)
	return result

static func value_for(statuses: Array, status_id: String) -> int:
	var total: int = 0
	for item in statuses:
		if item is StatusEffect and (item as StatusEffect).id == status_id:
			total += (item as StatusEffect).value
	return total

static func has(statuses: Array, status_id: String) -> bool:
	for item in statuses:
		if item is StatusEffect and (item as StatusEffect).id == status_id:
			return true
	return false

static func remove(statuses: Array, status_id: String) -> int:
	if status_id == "":
		return 0
	var kept: Array = []
	var removed: int = 0
	for item in statuses:
		if item is StatusEffect and (item as StatusEffect).id == status_id:
			_dispatch_single(item as StatusEffect, "on_expire", {})
			removed += 1
		else:
			kept.append(item)
	statuses.clear()
	statuses.append_array(kept)
	return removed

static func _apply_operation(effect: StatusEffect, operation: Dictionary, result: Dictionary) -> void:
	if not _condition_matches(operation, result):
		return
	var operation_name: String = String(operation.get("operation", ""))
	var amount: int = _operation_amount(effect, operation)
	match operation_name:
		"modify_attack":
			result["attack"] = int(result.get("attack", 0)) + amount
		"modify_defense":
			result["defense"] = int(result.get("defense", 0)) + amount
		"modify_incoming_damage":
			result["damage"] = int(result.get("damage", 0)) + amount
		"absorb_damage":
			var current_damage = int(result.get("damage", 0))
			if current_damage > 0:
				var absorbed = min(current_damage, effect.value)
				result["damage"] = current_damage - absorbed
				effect.value -= absorbed
				if effect.value <= 0:
					effect.remaining_turns = 0
		"modify_cost":
			result["cost"] = int(result.get("cost", 0)) + amount
		"prevent_attack":
			result["attack_prevented"] = true
		"prevent_status":
			result["status_prevented"] = true
		"damage_owner":
			result["self_damage"] = int(result.get("self_damage", 0)) + max(0, amount)
		"expire":
			effect.remaining_turns = 0

static func _operation_amount(effect: StatusEffect, operation: Dictionary) -> int:
	var amount_value: Variant = operation.get("amount", "value")
	if typeof(amount_value) == TYPE_INT or typeof(amount_value) == TYPE_FLOAT:
		return int(amount_value)
	match String(amount_value):
		"-value":
			return -effect.value
		"value":
			return effect.value
		_:
			return int(String(amount_value)) if String(amount_value).is_valid_int() else 0

static func _condition_matches(operation: Dictionary, context: Dictionary) -> bool:
	match String(operation.get("condition", "always")):
		"damage_positive":
			return int(context.get("damage_taken", context.get("damage", 0))) > 0
		"damage_dealt_positive":
			return int(context.get("damage_dealt", 0)) > 0
		"attack_performed":
			return bool(context.get("attack_performed", false))
		"attack_received":
			return bool(context.get("attack_received", false))
		_:
			return true

static func _dispatch_single(effect: StatusEffect, callback_name: String, context: Dictionary) -> void:
	var operations: Array = effect.callbacks.get(callback_name, []) as Array
	for operation_value in operations:
		_apply_operation(effect, operation_value as Dictionary, context)

static func _prune(statuses: Array) -> void:
	var remaining: Array = []
	for item in statuses:
		if not (item is StatusEffect):
			continue
		var effect: StatusEffect = item as StatusEffect
		if effect.is_expired():
			_dispatch_single(effect, "on_expire", {})
		else:
			remaining.append(effect)
	statuses.clear()
	statuses.append_array(remaining)
