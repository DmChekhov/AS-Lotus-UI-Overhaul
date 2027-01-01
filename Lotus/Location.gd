extends Node
## Lotus Location. Reuse the game's live map, portraits and action callbacks.
## Only the modern F3 tab is observed, in the 0.14.19 Windows UI.

const TAB_PATH := "res://src/Ui/Tabs/LocationTab.cs"
const PORTRAIT := "res://src/Ui/Widgets/Portrait.cs"
const TILE := "res://src/Ui/Widgets/LandTile.cs"
const TRADE_BOARD := "res://src/Ui/Widgets/TradeBoard.cs"
const L := preload("res://Lotus/Locale.gd")
const MarketGrid := preload("res://Lotus/Market.gd")
const GatherFilters := preload("res://Lotus/Gather.gd")
const HereActions := preload("res://Lotus/HereActions.gd")
var market_tab: Control
const GOLD := Color("efca78")
const PAPER := Color("e2d7bf")
const DIM := Color("b1a38f")
const JADE := Color("8ed7c5")
const FETCH := &"_lotus_collecting"
const RETURN := &"_lotus_people"
const MAP_KEYS := {
    "danger, calm to deadly": ["Danger · calm to deadly", "Опасность от низкой до смертельной"],
    "qi, against the rest of the place": ["Qi compared to other tiles", "Относительный уровень ци"],
    "past this month's steps": ["Costs at least 1 month", "В пути не меньше месяца"],
    "a tribulation's scar": ["Tribulation scar", "След небесного испытания"],
    "a battle's scar": ["Battle scar", "След битвы"],
    "a point found": ["Discovered site", "Открытое место"],
    "something hidden (your eyes)": ["Hidden site spotted", "Замечен тайник"],
}

func _ready() -> void:
    get_tree().node_added.connect(_added)

func _is_script(n: Node, path: String) -> bool:
    return n != null and n.get_script() != null and n.get_script().resource_path == path

func _added(n: Node) -> void:
    # Several C# overlays have no script path in the export. Restrict this
    # to the Gather chooser in the modern game screen.
    if n is Control and n.get_script() and n.has_method("BriefOf") and n.get("Title")=="Gather" and _is_script(n.get_parent(),"res://src/Ui/GameScreen.cs"):
        _gather.call_deferred(n.get_instance_id())
        return
    if n is VBoxContainer and _is_script(n,TRADE_BOARD):
        _trade_board.call_deferred(n.get_instance_id())
        return
    if not n is VBoxContainer or not n.get_parent() is ScrollContainer:
        return
    var tab := n.get_parent().get_parent()
    if _is_script(tab,TAB_PATH) and not n.has_meta("_lotus_page"):
        n.set_meta("_lotus_page",true)
        _page.call_deferred(tab,n)

func _gather(id:int) -> void:
    var chooser:=instance_from_id(id) as Control
    if not chooser or not chooser.is_inside_tree() or not chooser.has_method("HeadTools"):
        return
    var body:=chooser.get("Body") as VBoxContainer
    if not body or not body.get_child_count():
        return
    var scroll:=body.get_child(-1) as ScrollContainer
    if not scroll or not scroll.get_child_count() or not scroll.get_child(0) is VBoxContainer:
        return
    var filters:=GatherFilters.new()
    filters.build(chooser,scroll.get_child(0))
    if not filters.get_parent():
        filters.free()

func _trade_board(id: int) -> void:
    # Returning to F3 can replace a temporary board before the end of the frame.
    var board := instance_from_id(id) as VBoxContainer
    if not is_instance_valid(board) or not board.is_inside_tree() or board.has_node("LotusMarket"):
        return
    var column := board.get_parent()
    var scroll := column.get_parent() as ScrollContainer
    var inline: bool = scroll and _is_script(scroll.get_parent(),TAB_PATH) and scroll.get_parent().get("section")=="Market"
    if not inline:
        if not is_instance_valid(market_tab) or not market_tab.is_visible_in_tree() or market_tab.get("section")!="Market":
            return
        var overlay: Node = board.get_parent()
        while overlay and not (overlay.get_script() and overlay.get_script().resource_path.ends_with("/TradeOverlay.cs")):
            overlay=overlay.get_parent()
        if not overlay:
            return
    var market := MarketGrid.new()
    market.name = "LotusMarket"
    board.add_child(market)
    market.build(board,scroll if inline else null)

func _page(tab: VBoxContainer, column: VBoxContainer) -> void:
    if not is_instance_valid(tab) or not is_instance_valid(column) or not column.is_inside_tree():
        return
    var scroll := column.get_parent() as ScrollContainer
    if not scroll or scroll.get_parent()!=tab or not column.get_child_count():
        return
    var tabs := column.get_child(0) as HFlowContainer
    if not tabs or not tabs.get_child_count() or not tabs.get_child(0).has_meta("page_button"):
        return
    var section := str(tab.get("section"))
    var people: Button
    for button in tabs.get_children():
        if button is Button and button.text.begins_with("People"):
            people = button

    # People is built lazily by the game. Collect the original rows in the same
    # deferred cycle, then restore Here before drawing. Never advance the world.
    var shelf: VBoxContainer
    if tab.has_meta(FETCH):
        tab.remove_meta(FETCH)
        if section=="People":
            shelf = VBoxContainer.new()
            shelf.name = "LotusSources"
            shelf.hide()
            add_child(shelf)
            for row in column.get_children():
                if row is VBoxContainer and row.has_meta("find_row"):
                    row.reparent(shelf,false)
            tab.set_meta(RETURN,shelf)
            tab.call("DevSection","Here")
            return
    if tab.has_meta(RETURN):
        shelf = tab.get_meta(RETURN) as VBoxContainer
        tab.remove_meta(RETURN)
        if section!="Here" and is_instance_valid(shelf):
            shelf.queue_free()
            shelf = null
    elif section=="Here" and people and not people.disabled and not people.text.ends_with("(0)") and tab.has_method("DevSection"):
        tab.set_meta(FETCH,true)
        tab.call("DevSection","People")
        return

    # This strip is a sibling of the scroll area so the wheel only moves the page.
    tabs.reparent(tab,false)
    tab.move_child(tabs,scroll.get_index())
    tabs.name = "LotusTabs"
    tabs.add_theme_constant_override("h_separation",5)
    for button in tabs.get_children():
        if button is Button:
            _smaller(button,"font_size",15)
            button.mouse_force_pass_scroll_events = false

    if section=="Here":
        HereActions.arrange(tab,column)
        _compact(column)
        _dashboard(tab,scroll,column,shelf,people)
    elif section=="Market":
        market_tab=tab
    elif section=="People":
        for row in column.get_children():
            if row is VBoxContainer and row.has_meta("find_row"):
                var action := _interact(row)
                if action:
                    _row_inputs(row,action)

func _smaller(control: Control, prop: String, limit: int) -> void:
    var old := control.get_theme_font_size(prop)
    if old>limit:
        control.add_theme_font_size_override(prop,limit)

func _compact(column: VBoxContainer) -> void:
    for group in column.get_children():
        if group is HFlowContainer:
            var tiles := false
            for b in group.get_children():
                if not b is Button:
                    continue
                if b.icon and b.custom_minimum_size.x>=100 and b.custom_minimum_size.y>=60:
                    tiles = true
                    b.custom_minimum_size = Vector2(110,HereActions.HEIGHT if group.has_meta("lotus_slots") else 60)
                    _smaller(b,"font_size",13)
                    b.add_theme_constant_override("icon_max_width",20)
                    b.add_theme_constant_override("v_separation",2)
                    for key in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
                        var style := b.get_theme_stylebox(key).duplicate() as StyleBox
                        if style:
                            style.content_margin_left=6
                            style.content_margin_right=6
                            style.content_margin_top=5
                            style.content_margin_bottom=5
                            b.add_theme_stylebox_override(key,style)
                else:
                    _smaller(b,"font_size",15)
            if tiles:
                group.add_theme_constant_override("h_separation",6)
                group.add_theme_constant_override("v_separation",6)
        elif group is RichTextLabel:
            _smaller(group,"normal_font_size",15)
        elif group is HBoxContainer:
            for label in group.get_children():
                if label is RichTextLabel:
                    _smaller(label,"normal_font_size",15)
        elif group is TextureRect and group.custom_minimum_size.y==112:
            group.custom_minimum_size.y=94

func _map_panel(column: Control) -> PanelContainer:
    for grid in column.find_children("*","GridContainer",true,false):
        if not grid.get_parent() is PanelContainer or not grid.get_child_count():
            continue
        var btn := grid.get_child(0)
        if btn is Button and btn.get_child_count() and _is_script(btn.get_child(0),TILE):
            return grid.get_parent()
    return null

func _dashboard(tab: VBoxContainer, scroll: ScrollContainer, column: VBoxContainer, shelf: VBoxContainer, people: Button) -> void:
    var map := _map_panel(column)
    if not map and not people:
        if shelf: shelf.queue_free()
        return
    var body := HBoxContainer.new()
    body.name = "LotusLocation"
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation",12)
    var idx := scroll.get_index()
    tab.add_child(body)
    tab.move_child(body,idx)
    scroll.reparent(body,false)
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var rail := VBoxContainer.new()
    rail.name = "LotusNearby"
    rail.add_theme_constant_override("separation",8)
    body.add_child(rail)
    var width := 266
    if map:
        var grid := map.get_child(0) as GridContainer
        var cells := grid.columns
        var edge := 84 if cells<=3 else 66
        width = maxi(width,8+cells*edge+3*(cells-1))
        for button in grid.get_children():
            button.custom_minimum_size = Vector2(edge,edge)
        map.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
        # Capture the game's neighbours before moving the map out of its section.
        var section := map.get_parent()
        var pos := map.get_index()
        var summary := section.get_child(pos-1) as RichTextLabel if pos>0 else null
        var legend := section.get_child(pos+1) as HFlowContainer if pos+1<section.get_child_count() else null
        map.reparent(rail,false)
        _map_notes(rail,grid,summary,legend)
    rail.custom_minimum_size.x=width
    if shelf:
        shelf.reparent(rail,false)
    if people:
        _people(rail,shelf,people)

func _map_notes(rail: VBoxContainer, grid: GridContainer, summary: RichTextLabel, legend: HFlowContainer) -> void:
    # Keep the location description intact if a different UI version changes the format.
    var steps: RegExMatch
    if summary:
        var pattern := RegEx.create_from_string("(?i)^Steps: ([0-9]+) of ([0-9]+) left this month")
        steps = pattern.search(L.raw(summary).rsplit("\n",true,1)[-1])
    var entries: Array[HBoxContainer] = []
    if legend:
        for row in legend.get_children():
            if not row is HBoxContainer or row.get_child_count()!=2 or not row.get_child(0) is Control or not row.get_child(1) is Label:
                entries.clear()
                break
            entries.append(row)
    if not steps and entries.is_empty():
        return
    var panel := PanelContainer.new()
    panel.name = "MapNotes"
    var style := _frame("191621","493d38")
    style.set_content_margin_all(7)
    panel.add_theme_stylebox_override("panel",style)
    rail.add_child(panel)
    var notes := VBoxContainer.new()
    notes.add_theme_constant_override("separation",1)
    panel.add_child(notes)
    if steps:
        var left := steps.get_string(1)
        var total := steps.get_string(2)
        var head := HBoxContainer.new()
        notes.add_child(head)
        var title := _label(L.t("Steps left this month","Шагов до конца месяца"),14,GOLD)
        title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        head.add_child(title)
        var count := _label(left+" / "+total,15,JADE if left!="0" else Color("e9997a"))
        count.clip_text=false
        count.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
        head.add_child(count)
        notes.add_child(_label(L.t("1 step per tile, even diagonally.","1 шаг на клетку, даже по диагонали."),13,PAPER))
        var heart := grid.get_child(-1) as Button
        var destination := heart.tooltip_text.to_lower() if heart else ""
        var advice := L.t("More danger, qi and loot deeper in.","В центре больше угроз, ци и добычи.")
        if "market square" in destination:
            advice = L.t("Danger drops toward the market.","Ближе к рынку безопаснее.")
        elif "the peak" in destination or "ancestral hall" in destination:
            advice = L.t("Safer and richer in qi at the heart.","В центре безопаснее и больше ци.")
        notes.add_child(_label(advice,13,DIM))
        L.keep(panel)
        panel.tooltip_text = L.t(
            "Monthly steps equal a quarter of your travel speed,\nadjusted for roads and limited to 1–10.\nBeyond your remaining steps, travel takes time.\nHover over a tile to see the cost before moving.",
            "За месяц можно пройти от 1 до 10 шагов.\nЗапас шагов равен четверти скорости пути с учётом дорог.\nКогда шаги закончатся, на переходы будет уходить время.\nНаведите курсор на клетку, чтобы узнать время в пути.")
        var split := summary.text.rfind("\n")
        if split>=0:
            summary.text=summary.text.left(split)
    if entries.is_empty():
        return
    if steps:
        notes.add_child(HSeparator.new())
    # Preserve the game's own markers, including conditional discoveries and scars.
    var keys := GridContainer.new()
    keys.columns=2
    keys.add_theme_constant_override("v_separation",1)
    keys.add_theme_constant_override("h_separation",8)
    notes.add_child(keys)
    for row in entries:
        var mark := row.get_child(0) as Control
        var caption := row.get_child(1) as Label
        mark.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
        mark.reparent(keys,false)
        var names: Array = MAP_KEYS.get(caption.text,[])
        L.keep(caption)
        caption.text=L.t(names[0],names[1]) if names else L.game(caption.text)
        caption.add_theme_font_size_override("font_size",13)
        caption.add_theme_color_override("font_color",PAPER)
        caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
        caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        caption.reparent(keys,false)
    legend.hide()
    legend.queue_free()

func _people(rail: VBoxContainer, shelf: VBoxContainer, people: Button) -> void:
    var heading := HBoxContainer.new()
    rail.add_child(heading)
    var title := _label(L.game(people.text),16,GOLD)
    title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    heading.add_child(title)
    var tip := _label(L.t("Right-click to interact","ПКМ — действия"),13,DIM)
    tip.clip_text = false
    tip.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
    tip.visible = shelf!=null and shelf.get_child_count()>0
    heading.add_child(tip)
    var list := ScrollContainer.new()
    list.name="Residents"
    list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    list.size_flags_vertical=Control.SIZE_EXPAND_FILL
    list.follow_focus=true
    rail.add_child(list)
    var rows := VBoxContainer.new()
    rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation",5)
    list.add_child(rows)
    if shelf:
        for original in shelf.get_children():
            _person(rows,original)
    if not rows.get_child_count():
        if people.text.ends_with("(0)"):
            rows.add_child(_label(L.t("No one nearby","Рядом никого нет"),14,DIM))
    var total := people.text.get_slice("(",1).to_int()
    if total>rows.get_child_count():
        var all := Button.new()
        L.keep(all)
        all.text=L.t("View all people","Показать всех")
        all.pressed.connect(_invoke.bind(people))
        rows.add_child(all)

func _label(text: String, font_size: int, color: Color) -> Label:
    var l := Label.new()
    L.keep(l)
    l.text=text
    l.add_theme_color_override("font_color",color)
    l.add_theme_font_size_override("font_size",font_size)
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    l.clip_text=true
    return l

func _interact(row: Control) -> Button:
    for b in row.find_children("*","Button",true,false):
        if b.text.begins_with("Interact"):
            return b
    return null

func _invoke(action: Button) -> void:
    if is_instance_valid(action) and action.is_inside_tree() and not action.disabled:
        action.pressed.emit()

func _row_inputs(node: Control, action: Button) -> void:
    if node is BaseButton:
        return
    if node.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
        node.gui_input.connect(_right.bind(node,action))
    for child in node.get_children():
        if child is Control:
            _row_inputs(child,action)

func _right(event: InputEvent, source: Control, action: Button) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
        source.accept_event()
        _invoke.call_deferred(action)

func _frame(fill: String, border: String) -> StyleBoxFlat:
    var frame := StyleBoxFlat.new()
    frame.bg_color=Color(fill)
    frame.border_color=Color(border)
    frame.set_border_width_all(1)
    frame.set_corner_radius_all(3)
    frame.set_content_margin_all(0)
    return frame

func _person(rows: VBoxContainer, original: Control) -> void:
    var first := original.get_child(0) as HBoxContainer
    if not first:
        return
    var texts := first.find_children("*","RichTextLabel",true,false)
    if not texts.size():
        return
    var who := (texts[0] as RichTextLabel).get_parsed_text().trim_prefix("▸").trim_prefix("▾").strip_edges()
    var details := (texts[1] as RichTextLabel).get_parsed_text().strip_edges() if texts.size()>1 else ""
    # The Russian catalogues vary the spacing around the detail separator.
    var parts := details.split(L.t("  ·  ","·"))
    var relation := ""
    var portrait: Control
    for part in first.get_children():
        if part is Label: relation=L.game(part.text)
        if _is_script(part,PORTRAIT): portrait=part
    var action := _interact(original)
    var card := Button.new()
    L.keep(card)
    card.custom_minimum_size=Vector2(0,68)
    card.tooltip_text=who+"\n"+details+"\n"+relation
    card.add_theme_stylebox_override("normal",_frame("1c1826","493d38"))
    card.add_theme_stylebox_override("hover",_frame("2d2430","bc9346"))
    card.add_theme_stylebox_override("focus",_frame("2d2430","e9c775"))
    card.add_theme_stylebox_override("pressed",_frame("3b3024","efca78"))
    card.button_mask=MOUSE_BUTTON_MASK_RIGHT
    if action and not action.disabled:
        card.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        card.pressed.connect(_invoke.bind(action))
    elif action:
        card.tooltip_text+="\n"+L.game(action.tooltip_text)
    rows.add_child(card)
    var line := HBoxContainer.new()
    line.mouse_filter=Control.MOUSE_FILTER_IGNORE
    line.add_theme_constant_override("separation",8)
    card.add_child(line)
    line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,6)
    if portrait:
        portrait.reparent(line,false)
        portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
        portrait.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    var info := VBoxContainer.new()
    info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    info.size_flags_vertical=Control.SIZE_SHRINK_CENTER
    info.mouse_filter=Control.MOUSE_FILTER_IGNORE
    info.add_theme_constant_override("separation",0)
    line.add_child(info)
    info.add_child(_label(who,15,PAPER))
    if not parts.is_empty():
        info.add_child(_label(parts[0].strip_edges(),13,GOLD))
    var extra := parts[1].strip_edges() if parts.size()>1 else ""
    if relation:
        extra+=("  ·  " if extra else "")+relation
    info.add_child(_label(extra,13,JADE if "+" in relation else DIM))
