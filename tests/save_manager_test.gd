extends SceneTree

const SaveManagerScript = preload("res://scripts/save_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var manager = SaveManagerScript.new()
    root.add_child(manager)

    var completed: Array[String] = ["village_arrival", "meet_amina"]
    var expected_position := Vector3(4.5, 0.0, -7.25)
    assert(manager.save_game(expected_position, completed, "community"), "Save should succeed")

    var restored: Dictionary = manager.load_game()
    assert(not restored.is_empty(), "Saved data should load")
    assert(int(restored.get("version", 0)) == 2, "Save format should be version 2")
    assert(str(restored.get("story_path", "")) == "community", "Story path should persist")
    assert(restored.get("completed_quests", []).size() == 2, "Quest progress should persist")

    var coords: Array = restored.get("player_position", [])
    assert(coords.size() == 3, "Player position should contain three coordinates")
    assert(is_equal_approx(float(coords[0]), expected_position.x), "Player X should persist")
    assert(is_equal_approx(float(coords[2]), expected_position.z), "Player Z should persist")

    var legacy_file := FileAccess.open("user://palestine_save.json", FileAccess.WRITE)
    assert(legacy_file != null, "Legacy save fixture should open")
    legacy_file.store_string(JSON.stringify({
        "version": 1,
        "player_position": [1.0, 2.0, 3.0],
        "completed_quests": ["village_arrival"]
    }))
    legacy_file.close()
    var migrated: Dictionary = manager.load_game()
    assert(int(migrated.get("version", 0)) == 2, "Version 1 saves should migrate")
    assert(str(migrated.get("story_path", "")) == "", "Legacy saves should have an empty story path")
    assert(migrated.get("completed_quests", []).size() == 1, "Legacy quest progress should be preserved")

    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://palestine_save.json"))
    print("Save manager tests: PASS")
    manager.queue_free()
    quit(0)
