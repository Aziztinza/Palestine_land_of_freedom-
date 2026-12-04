extends Node

signal dialogue_finished(speaker_name: String)

var _speaker_name := ""
var _lines: PackedStringArray = []
var _line_index := 0
var _active := false
var _panel: PanelContainer
var _speaker_label: Label
var _line_label: Label
var _hint_label: Label

func _ready() -> void:
    _build_ui()

func is_dialogue_active() -> bool:
    return _active

func start_dialogue(speaker_name: String, lines: PackedStringArray) -> void:
    if lines.is_empty():
        return
    _speaker_name = speaker_name
    _lines = lines
    _line_index = 0
    _active = true
    _panel.visible = true
    _show_current_line()

func advance_dialogue() -> void:
    if not _active:
        return
    _line_index += 1
    if _line_index >= _lines.size():
        _active = false
        _panel.visible = false
        dialogue_finished.emit(_speaker_name)
        return
    _show_current_line()

func _show_current_line() -> void:
    _speaker_label.text = _speaker_name
    _line_label.text = _lines[_line_index]
    _hint_label.text = "اضغط E للمتابعة"

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    layer.name = "DialogueLayer"
    add_child(layer)

    _panel = PanelContainer.new()
    _panel.name = "DialoguePanel"
    _panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    _panel.offset_left = 24
    _panel.offset_top = -178
    _panel.offset_right = -24
    _panel.offset_bottom = -20
    _panel.visible = false
    layer.add_child(_panel)

    var layout := VBoxContainer.new()
    _panel.add_child(layout)

    _speaker_label = Label.new()
    _speaker_label.add_theme_font_size_override("font_size", 21)
    layout.add_child(_speaker_label)

    _line_label = Label.new()
    _line_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    _line_label.custom_minimum_size = Vector2(0, 64)
    _line_label.add_theme_font_size_override("font_size", 17)
    layout.add_child(_line_label)

    _hint_label = Label.new()
    _hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    _hint_label.add_theme_font_size_override("font_size", 13)
    layout.add_child(_hint_label)
