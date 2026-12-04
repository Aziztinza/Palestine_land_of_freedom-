extends SceneTree

const DialogueControllerScript = preload("res://scripts/dialogue_controller.gd")

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    var controller = Node.new()
    controller.set_script(DialogueControllerScript)
    root.add_child(controller)

    var finished_speakers: Array[String] = []
    controller.dialogue_finished.connect(
        func(speaker_name: String) -> void:
            finished_speakers.append(speaker_name)
    )

    var lines := PackedStringArray(["السطر الأول", "السطر الثاني"])
    controller.start_dialogue("أمينة", lines)

    assert(controller.is_dialogue_active(), "Dialogue should become active after starting")
    assert(controller._line_index == 0, "Dialogue should start at the first line")

    controller.advance_dialogue()
    assert(controller.is_dialogue_active(), "Dialogue should remain active between lines")
    assert(controller._line_index == 1, "Advancing should show the next line")
    assert(finished_speakers.is_empty(), "Completion signal must not fire before the final line")

    controller.advance_dialogue()
    assert(not controller.is_dialogue_active(), "Dialogue should close after the final line")
    assert(finished_speakers.size() == 1, "Completion signal should fire exactly once")
    assert(finished_speakers[0] == "أمينة", "Completion signal should identify the speaker")

    controller.advance_dialogue()
    assert(finished_speakers.size() == 1, "Advancing an inactive dialogue must not emit again")

    print("Dialogue controller tests: PASS")
    controller.queue_free()
    quit(0)
