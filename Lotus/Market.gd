extends "res://Lotus/Inventory.gd"
## F3 Market. Only the presentation changes. The game's own checkboxes,
## quantity selectors, running totals and Trade button own the transaction.
const STEPPER := "res://src/Ui/Widgets/CountStepper.cs"
const JADE := Color("8ed7c5")
static var grid_mode := true
var sources: Array[VBoxContainer] = []
var flows: Array[HFlowContainer] = []
var slots := {}
var modes: HBoxContainer
var top: ScrollContainer
var goods := false
var queued := false
var total: RichTextLabel
var last_sum := ""

func _ready() -> void:
    # Each board is independent of the F5 inventory watcher.
    set_process(false)

func build(board: VBoxContainer, scroll: ScrollContainer) -> void:
    top = scroll
    goods = scroll==null
    total = board.get("Sum") as RichTextLabel
    for field in ["lotList","wareList"]:
        var rows := board.get(field) as VBoxContainer
        if not rows or not rows.is_inside_tree():
            continue
        var flow := _flow()
        flow.name = "Offers" if field=="lotList" else "Stock"
        var side := rows.get_parent()
        side.add_child(flow)
        side.move_child(flow,rows.get_index())
        sources.append(rows)
        flows.append(flow)
        rows.child_order_changed.connect(_schedule)
    if sources.is_empty():
        return
    modes = HBoxContainer.new()
    modes.name="MarketModes"
    modes.add_theme_constant_override("separation",6)
    var grid := _button(L.t("Grid","Сетка"))
    var listing := _button(L.t("List","Список"))
    modes.add_child(grid)
    modes.add_child(listing)
    grid.pressed.connect(_mode.bind(true))
    listing.pressed.connect(_mode.bind(false))
    var hint := _label(L.t("  Click to select    ·    Right-click for options    ·    Trade to confirm",
        "  ЛКМ — выбор   ·   ПКМ — действия"),14,Color("bfb39f"))
    if L.ru():
        hint.tooltip_text = "Подтвердите сделку кнопкой «" + L.game("Trade") + "»."
        hint.resized.connect(func():
            hint.text = "  ЛКМ — выбор   ·   ПКМ — действия" if hint.size.x >= 256 else "  ПКМ — действия" if hint.size.x >= 136 else "")
    hint.clip_text=true
    hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    modes.add_child(hint)
    modes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    if top:
        var tab := top.get_parent()
        var switches := board.get("switchRow") as HBoxContainer
        if switches and switches.is_inside_tree() and switches.get_parent() is HBoxContainer:
            var bar := switches.get_parent() as HBoxContainer
            bar.reparent(tab,false)
            tab.move_child(bar,top.get_index())
            switches.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
            switches.custom_minimum_size.x=260
            bar.add_child(modes)
            bar.move_child(modes,switches.get_index()+1)
        else:
            tab.add_child(modes)
            tab.move_child(modes,top.get_index())
    else:
        board.add_child(modes)
        board.move_child(modes,0)
    _mode(grid_mode)

func _mode(enabled: bool) -> void:
    grid_mode=enabled
    use_grid=enabled
    if top:
        top.scroll_vertical=0
    _style(modes.get_child(0),enabled)
    _style(modes.get_child(1),not enabled)
    modes.get_child(2).visible=enabled
    _render()

func _schedule() -> void:
    # Sorting, filtering and changing sides all rebuild the native lists in place.
    if not queued and is_inside_tree():
        queued=true
        _render.call_deferred()

func _render() -> void:
    queued=false
    if not is_inside_tree():
        return
    _close()
    slots.clear()
    for i in sources.size():
        var flow := flows[i]
        for old in flow.get_children():
            flow.remove_child(old)
            old.queue_free()
        for row in sources[i].get_children():
            if not row is VBoxContainer or not row.has_meta("find_row") or row.is_queued_for_deletion():
                continue
            if row.has_meta("_lotus_offer"):
                row.remove_meta("_lotus_offer")
                row.visible=not row.has_meta("find_hid")
            if not use_grid or not row.visible:
                continue
            var entry := _offer(row,flow.name=="Offers")
            if entry.is_empty():
                continue
            var tile := _market_tile(entry)
            flow.add_child(tile)
            slots[tile]=entry
            tile.gui_input.connect(_input_tile.bind(tile,entry,slots))
            row.set_meta("_lotus_offer",true)
            row.hide()
        flow.visible=use_grid and flow.get_child_count()>0
    set_process(use_grid and not slots.is_empty())
    _sync()

func _offer(row: VBoxContainer, buying: bool) -> Dictionary:
    var head := row.get_child(0) as HBoxContainer
    if not head:
        return {}
    var icon: TextureRect
    var title: RichTextLabel
    var check: CheckBox
    var step: Control
    var price := ""
    var sub := ""
    for child in head.get_children():
        if child is TextureRect:
            icon=child
        elif child is CheckBox:
            check=child
        elif child is Label:
            price=child.text.strip_edges()
        elif child.get_script() and child.get_script().resource_path==STEPPER:
            step=child
        elif child is VBoxContainer and child.get_child_count():
            title=child.get_child(0) as RichTextLabel
            if child.get_child_count()>1:
                var line := child.get_child(1)
                if line is RichTextLabel:
                    sub=line.get_parsed_text()
                elif line is Label:
                    sub=L.game(line.text)
    if not icon or not icon.texture or not title or not check:
        return {}
    # A translated caption can move the quantity. Read it from the original
    # row and keep the translated caption solely for display.
    var raw := L.raw(title).trim_prefix("▸").trim_prefix("▾").strip_edges()
    var heading := title.get_parsed_text().trim_prefix("▸").trim_prefix("▾").strip_edges()
    if L.ru() and ("▸" in heading or "▾" in heading):
        # A possessive clan name can move the disclosure arrow into the name.
        heading=L.game(raw)
    var mult := count_prefix.search(raw)
    var qty := mult.get_string(1).replace(",","") if mult else "1"
    if step:
        qty=str(step.get("Most"))
    var unit := price.ends_with(" each")
    var coins := price.trim_suffix(" each")
    var tip := heading
    if sub:
        tip+="\n"+(sub if goods else sub.get_slice("  ·  ",0))
    var detail := L.game(title.tooltip_text)
    if detail and not detail in tip:
        tip+="\n\n"+detail
    if coins:
        if L.ru():
            coins=coins.replace(",","\u00a0")
            tip+="\n\n"+_ru_cost(coins)+(" за штуку" if unit else " за весь лот" if qty!="1" else "")
        else:
            tip+="\n\n"+coins+" spirit stones"+(" each" if unit else " for the lot" if qty!="1" else "")
    if check.disabled:
        tip+="\n"+L.game(check.tooltip_text)
    return {"key":str(row.get_instance_id()),"icon":icon.texture,"count":qty,"mark":"","tip":tip,
        "check":check,"step":step,"price":coins,"unit":unit,"buying":buying,"heading":heading,"selected":-1}

func _ru_cost(coins:String) -> String:
    var n:=coins.replace("\u00a0","").to_int()%100
    if n<11 or n>14:
        match n%10:
            1: return coins+" духовный камень"
            2,3,4: return coins+" духовных камня"
    return coins+" духовных камней"

func _market_tile(entry: Dictionary) -> Button:
    var tile := _tile(entry)
    var w := 120 if goods else CELL
    var h := 120 if goods else 88
    tile.custom_minimum_size=Vector2(w,h)
    if goods:
        # The game uses one crate icon for all commodities. Keep the name visible.
        tile.get_child(0).position.x+=(w-CELL)/2.0
        tile.get_node("Count").position.x+=w-CELL
        var name_label := _label(entry.heading,12,PAPER)
        name_label.position=Vector2(4,61)
        name_label.size=Vector2(w-8,34)
        name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        name_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
        name_label.max_lines_visible=2
        name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
        tile.add_child(name_label)
    var price: String = entry.price
    if entry.unit:
        price+=L.t(" ea.","/шт.")
    var tag := _label(price,14 if price.length()<7 else 11,GOLD if entry.buying else JADE)
    tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    tag.position=Vector2(3,h-24)
    tag.size=Vector2(w-6,21)
    tag.clip_text=true
    tag.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    tile.add_child(tag)
    var mark := _label("◆" if entry.check.disabled else "✓",15,GOLD if entry.check.disabled else JADE)
    mark.name="Tick"
    mark.position=Vector2(w-20,1)
    tile.add_child(mark)
    if entry.check.disabled:
        tile.modulate=Color(.68,.66,.72)
        tile.mouse_default_cursor_shape=Control.CURSOR_FORBIDDEN
    return tile

func _process(_delta: float) -> void:
    # "Tick all shown" and "Clear" change the checks without emitting toggled.
    if not queued and is_instance_valid(total) and total.text!=last_sum:
        _sync()

func _sync() -> void:
    if is_instance_valid(total):
        last_sum=total.text
    for tile in slots:
        var e: Dictionary=slots[tile]
        if not is_instance_valid(e.check):
            continue
        var n: int=int(e.step.get("Value")) if e.step else (int(e.count) if e.check.button_pressed else 0)
        if e.selected==n:
            continue
        e.selected=n
        _highlight(tile,n>0)
        tile.get_node("Tick").visible=n>0 or e.check.disabled
        var count := tile.get_node("Count") as Label
        count.text=("%d/%s" % [n,e.count]) if n>0 and n<int(e.count) else e.count
        count.add_theme_font_size_override("font_size",16 if count.text.length()<6 else 11)
        count.add_theme_color_override("font_color",JADE if n>0 else Color("fff7e6"))

func _input_tile(event: InputEvent, tile: Button, entry: Dictionary, all_tiles: Dictionary) -> void:
    if not event is InputEventMouseButton or not event.pressed or event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
        return
    tile.accept_event()
    if not is_instance_valid(entry.check) or entry.check.disabled:
        return
    if event.button_index==MOUSE_BUTTON_RIGHT:
        _options.call_deferred(tile,entry,all_tiles)
    else:
        _choose.call_deferred(entry,-1)

func _choose(entry: Dictionary, amount: int) -> void:
    _close()
    if not is_instance_valid(entry.check) or not entry.check.is_inside_tree() or entry.check.disabled:
        return
    if amount<0:
        entry.check.button_pressed=not entry.check.button_pressed
    elif entry.step:
        entry.step.call("Set",amount,true)
    _sync()

func _options(tile: Button, e: Dictionary, all_tiles: Dictionary) -> void:
    if not is_instance_valid(tile) or not tile.is_visible_in_tree() or not is_instance_valid(e.check):
        return
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",3)
    var caption := _label(L.t("Buying","Покупка") if e.buying else L.t("Selling","Продажа"),
        14,GOLD if e.buying else JADE)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(caption)
    if e.step:
        for amount in [1,int(e.count)]:
            var action := _button(L.t("Select 1","Выбрать 1") if amount==1 else L.t("Select all (%s)","Выбрать всё (%s)")%e.count)
            action.custom_minimum_size.x=168
            action.pressed.connect(_choose.bind(e,amount))
            stack.add_child(action)
        var ask := e.step.get("asked") as Button
        if ask:
            var custom := _button(L.t("Choose amount…","Количество…"))
            custom.pressed.connect(_invoke.bind(ask))
            stack.add_child(custom)
    if not e.step or e.check.button_pressed:
        var select_text := L.t("Select lot","Выбрать лот") if e.count!="1" else L.t("Select item","Выбрать предмет")
        var toggle := _button(L.t("Deselect","Снять выбор") if e.check.button_pressed else select_text)
        toggle.custom_minimum_size.x=168
        toggle.pressed.connect(_choose.bind(e,-1))
        stack.add_child(toggle)
    _popup(tile,all_tiles,stack)
