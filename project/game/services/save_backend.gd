class_name SaveBackend
extends RefCounted
## Storage interface for the whole player blob (profile + progress + settings).
## LocalSaveBackend is used today; an online backend (accounts, cloud sync, leaderboards) only has to
## implement the same three methods - the rest of the game never touches files directly.

func load_data() -> Dictionary:
	return {}

func save_data(_data: Dictionary) -> void:
	pass

func is_online() -> bool:
	return false
