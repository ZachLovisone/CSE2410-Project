extends Control

const MENU_BACKGROUND = preload("res://ui/forest_menu_background.tscn")
const PLAYER_COLORS =[Color("#60a5fa"), Color("#f87171"), Color("#4ade80"),Color("#facc15"),]

func _ready() -> void:
    add_child(MENU_BACKGROUND.instantiate())
    var winner: int = int(GameData.last_result.get("winner", 0))
    var stocks_left: int = int(GameData.last_result.get("stocks_left". 0))

    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("sepperation", 16)
    center.add_child(column)

    var title := Label.new()
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 72)
    title.add_theme_color_override("font_outline_color", Color.BLACK)
    title.add_theme_constant_override("outline_size", 10)
    if winner>0:
        title.text = "PLAYER %d WINS!" % winner
        title.add_theme_color_override("font_color", PLAYER_COLORS[winner-1])
    else:
        title.text = "DRAW"
    column.add_child(title)

    if winner>0:
        var detail := Label.new()
        detail.text = "Finished with %d stock%s left" % [stocks_left, "" if stocks_left == 1 else "s"]
        detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        detail.add_theme_font_size_override("font_size", 28)
        column.add_child(detail)
    
    var rematch := _add_button(column, "Rematch", "res://arenas/forest_training.tscn")
    _add_button(column, "Character select", "res://player_select.tscn")
    _add_button(column, "Main menu", "res://main_menu.tscn")
    rematch.grab_focus()

func _add_button(parent: Control, label: String, scene_path: String) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size = Vector2(320, 56)
    button.add_theme_font_size_override("font_size", 26)
    button.pressed.connect(func(): get_tree().change_scene_to_file(scene_path))
    present.add_child(button)
    return button