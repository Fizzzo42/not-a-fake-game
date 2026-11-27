class_name OnlineSaveBackend
extends SaveBackend
## FUTURE: online accounts / cloud sync. Not used yet (the game is offline-only for now).
## Plan:
##  - POST /api/session {player_id, device}          -> token (anonymous account bound to the local player id)
##  - GET  /api/save, PUT /api/save {schema, data}   -> cloud copy; resolve conflicts by `updated_at` + max(stars)
##  - POST /api/results [sync.pending events]        -> server re-simulates RunSim with the recorded choices
##                                                      (deterministic) before accepting leaderboard scores
## The local backend stays as the cache; this class would wrap it and flush `sync.pending` when online.

var local := LocalSaveBackend.new()

func load_data() -> Dictionary:
	return local.load_data()

func save_data(data: Dictionary) -> void:
	local.save_data(data)

func is_online() -> bool:
	return false
