class_name RestaurantSaveStore
extends RefCounted
## Two alternating JSON slots. An interrupted write leaves the other slot intact.

const VERSION: int = 1
const MAX_FILE_SIZE: int = 65536

var _prefix: String
var _generation: int = 0
var _active_slot: int = -1
var _blocked: bool = false
var _block_reason: String = ""


func _init(prefix: String = "user://restaurant_save") -> void:
	_prefix = prefix


func load_latest(validator: Callable) -> Dictionary:
	_generation = 0
	_active_slot = -1
	_blocked = false
	_block_reason = ""
	var found_file: bool = false
	var best: Dictionary = {}
	for slot: int in range(2):
		if FileAccess.file_exists(_slot_path(slot)):
			found_file = true
		var candidate: Dictionary = _read_slot(slot)
		if candidate.is_empty():
			continue
		# Never overwrite a save produced by a newer version of the game.
		if _whole_number(candidate.get("version"), 0, 2147483647) and int(candidate["version"]) > VERSION:
			_blocked = true
			_block_reason = "Save de versão mais recente"
			continue
		if not _whole_number(candidate.get("version"), VERSION, VERSION):
			continue
		if not _whole_number(candidate.get("generation"), 1, 2147483646):
			continue
		var payload: Variant = candidate.get("state")
		if not payload is Dictionary or not validator.call(payload):
			continue
		var generation: int = int(candidate["generation"])
		if generation > _generation:
			_generation = generation
			_active_slot = slot
			best = payload
	if found_file and best.is_empty() and not _blocked:
		_blocked = true
		_block_reason = "Nenhum save válido; arquivos preservados"
	return best


func write_state(state: Dictionary, validator: Callable) -> bool:
	if _blocked or not validator.call(state) or _generation >= 2147483646:
		return false
	var next_slot: int = 0 if _active_slot != 0 else 1
	var next_generation: int = _generation + 1
	var record: Dictionary = {
		"version": VERSION,
		"generation": next_generation,
		"state": state,
	}
	var file := FileAccess.open(_slot_path(next_slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(record))
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		return false

	# Verify the new slot before making it the active checkpoint.
	var verified: Dictionary = _read_slot(next_slot)
	if not _whole_number(verified.get("version"), VERSION, VERSION) or not _whole_number(verified.get("generation"), next_generation, next_generation):
		return false
	var payload: Variant = verified.get("state")
	if not payload is Dictionary or not validator.call(payload):
		return false
	_active_slot = next_slot
	_generation = next_generation
	return true


func is_blocked() -> bool:
	return _blocked


func get_block_reason() -> String:
	return _block_reason


func _slot_path(slot: int) -> String:
	return "%s_%d.json" % [_prefix, slot]


func _read_slot(slot: int) -> Dictionary:
	var file := FileAccess.open(_slot_path(slot), FileAccess.READ)
	if file == null:
		return {}
	if file.get_length() > MAX_FILE_SIZE:
		file.close()
		return {}
	var source: String = file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(source) != OK or not parser.data is Dictionary:
		return {}
	return parser.data


static func _whole_number(value: Variant, lower: int, upper: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return is_finite(number) and number >= lower and number <= upper and floorf(number) == number
