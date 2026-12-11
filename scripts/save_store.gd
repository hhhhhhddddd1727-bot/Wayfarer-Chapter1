extends RefCounted
class_name AdventureSaveStore

const VERSION := 5
var path := "user://wayfarer-save.json"
var last_message := ""
var from_backup := false

func decode(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {}
	var file := FileAccess.open(file_path,FileAccess.READ)
	if file==null or file.get_length()>2097152:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text())!=OK:
		return {}
	var envelope: Variant = parser.data
	if not envelope is Dictionary or not AdventureSessionState.number(envelope.get("version",0),1,VERSION,true):
		return {}
	var payload: Variant = envelope.get("payload")
	if not payload is String or payload.sha256_text()!=envelope.get("checksum",""):
		return {}
	if parser.parse(payload)!=OK:
		return {}
	var state: Variant = parser.data
	if not state is Dictionary:
		return {}
	if envelope.version==1: state = AdventureSessionState.migrate_v1(state)
	if envelope.version<3: state = AdventureSessionState.migrate_chapter(state)
	if envelope.version<4: state = AdventureSessionState.migrate_v4(state)
	if envelope.version<5: state = AdventureSessionState.migrate_v5(state)
	return state

func read_latest() -> Dictionary:
	from_backup = false
	var state := decode(path)
	if not state.is_empty():
		last_message = "Saved journey loaded."
		return state
	state = decode(path+".bak")
	if not state.is_empty():
		from_backup = true
		last_message = "Recovered the previous valid save."
		return state
	last_message = "No valid save found. Missing, damaged or incompatible saves leave your journey unchanged."
	return {}

func write(state: Dictionary) -> bool:
	var directory := ProjectSettings.globalize_path(path.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		last_message = "Cannot create the save folder."
		return false
	var payload := JSON.stringify(state)
	var envelope := {"version":VERSION,"payload":payload,"checksum":payload.sha256_text()}
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:
		last_message = "Cannot write the save file."
		return false
	file.store_string(JSON.stringify(envelope))
	file.flush()
	file.close()
	if decode(path+".tmp").is_empty():
		last_message = "Save verification failed. Previous save retained."
		return false
	if not decode(path).is_empty():
		var copied := DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".bak"))
		if copied!=OK:
			last_message = "Cannot preserve the previous save. Nothing overwritten."
			return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
	last_message = "Journey saved." if result==OK else "Cannot replace the save file. Previous save retained."
	return result==OK
