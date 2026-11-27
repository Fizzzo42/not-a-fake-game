class_name LocalSaveBackend
extends SaveBackend
## Stores the save as JSON in user:// (IndexedDB in the browser, app data on desktop/mobile).
## Keeps one backup copy so a broken write never loses progress.

const PATH := "user://save.json"
const BACKUP := "user://save.bak.json"

func load_data() -> Dictionary:
	for p in [PATH, BACKUP]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f:
				var parsed = JSON.parse_string(f.get_as_text())
				if parsed is Dictionary:
					return parsed
	return {}

func save_data(data: Dictionary) -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(BACKUP))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "", false))
		f.close()
