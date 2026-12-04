extends SceneTree
# Takes screenshots of the running game (needs a display, e.g. xvfb). Output: user://shots/<tag>_N.png
# godot --path . --rendering-driver opengl3 --script res://tests/screenshots.gd -- tag

var tag := "shot"

func _frames(n: int) -> void:
    for i in n:
        await process_frame

func _shot(name: String) -> void:
    await _frames(4)
    DirAccess.make_dir_recursive_absolute("user://shots")
    root.get_viewport().get_texture().get_image().save_png("user://shots/%s_%s.png" % [tag, name])

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() > 0:
        tag = args[0]
    call_deferred("_run")

func _run() -> void:
    var main = load("res://main.tscn").instantiate()
    root.add_child(main)
    await _frames(6)
    await _shot("0_menu")
    if main.has_method("_start_game"):
        main._start_game()
    await _frames(8)
    await _shot("1_start")
    main.player.rotation.y = deg_to_rad(180.0)
    main.player.global_position = Vector3(0, 0.5, 4)
    await _frames(8)
    await _shot("2_village_road")
    main.player.rotation.y = deg_to_rad(90.0)
    main.player.global_position = Vector3(-4, 0.5, -10)
    await _frames(8)
    await _shot("3_near_house")
    main.player.rotation.y = 0.0
    main.player.global_position = main.village_npc.global_position + Vector3(0, 0.5, 5)
    await _frames(8)
    await _shot("4_amina")
    quit(0)
