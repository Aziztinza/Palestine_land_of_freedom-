extends CanvasLayer

signal start_requested

var menu_root: Control
var title_label: Label
var subtitle_label: Label
var start_button: Button
var language_button: Button
var settings_button: Button
var exit_button: Button
var settings_panel: PanelContainer
var settings_quality: OptionButton
var is_english := false

func _ready() -> void:
    _build_menu()
    show_menu()

func _style_panel(panel: PanelContainer, color: Color, border_color: Color) -> void:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border_color
    style.set_border_width_all(2)
    style.set_corner_radius_all(18)
    style.content_margin_left = 24
    style.content_margin_right = 24
    style.content_margin_top = 22
    style.content_margin_bottom = 22
    panel.add_theme_stylebox_override("panel", style)

func _style_button(button: Button, highlighted: bool = false) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.38, 0.055, 0.045, 0.96) if highlighted else Color(0.075, 0.065, 0.058, 0.96)
    normal.border_color = Color(0.83, 0.59, 0.20) if highlighted else Color(0.48, 0.39, 0.28)
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(16)
    normal.content_margin_left = 18
    normal.content_margin_right = 18
    normal.content_margin_top = 12
    normal.content_margin_bottom = 12
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.52, 0.09, 0.055) if highlighted else Color(0.15, 0.12, 0.095)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    button.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
    button.add_theme_font_size_override("font_size", 23)
    button.custom_minimum_size = Vector2(0, 62)

func _build_menu() -> void:
    menu_root = Control.new()
    menu_root.name = "MenuRoot"
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(menu_root)

    var shade := ColorRect.new()
    shade.color = Color(0.025, 0.025, 0.035, 0.43)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_STOP
    menu_root.add_child(shade)

    var panel := PanelContainer.new()
    panel.name = "MainMenuPanel"
    panel.anchor_left = 0.56
    panel.anchor_top = 0.13
    panel.anchor_right = 0.95
    panel.anchor_bottom = 0.88
    _style_panel(panel, Color(0.055, 0.045, 0.038, 0.78), Color(0.68, 0.49, 0.22))
    menu_root.add_child(panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 14)
    panel.add_child(layout)

    title_label = Label.new()
    title_label.text = "فلسطين: أرض الحرية"
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 35)
    title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.62))
    layout.add_child(title_label)

    subtitle_label = Label.new()
    subtitle_label.text = "Palestine: Land of Freedom"
    subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle_label.add_theme_font_size_override("font_size", 18)
    subtitle_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
    layout.add_child(subtitle_label)

    var separator := HSeparator.new()
    layout.add_child(separator)

    start_button = Button.new()
    start_button.text = "▶  بدء اللعبة"
    _style_button(start_button, true)
    start_button.pressed.connect(func() -> void: start_requested.emit())
    layout.add_child(start_button)

    language_button = Button.new()
    language_button.text = "◎  اختيار اللغة: العربية"
    _style_button(language_button)
    language_button.pressed.connect(_toggle_language)
    layout.add_child(language_button)

    settings_button = Button.new()
    settings_button.text = "⚙  الإعدادات"
    _style_button(settings_button)
    settings_button.pressed.connect(_toggle_settings)
    layout.add_child(settings_button)

    exit_button = Button.new()
    exit_button.text = "⏻  الخروج"
    _style_button(exit_button)
    exit_button.pressed.connect(func() -> void: get_tree().quit())
    layout.add_child(exit_button)

    settings_panel = PanelContainer.new()
    settings_panel.visible = false
    _style_panel(settings_panel, Color(0.07, 0.06, 0.05, 0.98), Color(0.55, 0.43, 0.25))
    layout.add_child(settings_panel)

    var settings_box := VBoxContainer.new()
    settings_box.add_theme_constant_override("separation", 8)
    settings_panel.add_child(settings_box)

    var settings_title := Label.new()
    settings_title.text = "إعدادات العرض"
    settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    settings_title.add_theme_font_size_override("font_size", 19)
    settings_box.add_child(settings_title)

    settings_quality = OptionButton.new()
    settings_quality.add_item("جودة متوازنة")
    settings_quality.add_item("جودة مرتفعة")
    settings_quality.add_item("أداء أفضل")
    settings_quality.selected = 0
    settings_box.add_child(settings_quality)

func _toggle_language() -> void:
    is_english = not is_english
    if is_english:
        title_label.text = "Palestine: Land of Freedom"
        subtitle_label.text = "A story of place, people and hope"
        start_button.text = "▶  Start Game"
        language_button.text = "◎  Language: English"
        settings_button.text = "⚙  Settings"
        exit_button.text = "⏻  Exit"
    else:
        title_label.text = "فلسطين: أرض الحرية"
        subtitle_label.text = "Palestine: Land of Freedom"
        start_button.text = "▶  بدء اللعبة"
        language_button.text = "◎  اختيار اللغة: العربية"
        settings_button.text = "⚙  الإعدادات"
        exit_button.text = "⏻  الخروج"

func _toggle_settings() -> void:
    settings_panel.visible = not settings_panel.visible

func show_menu() -> void:
    menu_root.visible = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_menu() -> void:
    menu_root.visible = false
