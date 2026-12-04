extends SceneTree

const QuestManagerScript = preload("res://scripts/quest_manager.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var manager = QuestManagerScript.new()
    root.add_child(manager)

    assert(manager.get_active_id() == "village_arrival", "First quest should be village arrival")
    assert(not manager.complete_quest("meet_amina"), "NPC quest must not skip the arrival quest")
    assert(manager.complete_quest("village_arrival"), "Arrival quest should complete")
    assert(manager.get_active_id() == "meet_amina", "Meeting Amina should become active second")
    assert(not manager.complete_quest("supply_box"), "Supply quest must not skip the NPC quest")
    assert(manager.complete_quest("meet_amina"), "Meeting Amina should complete")
    assert(manager.get_active_id() == "supply_box", "Supply quest should become active third")
    assert(manager.complete_quest("supply_box"), "Supply quest should complete")
    assert(manager.get_active_id() == "", "No active quest should remain")
    assert(manager.get_completed_ids().size() == 3, "All three quest IDs should be saved")
    
    var restored = QuestManagerScript.new()
    root.add_child(restored)
    restored.restore_completed(manager.get_completed_ids())
    assert(restored.get_active_id() == "", "Restored completed quest list should preserve completion")
    
    print("Quest progression tests: PASS")
    manager.queue_free()
    restored.queue_free()
    quit(0)
