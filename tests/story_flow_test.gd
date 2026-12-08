extends SceneTree
# Boots the real main scene, picks a story path, checks the NPC dialogue, then checks that
# the continue flow starts the game. Fails (exit 1) on any problem.
func _f(n: int) -> void:
    for i in n: await process_frame
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    DirAccess.remove_absolute("user://palestine_save.json")
    DirAccess.remove_absolute("user://player_profile.cfg")
    var main = load("res://main.tscn").instantiate()
    root.add_child(main)
    await _f(6)
    var ok := true
    main._on_start_requested()
    await _f(4)
    if not main.profile_layer.visible:
        printerr("FAIL: story screen not shown"); ok = false
    main._select_story_path("counterpart")
    await _f(4)
    if not main.game_started:
        printerr("FAIL: game did not start after choosing a path"); ok = false
    var first := String(main.village_npc.get("dialogue_lines")[0])
    print("LINE0: ", first)
    if first.find("لا أعرفك") < 0:
        printerr("FAIL: story path did not change dialogue"); ok = false
    main.save_manager.save_game(main.player.global_position, ([] as Array[String]), "counterpart")
    main._pause_to_menu()
    await _f(2)
    main._on_start_requested()
    await _f(4)
    if not main.game_started:
        printerr("FAIL: continue did not start the game"); ok = false
    DirAccess.remove_absolute("user://palestine_save.json")
    DirAccess.remove_absolute("user://player_profile.cfg")
    print("Story flow test: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
