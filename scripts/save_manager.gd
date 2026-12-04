extends Node
class_name SaveManager

const SAVE_PATH := "user://palestine_save.json"

func save_game(player_position: Vector3, completed_quests: Array[String]) -> bool:
    var payload := {
        "version": 1,
        "player_position": [player_position.x, player_position.y, player_position.z],
        "completed_quests": completed_quests,
        "saved_at": Time.get_datetime_string_from_system()
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Could not open save file for writing.")
        return false
    file.store_string(JSON.stringify(payload, "\t"))
    return true

func load_game() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return {}
    var parsed: Variant = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("Save data is invalid; starting a new session.")
        return {}
    if int(parsed.get("version", 0)) != 1:
        push_warning("Save version is not supported.")
        return {}
    return parsed
