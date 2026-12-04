extends SceneTree
# Plays the prototype quest with simulated input and saves screenshots to user://shots.
# Run (needs a display, e.g. xvfb): godot --path . --script res://tests/playthrough.gd

var main_node: Node
var shot_dir := "user://shots"

func _initialize() -> void:
    DirAccess.make_dir_recursive_absolute(shot_dir)
    main_node = load("res://main.tscn").instantiate()
    root.add_child(main_node)
    call_deferred("_run")

func _frames(n: int) -> void:
    for i in n:
        await process_frame

func _shot(name: String) -> void:
    await _frames(3)
    var img := root.get_viewport().get_texture().get_image()
    img.save_png("%s/%s.png" % [shot_dir, name])

func _press_e() -> void:
    var ev := InputEventKey.new()
    ev.keycode = KEY_E
    ev.physical_keycode = KEY_E
    ev.pressed = true
    Input.parse_input_event(ev)
    await _frames(2)
    ev = ev.duplicate()
    ev.pressed = false
    Input.parse_input_event(ev)
    await _frames(2)

func _fail(msg: String) -> void:
    push_error("PLAYTHROUGH FAIL: " + msg)
    print("Playthrough: FAIL - ", msg)
    quit(1)

func _run() -> void:
    await _frames(5)
    var qm = main_node.quest_manager
    var player = main_node.player
    await _shot("01_start")
    if qm.get_active_id() != "village_arrival": return _fail("start quest")
    # walk to the square marker
    player.global_position = Vector3(0, 0.1, -7.0)
    await _frames(10)
    if qm.get_active_id() != "meet_amina": return _fail("did not reach square")
    await _shot("02_square_reached")
    # talk to Amina
    player.global_position = main_node.village_npc.global_position + Vector3(0, 0, 2.0)
    await _frames(3)
    await _press_e()
    if not main_node.dialogue_controller.is_dialogue_active(): return _fail("dialogue did not start")
    await _shot("03_dialogue")
    while main_node.dialogue_controller.is_dialogue_active():
        await _press_e()
    await _frames(3)
    if qm.get_active_id() != "supply_box": return _fail("amina quest not completed")
    await _shot("04_after_dialogue")
    # supply box
    player.global_position = main_node.supply_box.global_position + Vector3(0, 0.1, 1.5)
    await _frames(3)
    await _press_e()
    await _frames(3)
    if qm.get_active_id() != "": return _fail("supply box not collected")
    await _shot("05_completed")
    print("Playthrough: PASS")
    quit(0)
