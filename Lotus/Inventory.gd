extends Node
## External UI for Ascension Sandbox 0.14.19, Windows, modern UI.
## Only uses nodes constructed by the game. No changes to the game or save files.

const L := preload("res://Lotus/Locale.gd")
const CraftPicker := preload("res://Lotus/CraftPicker.gd")
const ChroniclePin := preload("res://Lotus/ChroniclePin.gd")
const GAME_SCREEN := "res://src/Ui/GameScreen.cs"
const CELL := 68
const GAP := 6
const GOLD := Color("f4ce79")
const PAPER := Color("e1d6be")
const INK := Color("161320")
const RANKS := {"8a8590":"I", "79bb62":"II", "71a2db":"III", "b98cff":"IV", "e8c66e":"V", "f08a3a":"VI", "ff5a4a":"VII"}
# Ui.FoldHead translates the complete heading *with* its count, then uppercases
# it. Both catalogues can translate just the first word of the resulting title.
const RU_SECTIONS := {
    "MATERIALS":"Материалы", "SEEDS":"Семена", "PILLS":"Пилюли", "WEAPONS":"Оружие",
    "ARMOUR":"Доспехи", "TALISMANS":"Талисманы", "FORMATION DISKS":"Диски формаций",
    "ФОРМАЦИЯ DISKS":"Диски формаций", "PUPPETS":"Марионетки", "MANUALS":"Руководства",
    "ACCESSORIES":"Аксессуары", "TRADE GOODS":"Товары", "ESSENCE BLOOD":"Кровь родословной",
    "PROSTHETICS":"Протезы", "TOOLS":"Инструменты", "POISONS":"Яды",
    "HEAVEN TREASURES":"Небесные сокровища", "GU":"Гу", "BEAST EGGS":"Яйца зверей",
    "TOTEMS":"Тотемы", "ARTWORKS":"Произведения", "FOOD":"Еда", "SEALED RINGS":"Запечатанные кольца",
    "SOUL JARS":"Сосуды для душ", "ДУША JARS":"Сосуды для душ", "FLESH":"Плоть", "CURIOS":"Диковины",
    "CORES":"Ядра", "HERBS":"Травы", "ORES":"Руда", "JADES":"Нефрит", "WOODS":"Древесина",
    "PAPERS":"Бумага", "INKS":"Чернила", "TIMBER":"Брус", "INGOTS":"Слитки", "PLATES":"Пластины",
    "EXTRACTS":"Экстракты", "BLOOD ESSENCE":"Эссенция крови", "FLESH IRON":"Железо плоти",
    "ЭССЕНЦИЯ КРОВИ":"Эссенция крови", "КРОВАВАЯ ЭССЕНЦИЯ":"Эссенция крови",
    "SOUL PEARLS":"Жемчужины душ", "ДУША PEARLS":"Жемчужины душ", "BEAST SOUL PEARLS":"Жемчужины звериных душ"
}
var use_grid := true
var selected := ""
var pending := ""
var menu: CanvasLayer
var count_prefix := RegEx.create_from_string("^(\\d[\\d,]*)×\\s*")
var count_suffix := RegEx.create_from_string("×\\s*([\\d,]+)$")
var textures := {}

func _ready() -> void:
    get_tree().node_added.connect(_added)

func _added(node: Node) -> void:
    if node is Control and node.get_script():
        if node.get_script().resource_path == GAME_SCREEN:
            _pin.call_deferred(node.get_instance_id())
        elif node.has_method("BriefOf"):
            _picker.call_deferred(node.get_instance_id())
    if node is Label and node.name == &"KeyHint" and node.text == "Esc":
        # A key name, even when the game would translate it as "Выход".
        L.keep(node)
    if node is Button:
        if node.text.begins_with("Guide"):
            # The shortcut action is bound just after the button enters the tree.
            L.compact.call_deferred(node)
        elif node.has_meta("page_button") or node.text == "Clear":
            L.compact(node)
    # Observe the inventory page only. Equipment, shops and Classic stay native.
    if node is Label and node.text.begins_with("Storage Ring  ·  "):
        # The game attaches the scroll area and its column after the heading.
        for attempt in range(3):
            await get_tree().process_frame
            if not is_instance_valid(node) or not node.is_inside_tree():
                return
            var page := node.get_parent() as VBoxContainer
            if not page or page.has_node("LotusModes"):
                return
            for child in page.get_children():
                if child is ScrollContainer and child.get_child_count() and child.get_child(0) is VBoxContainer:
                    _page(page,child,child.get_child(0))
                    return

func _pin(id: int) -> void:
    var screen := instance_from_id(id) as Control
    if screen and screen.is_inside_tree():
        ChroniclePin.install(screen)

func _picker(id: int) -> void:
    var panel := instance_from_id(id) as Control
    if not panel or not panel.is_inside_tree():
        return
    var screen := panel.get_parent()
    if not screen.get_script() or screen.get_script().resource_path != GAME_SCREEN:
        return
    var tab := screen.get("current") as Control
    if tab and tab.get_script() and tab.get_script().resource_path == "res://src/Ui/Tabs/CraftingTab.cs":
        CraftPicker.install(panel, tab, self)

func _page(page: VBoxContainer, scroll: ScrollContainer, column: VBoxContainer) -> void:
    var entries: Array[Dictionary] = []
    var originals: Array[Control] = []
    var sections: Array[Button] = []
    for child in column.get_children():
        if not child is Control or not child.visible:
            continue
        if child is VBoxContainer and child.get_child_count()==2 and child.get_child(0) is Button and child.get_child(1) is HSeparator:
            var button := child.get_child(0) as Button
            if button.text.begins_with("▶") or button.text.begins_with("▼"):
                sections.append(button)
                originals.append(child)
                continue
        var before := entries.size()
        _collect(child,entries)
        if entries.size()>before:
            originals.append(child)
    _close()
    var view := VBoxContainer.new()
    view.name = "LotusView"
    view.add_theme_constant_override("separation",8)
    column.add_child(view)
    if not originals.is_empty():
        column.move_child(view, originals[0].get_index())
    # Keep both mode buttons in the fixed header, even with no matches.
    var bar := HBoxContainer.new()
    bar.name = "LotusModes"
    page.add_child(bar)
    page.move_child(bar,scroll.get_index())
    var grid := _button(L.t("Grid","Сетка"))
    var listing := _button(L.t("List","Список"))
    bar.add_child(grid)
    bar.add_child(listing)
    var hint := _label(L.t("  Hover for details    ·    Right-click for actions    ·    Ctrl-click to tick",
        "  Наведение — описание    ·    ПКМ — действия    ·    Ctrl + ЛКМ — отметить"),14,Color("bfb39f"))
    hint.clip_text = true
    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bar.add_child(hint)
    var folds := _flow()
    folds.name = "Sections"
    view.add_child(folds)
    # Keep both states in the same order. The game rebuilds the page after a toggle.
    for original in sections:
        var expanded := original.text.begins_with("▼")
        var tab := _button(("▼ " if expanded else "▶ ")+_section_caption(original.text))
        _style(tab,expanded)
        tab.disabled = original.disabled
        tab.tooltip_text = L.t(original.tooltip_text,"Свернуть раздел" if expanded else "Развернуть раздел")
        tab.pressed.connect(_invoke.bind(original))
        folds.add_child(tab)
    var flow := _flow()
    flow.name = "Cells"
    view.add_child(flow)
    var change := func(enabled: bool):
        if enabled != use_grid:
            scroll.scroll_vertical = 0
        use_grid = enabled
        view.visible = enabled and not originals.is_empty()
        hint.visible = view.visible
        folds.visible = folds.get_child_count()>0
        for c in originals:
            if is_instance_valid(c):
                c.visible = not enabled
        _style(grid,enabled)
        _style(listing,not enabled)
    grid.pressed.connect(change.bind(true))
    listing.pressed.connect(change.bind(false))
    var wanted := pending
    pending = ""
    var slots := {}
    for entry in entries:
        var tile := _tile(entry)
        flow.add_child(tile)
        slots[tile] = entry
        tile.gui_input.connect(_input_tile.bind(tile,entry,slots))
        if entry.key==wanted and use_grid:
            _show.call_deferred(tile,entry,slots)
    change.call(use_grid)
    view.tree_exiting.connect(_close)

func _section_caption(heading: String) -> String:
    var caption := heading.substr(1).strip_edges().trim_prefix("MATERIALS: ")
    if not L.ru():
        return caption.to_lower().capitalize()
    caption = caption.trim_prefix("МАТЕРИАЛЫ: ").strip_edges()
    var split := caption.rfind(" ")
    var count := ""
    if split>0 and caption.substr(split+1).replace(",","").is_valid_int():
        count = caption.substr(split)
        caption = caption.left(split).strip_edges().trim_suffix(":").trim_suffix(" ·")
    var title: String = RU_SECTIONS.get(caption,caption.to_lower().capitalize())
    return title+count

func _collect(node: Node, entries: Array[Dictionary]) -> void:
    var key := str(node.get_meta("anchor",""))
    if key.begins_with("item:") or key.begins_with("group:"):
        if not node.get_child_count() or not node.get_child(0) is HBoxContainer:
            return
        var head := node.get_child(0)
        var icon: TextureRect
        var title: RichTextLabel
        var check: CheckBox
        var price := ""
        var sub := ""
        for part in head.get_children():
            if part is TextureRect:
                icon = part
            elif part is CheckBox:
                check = part
            elif part is Label:
                price = part.text
            elif part is VBoxContainer and part.get_child_count():
                title = part.get_child(0) as RichTextLabel
                if part.get_child_count()>1:
                    var second := part.get_child(1)
                    if second is RichTextLabel:
                        sub = second.get_parsed_text().get_slice("  ·  ",0)
                    elif second is Label:
                        sub = L.game(second.text)
        if not icon or not icon.texture or not title:
            return
        # Count and state come from the original row. The displayed caption
        # may already contain translated text with a rearranged prefix.
        var heading := L.raw(title)
        var raw_name := heading.trim_prefix("▸").trim_prefix("▾").strip_edges()
        var name_line := title.get_parsed_text().trim_prefix("▸").trim_prefix("▾").strip_edges()
        if L.ru():
            name_line = name_line.replace("▸ ","").replace("▾ ","").replace("(equipped)","(надето)").replace("(locked)","(закреплено)")
        var group := key.begins_with("group:")
        var quantity := "1"
        var found := count_suffix.search(raw_name) if group else count_prefix.search(raw_name)
        if found:
            quantity = found.get_string(1).replace(",","")
        var details := name_line+"\n"+sub
        if not title.tooltip_text.is_empty():
            details += "\n\n"+L.game(title.tooltip_text)
        if not price.is_empty():
            details += "\n\n"+price.trim_suffix(" each")+L.t(" spirit stones"," дух. камней")
            if price.ends_with(" each"):
                details += L.t(" each"," за шт.")
        var mark := ""
        if group:
            var expanded := heading.begins_with("▾")
            mark = "−" if expanded else "+"
            if expanded:
                quantity = ""
            details += "\n"+(L.t("Click to collapse this group.","Нажмите, чтобы свернуть группу.") if expanded else
                L.t("Click to see individual items.","Нажмите, чтобы увидеть каждый предмет."))
        elif "(locked)" in raw_name or (check and check.tooltip_text.begins_with("Locked:")):
            mark = "◆"
        elif "(equipped)" in raw_name or (check and check.tooltip_text.begins_with("Worn or held:")):
            mark = L.t("E","Н")
        if check and check.button_pressed:
            mark = "✓"
        entries.append({"key":key, "row":node, "title":title, "icon":icon.texture, "count":quantity,
            "group":group, "check":check, "tip":details, "mark":mark,
            "heading":name_line, "raw_heading":raw_name})
        return
    # Grouped rows can contain several individual qualities inside a panel.
    if node is Container:
        for child in node.get_children():
            if child is Control and child.visible:
                _collect(child,entries)

func _box(fill: Color, edge: Color, width: int=1) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.border_color = edge
    box.set_border_width_all(width)
    box.set_corner_radius_all(4)
    box.set_content_margin_all(0)
    return box

func _flow() -> HFlowContainer:
    var flow := HFlowContainer.new()
    flow.add_theme_constant_override("h_separation",GAP)
    flow.add_theme_constant_override("v_separation",GAP)
    return flow

func _label(text: String, size: int, color: Color) -> Label:
    var label := Label.new()
    L.keep(label)
    label.text = text
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size",size)
    label.add_theme_color_override("font_color",color)
    label.add_theme_color_override("font_outline_color",Color("110f18"))
    label.add_theme_constant_override("outline_size",4)
    return label

func _button(text: String) -> Button:
    var btn := Button.new()
    L.keep(btn)
    btn.text = text
    btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    btn.custom_minimum_size = Vector2(84,32)
    btn.add_theme_font_size_override("font_size",15)
    btn.add_theme_color_override("font_hover_color",GOLD)
    btn.add_theme_color_override("font_disabled_color",Color("918796"))
    _style(btn,false)
    return btn

func _style(btn: Button, active: bool, danger: bool=false) -> void:
    btn.add_theme_color_override("font_color",Color("ffa898") if danger else GOLD if active else PAPER)
    for state in ["normal","hover","pressed","focus","disabled"]:
        var lit: bool = state in ["hover","pressed","focus"] or active
        var box := _box(Color("3b3024") if lit else Color("301e29") if danger else Color("211c2b"), GOLD if lit else Color("574c47"))
        box.content_margin_left = 10
        box.content_margin_right = 10
        btn.add_theme_stylebox_override(state,box)

func _tile(entry: Dictionary) -> Button:
    var tile := Button.new()
    L.keep(tile)
    tile.custom_minimum_size = Vector2(CELL,CELL)
    tile.tooltip_text = entry.tip
    tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    var texture := entry.icon as Texture2D
    var rid := texture.get_rid()
    if not textures.has(rid):
        var image := texture.get_image()
        textures[rid] = image.get_pixel(1,1) if image and image.get_width()>2 else GOLD
    var color: Color = textures[rid]
    tile.set_meta("rim",color)
    _highlight(tile,entry.key==selected)
    var sprite := TextureRect.new()
    var atlas := AtlasTexture.new()
    atlas.atlas = texture
    var border := texture.get_width()/14.0
    atlas.region = Rect2(border,border,border*12,border*12)
    sprite.texture = atlas
    sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.position = Vector2(10,10)
    sprite.size = Vector2(48,48)
    sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tile.add_child(sprite)
    var rank := _label(RANKS.get(color.to_html(false),""),13,color.lightened(.25))
    rank.position = Vector2(6,1)
    tile.add_child(rank)
    var count := _label(entry.count,16 if entry.count.length()<6 else 11,Color("fff7e6"))
    count.name = "Count"
    count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    count.position = Vector2(3,42)
    count.size = Vector2(59,23)
    tile.add_child(count)
    var mark: String = entry.mark
    if mark:
        var glyph := _label(mark,15,GOLD if mark=="◆" else Color("90e4ce"))
        glyph.position = Vector2(49,0)
        tile.add_child(glyph)
    return tile

func _highlight(tile: Button, enabled: bool) -> void:
    var shade: Color = tile.get_meta("rim")
    var face := Color("423522") if enabled else INK.lerp(shade,.10)
    tile.add_theme_stylebox_override("normal",_box(face,GOLD if enabled else shade.lerp(INK,.21),3 if enabled else 2))
    tile.add_theme_stylebox_override("hover",_box(face.lerp(shade,.21),GOLD if enabled else shade.lightened(.32),2))
    tile.add_theme_stylebox_override("pressed",_box(face.lerp(GOLD,.19),GOLD,3))
    tile.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,GOLD,2))

func _input_tile(event: InputEvent, tile: Button, entry: Dictionary, slots: Dictionary) -> void:
    if not event is InputEventMouseButton or not event.pressed or event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
        return
    tile.accept_event()
    if event.button_index==MOUSE_BUTTON_LEFT and event.ctrl_pressed:
        if entry.check and not entry.check.disabled:
            entry.check.set_deferred("button_pressed",not entry.check.button_pressed)
        return
    if entry.group:
        _expand.call_deferred(entry.title)
        return
    var right: bool = event.button_index==MOUSE_BUTTON_RIGHT
    selected = entry.key if right or entry.key!=selected else ""
    for other in slots:
        _highlight(other,slots[other].key==selected)
    if right:
        _request.call_deferred(tile,entry,slots)

func _expand(title: RichTextLabel) -> void:
    if not is_instance_valid(title) or not title.is_inside_tree():
        return
    var release := InputEventMouseButton.new()
    release.button_index = MOUSE_BUTTON_LEFT
    release.pressed = false
    title.gui_input.emit(release)

func _request(tile: Button, entry: Dictionary, slots: Dictionary) -> void:
    if not is_instance_valid(tile) or not tile.is_visible_in_tree():
        return
    if entry.row.find_children("*","MarginContainer",false,false).is_empty():
        # The original row creates its actions lazily and rebuilds the inventory.
        pending = entry.key
        _expand(entry.title)
    else:
        _show(tile,entry,slots)

func _invoke(original: Button) -> void:
    _close()
    if is_instance_valid(original) and original.is_inside_tree() and not original.disabled:
        original.pressed.emit()

func _close() -> void:
    if is_instance_valid(menu):
        menu.hide()
        menu.queue_free()
    menu = null

func _unhandled_key_input(event: InputEvent) -> void:
    if is_instance_valid(menu) and event.is_action_pressed("ui_cancel"):
        get_viewport().set_input_as_handled()
        _close()

func _show(tile: Button, entry: Dictionary, slots: Dictionary) -> void:
    if not is_instance_valid(tile) or not tile.is_inside_tree():
        return
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",2)
    for group in entry.row.find_children("*","HFlowContainer",true,false):
        if not group.get_child_count() or not group.get_child(0) is Label:
            continue
        var danger: bool = group.get_child(0).text=="Destroy"
        for original in group.get_children():
            if not original is Button or not original.visible:
                continue
            var caption := L.game(original.text)
            if L.ru():
                match original.text:
                    "Use": caption = "Использовать"
                    "Destroy": caption = "Уничтожить"
                    "Equip": caption = "Надеть"
                    "Unequip": caption = "Снять"
                    "Name it...": caption = "Дать название…"
            var action := _button(caption)
            action.disabled = original.disabled
            action.tooltip_text = L.game(original.tooltip_text)
            action.custom_minimum_size.x = 154
            action.alignment = HORIZONTAL_ALIGNMENT_LEFT
            _style(action,false,danger)
            action.pressed.connect(_invoke.bind(original))
            stack.add_child(action)
    _popup(tile,slots,stack)

func _popup(tile: Button, slots: Dictionary, stack: VBoxContainer) -> void:
    if stack.get_child_count()==0:
        stack.free()
        return
    _close()
    menu = CanvasLayer.new()
    menu.layer = 20
    tile.add_child(menu)
    var outside := Control.new()
    menu.add_child(outside)
    outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    outside.gui_input.connect(_outside.bind(tile,slots))
    var panel := PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    var frame := _box(Color("191521"),Color("b89147"))
    frame.set_content_margin_all(5)
    frame.shadow_color = Color(0,0,0,.60)
    frame.shadow_size = 6
    frame.shadow_offset = Vector2(2,3)
    panel.add_theme_stylebox_override("panel",frame)
    outside.add_child(panel)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    panel.add_child(scroll)
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(stack)
    var layout := _fit.bind(tile,panel,scroll,stack)
    # Wrapping the section bar moves the whole grid without changing the tile's
    # local rect. Follow its final screen position only while this menu is open.
    RenderingServer.frame_pre_draw.connect(layout)
    panel.tree_exiting.connect(func():
        if RenderingServer.frame_pre_draw.is_connected(layout):
            RenderingServer.frame_pre_draw.disconnect(layout))
    layout.call_deferred()

func _fit(tile: Button, panel: PanelContainer, scroll: ScrollContainer, stack: VBoxContainer) -> void:
    if not is_instance_valid(tile) or not is_instance_valid(panel) or not panel.is_inside_tree():
        return
    var screen := panel.get_parent().size as Vector2
    var bounds := tile.get_global_rect()
    var needed := stack.get_combined_minimum_size()
    var height := minf(needed.y,screen.y-32)
    scroll.custom_minimum_size = Vector2(needed.x+(20 if height<needed.y else 0),height)
    panel.size = scroll.custom_minimum_size+Vector2(10,10)
    var x := bounds.end.x+GAP
    var bag := tile.get_parent().get_global_rect() as Rect2
    if x+panel.size.x>bag.end.x and bounds.position.x>panel.size.x+GAP:
        x = bounds.position.x-panel.size.x-GAP
    panel.position = Vector2(clampf(x,10,maxf(10,screen.x-panel.size.x-10)),clampf(bounds.position.y,10,maxf(10,screen.y-panel.size.y-10)))

func _outside(event: InputEvent, current: Button, slots: Dictionary) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
        get_viewport().set_input_as_handled()
        _close()
        if event.button_index==MOUSE_BUTTON_RIGHT:
            for tile in slots:
                if tile!=current and tile.get_global_rect().has_point(event.position):
                    _input_tile(event,tile,slots[tile],slots)
                    break
