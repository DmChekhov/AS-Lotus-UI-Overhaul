extends HBoxContainer
## Board slot chooser only. The game still owns the sort order, filters, preview
## and the action attached to each choice, including recipe planning at zero stock.
const L := preload("res://Lotus/Locale.gd")
const Materials := preload("res://Lotus/GatherWeights.gd")
const MARKER := ". Each choice says what the work would be with it here."
const GAP := 6
const WIDTH := 119
const ELEMENTS := {
    "Wood":"87d477", "Water":"71b8fc", "Earth":"e1b477", "Fire":"ff8662",
    "Metal":"d8d8e6", "Ice":"89e6e9", "Lightning":"c79bfa", "Wind":"95e6c6",
    "Yin":"afacec", "Yang":"ffd777", "Poison":"c1df75", "Blood":"fc7986"
}
# The chooser has no item textures. These small symbols identify a material
# family, with the tint matching the element printed just below.
const LEAF := [
    ".......++++.", "......+aa#+.", ".....+aa#a+.", ".....+a#a+..",
    ".+++.+#a+...", ".+#a++a+....", ".+a#a++.....", "..+a#a+.....",
    "...++#a+....", "....+a+.....", "...+a+......", "...++......."
]
const CORE := [
    "....++++....", "..++####++..", ".+##aaaaaa+.", ".+#aa++aaa+.",
    "+#aa+##+aaa+", "+#a+####+aa+", "+aa+####+ab+", "+aaa+##+abb+",
    ".+aaa++abb+.", ".+baaabbbb+.", "..++bbbb++..", "....++++...."
]
const STONE := [
    "............", ".....++++...", "...++##aa+..", "..+##a+aaa+.",
    ".+#aa+a+aa+.", ".+aa+aaa+ab+", "+#a+aaaaa+b+", "+a+aaabbb+b+",
    ".++abbbbb+..", "..++bbb++...", "....+++.....", "............"
]
static var use_grid := true
var ui
var rows: VBoxContainer
var help: Label
var original_help: String
var grid_button: Button
var list_button: Button
var grid: GridContainer
var queued := false
var details := {}
var icons := {}
var choice := RegEx.create_from_string("^([A-Za-z]+)-grade (.+) \\(([^,()]+), own ([0-9,]+)\\)$")

static func install(panel: Control, tab: Control, inventory: Node) -> void:
    var body := panel.get("Body") as VBoxContainer
    if not body or body.has_node("LotusCraftModes") or body.get_child_count() < 2:
        return
    var description := body.get_child(0) as Label
    var scroll := body.get_child(1) as ScrollContainer
    if not description or not description.text.contains(MARKER) or not scroll or not scroll.get_child_count():
        return
    var options := scroll.get_child(0) as VBoxContainer
    if not options:
        return
    var bar = new()
    bar.name = "LotusCraftModes"
    bar.ui = inventory
    bar.rows = options
    bar.help = description
    bar.original_help = description.text
    body.add_child(bar)
    body.move_child(bar, scroll.get_index())
    bar._build(tab)

func _build(tab: Control) -> void:
    grid_button = ui._button(L.t("Grid", "Сетка"))
    list_button = ui._button(L.t("List", "Список"))
    add_child(grid_button)
    add_child(list_button)
    grid_button.pressed.connect(_switch.bind(true))
    list_button.pressed.connect(_switch.bind(false))
    var hint: Label = ui._label(L.t("  Hover to preview the result   ·   Click to choose",
        "  Наведение — результат   ·   Щелчок — выбрать"), 14, Color("bfb39f"))
    hint.clip_text = true
    hint.size_flags_horizontal = SIZE_EXPAND_FILL
    add_child(hint)
    # Optional extra detail from the board's own material cards.
    for row in tab.find_children("*", "VBoxContainer", true, false):
        if not str(row.get_meta("anchor", "")).begins_with("material:"):
            continue
        var labels := row.find_children("*", "RichTextLabel", true, false)
        if labels.size() < 2:
            continue
        var title := L.raw(labels[0]).get_slice("× ", 1).strip_edges()
        var line := L.raw(labels[1]).get_slice("  (own ", 0)
        if title and line.begins_with("tier "):
            details[title] = line
    rows.child_entered_tree.connect(_schedule)
    rows.resized.connect(_fit)
    _refresh()

func _switch(enabled: bool) -> void:
    if use_grid != enabled:
        use_grid = enabled
        rows.get_parent().scroll_vertical = 0
        _refresh()

func _schedule(row: Node) -> void:
    # Search, category changes and pagination rebuild the native rows in place.
    if row != grid and not queued:
        queued = true
        _refresh.call_deferred()

func _refresh() -> void:
    queued = false
    if not is_instance_valid(rows) or not rows.is_inside_tree():
        return
    if is_instance_valid(grid) and grid.get_parent() == rows:
        rows.remove_child(grid)
        grid.queue_free()
    var entries: Array = []
    var recognized := true
    for row in rows.get_children():
        if not row is VBoxContainer:
            continue
        for button in row.find_children("*", "Button", true, false):
            if button.theme_type_variation != &"RowChoice":
                continue
            row.show()
            var parts := choice.search(button.text)
            if not parts or Materials.GRADES.find(parts.get_string(1)) < 1:
                recognized = false
            else:
                entries.append([row, button, parts])
            break
    # Never present a partial grid if a game update changes the format.
    grid_button.disabled = not recognized
    var display := use_grid and recognized
    ui._style(grid_button, display)
    ui._style(list_button, not display)
    if display:
        var role := original_help.get_slice(MARKER, 0)
        if role == "The heart: sets the work's element, and its aspects count ×1.5":
            role = L.t("The heart sets the element and boosts its aspects by 50%",
                "Сердцевина задаёт стихию и усиливает свои аспекты на 50%")
        elif role == "A feed: carries its element along its arrow into the next slot":
            role = L.t("A feed passes its element to the next slot along the arrow",
                "Подпитка передаёт свою стихию следующей ячейке по стрелке")
        help.text = role + "."
        help.tooltip_text = L.t("The filters and search on the recipe board also apply here.",
            "Здесь также действуют поиск и фильтры с доски рецепта.")
    else:
        help.text = original_help
        help.tooltip_text = ""
        return
    if entries.is_empty():
        return
    grid = GridContainer.new()
    grid.name = "LotusIngredients"
    grid.size_flags_horizontal = SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", GAP)
    grid.add_theme_constant_override("v_separation", GAP)
    rows.add_child(grid)
    rows.move_child(grid, entries[0][0].get_index())
    _fit()
    for entry in entries:
        entry[0].hide()
        grid.add_child(_tile(entry[1], entry[2]))

func _fit() -> void:
    if is_instance_valid(grid):
        grid.columns = maxi(1, floori((rows.size.x + GAP) / (WIDTH + GAP)))

func _tile(original: Button, parts: RegExMatch) -> Button:
    var grade := Materials.GRADES.find(parts.get_string(1))
    var item := parts.get_string(2)
    var element := parts.get_string(3)
    var count := parts.get_string(4)
    var title := parts.get_string(1) + "-grade " + item
    var rim := Color(ui.RANKS.keys()[grade - 1])
    var tone := Color(ELEMENTS.get(element, "e1d6be"))
    var tile := Button.new()
    L.keep(tile)
    tile.custom_minimum_size = Vector2(0, 110)
    tile.size_flags_horizontal = SIZE_EXPAND_FILL
    tile.disabled = original.disabled
    tile.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    tile.set_meta("rim", rim)
    ui._highlight(tile, false)
    tile.tooltip_text = L.game(title) + "  ·  " + L.game(element) + L.t("  ·  Owned: ", "  ·  В наличии: ") + count
    var line: String = details.get(title, "")
    var kind := line.get_slice(", ", 0).get_slice(" ", 2)
    var marker := ", " + element + " "
    if line.contains(marker):
        tile.tooltip_text += "\n" + L.game(line.get_slice(marker, 1))
    if original.tooltip_text:
        tile.tooltip_text += "\n\n" + L.game(original.tooltip_text)
    tile.pressed.connect(_select.bind(original))
    if item.ends_with(" Core"):
        kind = "core"
    elif not kind and Materials.WEIGHTS.Herb.get(grade, {}).has(item):
        kind = "herb"
    var icon := TextureRect.new()
    icon.texture = _icon(kind, tone)
    icon.texture_filter = TEXTURE_FILTER_NEAREST
    icon.mouse_filter = MOUSE_FILTER_IGNORE
    tile.add_child(icon)
    icon.set_anchors_preset(PRESET_CENTER_TOP)
    icon.offset_left = -18
    icon.offset_right = 18
    icon.offset_top = 5
    icon.offset_bottom = 41
    _line(tile, ui.RANKS.values()[grade - 1], 15, rim.lightened(.23), 4, 24, HORIZONTAL_ALIGNMENT_LEFT)
    _line(tile, count, 16, Color("fff3dc") if count != "0" else Color("f79081"), 21, 44, HORIZONTAL_ALIGNMENT_RIGHT)
    _line(tile, L.game(element), 13, tone, 41, 58)
    var caption := _line(tile, L.game(item), 13, ui.PAPER, 56, 108)
    caption.add_theme_constant_override("line_spacing", -3)
    caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    caption.max_lines_visible = 3
    caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    return tile

func _line(tile: Button, value: String, fs: int, color: Color, top: int, bottom: int,
        align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
    var label: Label = ui._label(value, fs, color)
    label.horizontal_alignment = align
    label.clip_text = true
    tile.add_child(label)
    label.set_anchors_preset(PRESET_TOP_WIDE)
    label.offset_left = 7
    label.offset_right = -7
    label.offset_top = top
    label.offset_bottom = bottom
    return label

func _icon(kind: String, tone: Color) -> Texture2D:
    var shape := "core" if kind == "core" else "herb" if kind == "herb" else "stone"
    var key := shape + tone.to_html()
    if not icons.has(key):
        var mask := CORE if shape == "core" else LEAF if shape == "herb" else STONE
        var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
        var colors := {"+":Color("0d0b14"), "#":tone.lightened(.56), "a":tone, "b":tone.darkened(.32)}
        for y in 12:
            for x in 12:
                var pixel: String = mask[y][x]
                if colors.has(pixel):
                    image.set_pixel(x, y, colors[pixel])
        icons[key] = ImageTexture.create_from_image(image)
    return icons[key]

func _select(original: Button) -> void:
    if is_instance_valid(original) and original.is_inside_tree() and not original.disabled:
        original.pressed.emit()
