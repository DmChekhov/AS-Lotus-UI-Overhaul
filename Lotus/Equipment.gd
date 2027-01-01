extends "res://Lotus/Inventory.gd"
## F5 Equipment in the modern UI. Use the game's slot filters and existing item
## actions, including their disabled state. No character or inventory writes.
const INV := "res://src/Ui/Tabs/InventoryTab.cs"
const Figure := preload("res://Lotus/GearFigure.gd")
const Icons := preload("res://Lotus/SlotIcons.gd")
const JADE := Color("8fdecc")
const DIM := Color("a99b85")
const BRASS := Color("e8c66e")
const TEXT := Color("d9c9a3")
const KEYS := ["weapon","Head","Neck","Shoulders","Chest","Abdomen","Arms","Wrists","Fingers","Legs",
               "Hairpin","Earrings","Necklace","Bracelet","Ring","Pendant"]
# Keep the captions short enough for the two columns at 1080p. The keys
# remain the game's slot identifiers regardless of the active dictionary.
const SLOTS_RU := {
    "weapon":"Основная рука","Head":"Шлем","Neck":"Горжет","Shoulders":"Наплечники",
    "Chest":"Нагрудник","Abdomen":"Боевой пояс","Arms":"Наручи","Wrists":"Запястья",
    "Fingers":"Напальчники","Legs":"Поножи","Hairpin":"Шпилька","Earrings":"Серьги",
    "Necklace":"Ожерелье","Bracelet":"Браслет","Ring":"Кольцо","Pendant":"Подвеска"
}
const GROUPS := [
    [["Head","Shoulders","Arms","weapon","Legs"],["Neck","Chest","Abdomen","Wrists","Fingers"]],
    [["Hairpin","Bracelet","Ring"],["Earrings","Necklace","Pendant"]]
]
const POINTS := {
    "Head":Vector2(12.5,4.5),"Neck":Vector2(16.5,10.5),"Shoulders":Vector2(8,13),
    "Chest":Vector2(16.5,17.5),"Abdomen":Vector2(18,22.5),"Arms":Vector2(5.5,19.5),
    "Wrists":Vector2(26.5,24.5),"Fingers":Vector2(27.5,27.5),"Legs":Vector2(11.5,39.5),
    "weapon":Vector2(2.5,26),"Hairpin":Vector2(12.5,2.5),"Earrings":Vector2(18.5,7.5),
    "Necklace":Vector2(16,10.5),"Bracelet":Vector2(4,23.5),"Ring":Vector2(2.5,27),
    "Pendant":Vector2(16,23)
}

var worn := {}
var returning := ""
var tried := {}
var requested := ""
var focus_key := ""
var hovered := ""
var owner_id := 0
var worn_ru := false

func _ready() -> void:
    get_tree().node_added.connect(_observe)

func _observe(n: Node) -> void:
    if n is VBoxContainer and n.get_parent() is ScrollContainer:
        var tab := n.get_parent().get_parent()
        if tab and tab.get_script() and tab.get_script().resource_path==INV:
            _inspect.call_deferred(n.get_instance_id())

func _inspect(id: int) -> void:
    var column := instance_from_id(id) as VBoxContainer
    if not column or not column.is_inside_tree() or not column.get_parent() is ScrollContainer:
        return
    var scroll := column.get_parent() as ScrollContainer
    var tab := scroll.get_parent() as VBoxContainer
    if not tab or tab.get("page")!=scroll or not tab.get("showingEquipment") or not tab.has_method("DevEquipment"):
        return
    if tab.has_node("LotusOutfit"):
        return
    if owner_id!=tab.get_instance_id() or worn_ru!=L.ru():
        owner_id=tab.get_instance_id()
        worn_ru=L.ru()
        worn.clear()
        returning=""
        requested=""
        tried.clear()
    var data := _slots(tab)
    if data.size()!=KEYS.size():
        return
    var key := str(tab.get("equipSlot"))
    if not data.has(key):
        return
    var section := _items(column)
    var current: Dictionary = data[key]
    if current.filled and section.equipped.size():
        var piece: Dictionary=section.equipped[0]
        worn[key]={"name":current.item,"icon":piece.icon,"tip":piece.tip}
    # A slot's native row contains the actual grade-coloured texture. Only visit
    # a missing worn item once, and restore the selected slot before drawing.
    for slot in KEYS:
        if not data[slot].filled or worn.get(slot,{}).get("name","")!=data[slot].item:
            worn.erase(slot)
        if use_grid and data[slot].filled and not worn.has(slot) and slot!=key and not tried.has(slot):
            if returning.is_empty():
                returning=key
            tried[slot]=true
            tab.call("DevEquipment",slot)
            return
    if returning!="" and returning!=key:
        var target:=returning
        returning=""
        tab.call("DevEquipment",target)
        return
    returning=""
    tried.clear()
    focus_key=key
    hovered=""
    _overview(tab,scroll,data)
    if requested==key and use_grid:
        requested=""
        _picker(tab,key,current,section)
    requested=""

func _slots(tab: Control) -> Dictionary:
    var buttons: Array[Button] = []
    var game: Object=tab.get("G")
    var side := game.get("tabSide") as Control
    if side and game.get("sideOwner")==tab:
        for b in side.find_children("*","Button",true,false):
            if b.has_meta("page_button") and ": " in b.tooltip_text and "\n" in b.tooltip_text:
                buttons.append(b)
    var temp: VBoxContainer
    if buttons.size()!=KEYS.size():
        buttons.clear()
        temp=VBoxContainer.new()
        tab.call("EquipmentSlots",temp)
        if temp.get_child_count() and temp.get_child(0) is VBoxContainer:
            for node in temp.get_child(0).get_children():
                if node is Button:
                    buttons.append(node)
    var result := {}
    if buttons.size()==KEYS.size():
        for i in KEYS.size():
            var tip:=buttons[i].tooltip_text
            var head:=tip.get_slice("\n",0)
            var slot:=head.get_slice(": ",0)
            var item:=head.substr(slot.length()+2)
            var filled:=item!="nothing worn"
            var count:=tip.get_slice("\n",1).to_int()
            if L.ru():
                slot=SLOTS_RU[KEYS[i]]
                tip=slot+" — "+(L.game(item) if filled else "пусто")
                tip+="\n"+("Подходит предметов — %d"%count if count else "В кольце нет подходящих вещей")
            result[KEYS[i]]={"slot":slot,"item":item,"filled":filled,"count":count,"tip":tip}
    if temp:
        temp.free()
    return result

func _items(column: VBoxContainer) -> Dictionary:
    var fitted: Array[Dictionary]=[]
    var carried: Array[Dictionary]=[]
    var ready: Array[Dictionary]=[]
    var bucket:=fitted
    var more: Button
    for node in column.get_children():
        if node is RichTextLabel and L.raw(node).begins_with("Readied:"):
            bucket=ready
        if node is HSeparator:
            bucket=carried
        if node is Button and "more" in node.text.to_lower():
            more=node
        if not str(node.get_meta("anchor","")).begins_with("item:"):
            continue
        var entries: Array[Dictionary]=[]
        _collect(node,entries)
        if entries.is_empty():
            continue
        var entry:=entries[0]
        var action: Button
        for b in node.find_children("*","Button",true,false):
            if b.text in ["Equip","Unequip"] or b.text.begins_with("Equip (replaces "):
                action=b
                break
        entry.action=action
        entry.count=""
        entry.mark=""
        bucket.append(entry)
    return {"equipped":fitted,"carried":carried,"ready":ready,"more":more}

## Use the active game theme for buttons, frames, labels and separators.
## CanvasLayer breaks Control theme inheritance, so carry it into the picker.
func _game_theme(node:Node) -> Theme:
    while node:
        if node is Control and node.theme:
            return node.theme
        node=node.get_parent()
    return null

func _gear_button(caption:String,as_tab:=false) -> Button:
    var b:=Button.new()
    L.keep(b)
    b.text=caption
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    if as_tab:
        b.theme_type_variation="TabButton"
        b.toggle_mode=true
    b.custom_minimum_size.x=84
    return b

func _caption(caption:String,tint:Color=TEXT) -> Label:
    var l:=Label.new()
    L.keep(l)
    l.text=caption
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.add_theme_color_override("font_color",tint)
    return l

func _highlight(tile:Button,enabled:bool) -> void:
    tile.toggle_mode=true
    tile.set_pressed_no_signal(enabled)

func _overview(tab: VBoxContainer, scroll: ScrollContainer, data: Dictionary) -> void:
    var bar:=HBoxContainer.new()
    bar.name="LotusOutfit"
    tab.add_child(bar)
    tab.move_child(bar,scroll.get_index())
    var overview:=_gear_button(L.t("Overview","Обзор"),true)
    var list:=_gear_button(L.t("List","Список"),true)
    bar.add_child(overview)
    bar.add_child(list)
    var hint:=_caption(L.t("  Right-click a slot to change gear     ·     + shows how many items fit",
        "  ПКМ — сменить снаряжение    ·    Число с «+» показывает, сколько вещей подходит"),DIM)
    hint.add_theme_font_size_override("font_size",14)
    hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    hint.clip_text=true
    bar.add_child(hint)
    var panels:=HBoxContainer.new()
    panels.name="OutfitFigures"
    panels.size_flags_vertical=Control.SIZE_EXPAND_FILL
    panels.add_theme_constant_override("separation",8)
    tab.add_child(panels)
    tab.move_child(panels,scroll.get_index())
    for i in 2:
        _figure(panels,i,data,tab)
    var toggle:=func(grid:bool):
        use_grid=grid
        panels.visible=grid
        hint.visible=grid
        scroll.visible=not grid
        overview.set_pressed_no_signal(grid)
        list.set_pressed_no_signal(not grid)
    toggle.call(use_grid)
    overview.pressed.connect(func():
        overview.set_pressed_no_signal(true)
        if not use_grid:
            use_grid=true
            tab.call_deferred("DevEquipment",focus_key))
    list.pressed.connect(toggle.bind(false))
    panels.tree_exiting.connect(_close)

func _figure(parent: Container, idx:int, data:Dictionary, tab:Control) -> void:
    var tone:=BRASS if idx==0 else JADE
    var pane:=PanelContainer.new()
    pane.name="Armour" if idx==0 else "Jewellery"
    pane.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    pane.theme_type_variation="PagePanel"
    parent.add_child(pane)
    var stack:=VBoxContainer.new()
    pane.add_child(stack)
    var heading:=HBoxContainer.new()
    heading.custom_minimum_size.y=35
    stack.add_child(heading)
    var title:=Label.new()
    L.keep(title)
    title.theme_type_variation="HeaderLabel"
    title.text=L.t("Weapon & armour","Оружие и броня") if idx==0 else L.t("Accessories","Украшения")
    title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    title.clip_text=true
    heading.add_child(title)
    stack.add_child(HSeparator.new())
    var canvas:=Control.new()
    canvas.name="Silhouette"
    canvas.size_flags_vertical=Control.SIZE_EXPAND_FILL
    canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
    stack.add_child(canvas)
    var figure:=Figure.new().texture(idx==1)
    var cards:Dictionary={}
    var filled:=0
    for line in GROUPS[idx]:
        for key in line:
            var detail:Dictionary=data[key]
            if detail.filled:
                filled+=1
            var btn:=Button.new()
            L.keep(btn)
            btn.name=key
            btn.button_mask=MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT
            btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
            btn.tooltip_text=detail.tip if not worn.has(key) else worn[key].tip
            btn.pressed.connect(_open_slot.bind(tab,key))
            canvas.add_child(btn)
            var sprite:=TextureRect.new()
            sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
            sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
            var border:=tone.darkened(.61)
            if worn.has(key):
                var tex:Texture2D=worn[key].icon
                sprite.texture=tex
                var pic:=tex.get_image()
                if pic and pic.get_width()>2:
                    border=pic.get_pixel(1,1)
            else:
                sprite.texture=Icons.icon(key)
                sprite.modulate=tone.lerp(TEXT,.4) if detail.count else tone.lerp(DIM,.60)*Color(.75,.75,.75,1)
            btn.add_child(sprite)
            _highlight(btn,key==focus_key)
            var badge:=_label("+"+str(detail.count) if detail.count else "",13,JADE)
            btn.add_child(badge)
            if detail.filled:
                var rank:=_label(RANKS.get(border.to_html(false),"◆"),13,border.lightened(.3))
                rank.position=Vector2(6,2)
                btn.add_child(rank)
            var label:=_caption(detail.slot,tone if detail.filled or key==focus_key else TEXT)
            label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
            canvas.add_child(label)
            cards[key]=[btn,sprite,label,badge]
            btn.mouse_entered.connect(_hot.bind(canvas,key))
            btn.mouse_exited.connect(_hot.bind(canvas,""))
    heading.add_child(_caption("%d / %d"%[filled,cards.size()],tone))
    canvas.draw.connect(_paint.bind(canvas,idx,cards,figure,tone))
    canvas.resized.connect(_arrange.bind(canvas,idx,cards))
    _arrange.call_deferred(canvas,idx,cards)

func _hot(canvas:Control,key:String) -> void:
    hovered=key
    canvas.queue_redraw()

func _arrange(canvas:Control,idx:int,cards:Dictionary) -> void:
    if not is_instance_valid(canvas) or not canvas.is_inside_tree():
        return
    var w:=canvas.size.x
    var h:=canvas.size.y
    if w<1 or h<1:
        return
    var length:=_cell_size(w,h)
    for col in 2:
        for j in GROUPS[idx][col].size():
            var k:String=GROUPS[idx][col][j]
            var card:Array=cards[k]
            var at:=_center(canvas.size,col,j,idx)
            var left:=Vector2(length,length)*.5
            card[0].size=left*2
            card[0].position=(at-left).round()
            var pix:=mini(42,length-8) if not worn.has(k) else mini(56,length-10)
            card[1].size=Vector2(pix,pix)
            card[1].position=(left-card[1].size*.5).round()
            card[2].add_theme_font_size_override("font_size",14 if length>=60 else 12)
            card[2].size=Vector2(128,22)
            card[2].position=(at+Vector2(-64,length*.5+2)).round()
            card[3].position=Vector2(length-card[3].get_combined_minimum_size().x-6,2)
    canvas.queue_redraw()

func _cell_size(w:float,h:float) -> int:
    return clampi(int(minf(w*.122,h/5.0-33)),34,78)

func _center(sz:Vector2,col:int,j:int,idx:int) -> Vector2:
    var side:=clampf(sz.x*.128,54,112)
    var height:=minf(sz.y-22,935)
    var y:float=(float(j)+.5)/5.0 if idx==0 else [.155,.465,.775][j]
    return Vector2(side if col==0 else sz.x-side,(sz.y-height)*.5+height*y-9)

func _paint(c:Control,i:int,cards:Dictionary,art:Texture2D,tone:Color) -> void:
    var sz:=c.size
    # Keep the outer folds of the robes clear of both columns of buttons.
    var gap:=sz.x-2.0*_center(sz,0,0,i).x-_cell_size(sz.x,sz.y)
    var zoom:=minf(minf((gap-20.0)/Figure.SIZE.x,sz.y*.8/Figure.SIZE.y),16)
    if zoom>=6:
        zoom=floorf(zoom)
    if zoom<=0: return
    var box:=Rect2(((sz-Figure.SIZE*zoom)*.5).round(),(Figure.SIZE*zoom).round())
    var middle:=sz*.5
    c.draw_texture_rect(art,box,false)
    for key in cards:
        var btn:Button=cards[key][0]
        var start:=btn.position+btn.size*.5
        var sign_x:=1 if start.x<middle.x else -1
        start.x+=sign_x*btn.size.x*.5
        var point:Vector2=box.position+POINTS[key]*zoom
        var step:=minf(absf(point.x-start.x)*.37,36.0)
        var corner:=Vector2(start.x+step*sign_x,start.y)
        var end:=Vector2(point.x-step*.55*sign_x,point.y)
        # Two leaders descend from the same hand. Keep them on separate tracks.
        if key=="Wrists" or key=="Fingers":
            var fingers:Vector2=box.position+POINTS.Fingers*zoom
            corner.x=lerpf(fingers.x,start.x,.72 if key=="Wrists" else .42)
            end.x=lerpf(fingers.x,start.x,.44 if key=="Wrists" else .05)
        var lit:bool=key==hovered or (hovered=="" and key==focus_key)
        var color:=tone if lit else tone.darkened(.16) if worn.has(key) else tone.darkened(.34)
        var line:=PackedVector2Array([start,corner,end,point])
        c.draw_polyline(line,Color("14101d"),3,true)
        c.draw_polyline(line,color,1.7 if lit else 1.0,true)
        var u:=Vector2.RIGHT*(6 if lit else 4)
        var v:=u.orthogonal()
        c.draw_colored_polygon(PackedVector2Array([point+u,point+v,point-u,point-v]),color)
        c.draw_rect(Rect2(point-Vector2(1,1),Vector2(2,2)),Color("181321"))

func _open_slot(tab:Control,key:String) -> void:
    requested=key
    tab.call_deferred("DevEquipment",key)

# Split the native heading before translating. The spelling and placement of
# the nurture and equipped markers differ between the Russian catalogues.
func _fitting_text(item:Dictionary) -> void:
    var heading:String=item.heading
    var raw:String=item.raw_heading
    var name_only:=raw.get_slice("  nurtured",0)
    var status:=""
    if "  nurtured" in raw:
        var after:=raw.get_slice("  nurtured",1)
        if L.ru():
            after=after.trim_suffix(" (equipped)").strip_edges()
            var pct:=after.find("%")
            status="Взращено на "+after.left(pct+1) if pct>=0 else "Взращивание"
            var rest:=after.substr(pct+1).strip_edges()
            if rest:
                status+="  ·  "+L.game(rest)
        else:
            status="Nurtured"+after
    var short_title:=name_only.trim_suffix(" (equipped)")
    item.fitting_title=heading if short_title==raw else L.game(short_title)
    item.short_name=item.fitting_title if L.ru() else name_only
    item.fitting_info=(status+"  ·  " if status else "")+item.tip.substr(heading.length()).strip_edges()

func _picker(tab:Control,key:String,current:Dictionary,pieces:Dictionary) -> void:
    _close()
    menu=CanvasLayer.new()
    menu.name="LotusFitting"
    menu.layer=20
    tab.add_child(menu)
    var shade:=ColorRect.new()
    shade.theme=_game_theme(tab)
    shade.color=Color("090710af")
    shade.mouse_filter=Control.MOUSE_FILTER_STOP
    menu.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.gui_input.connect(_dismiss)
    var center:=CenterContainer.new()
    center.mouse_filter=Control.MOUSE_FILTER_PASS
    shade.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var window:=PanelContainer.new()
    window.mouse_filter=Control.MOUSE_FILTER_STOP
    window.custom_minimum_size.x=minf(814,get_viewport().get_visible_rect().size.x-38)
    window.theme_type_variation="PagePanel"
    center.add_child(window)
    var box:=VBoxContainer.new()
    box.add_theme_constant_override("separation",12)
    window.add_child(box)
    var top:=HBoxContainer.new()
    box.add_child(top)
    var name_label:=Label.new()
    L.keep(name_label)
    name_label.text=current.slot
    name_label.theme_type_variation="HeaderLabel"
    name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    top.add_child(name_label)
    var close:=_gear_button(L.t("Close","Закрыть"))
    close.pressed.connect(_close)
    top.add_child(close)
    box.add_child(HSeparator.new())
    if pieces.equipped.is_empty() and pieces.ready.is_empty() and pieces.carried.is_empty():
        var empty:=_caption(L.t("Nothing in your storage ring fits this slot.",
            "В кольце хранения нет подходящих вещей."),DIM)
        empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        empty.custom_minimum_size.y=105
        box.add_child(empty)
        return
    var content:=HBoxContainer.new()
    content.add_theme_constant_override("separation",16)
    box.add_child(content)
    var left:=ScrollContainer.new()
    left.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    var lines:=0
    for group in [pieces.equipped,pieces.ready,pieces.carried]:
        if not group.is_empty():
            lines+=34+74*ceili(group.size()/4.0)
    var limit:=minf(548,get_viewport().get_visible_rect().size.y-154)
    left.custom_minimum_size=Vector2(314,clampf(lines,317,limit))
    left.follow_focus=true
    content.add_child(left)
    var groups:=VBoxContainer.new()
    groups.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    groups.add_theme_constant_override("separation",8)
    left.add_child(groups)
    content.add_child(VSeparator.new())
    var right:=VBoxContainer.new()
    right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    right.add_theme_constant_override("separation",10)
    content.add_child(right)
    var title:=_caption("",BRASS)
    title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    right.add_child(title)
    var info:=RichTextLabel.new()
    L.keep(info)
    info.size_flags_vertical=Control.SIZE_EXPAND_FILL
    right.add_child(info)
    var apply:=_gear_button("")
    apply.custom_minimum_size.y=39
    right.add_child(apply)
    var options:Dictionary={}
    var choose:=func(tile:Button):
        for other in options:
            _highlight(other,other==tile)
            # The right column already shows the full description.
            other.tooltip_text="" if other==tile else options[other].short_name
        var item:Dictionary=options[tile]
        var action:=item.action as Button
        title.text=item.fitting_title
        info.text=item.fitting_info
        if action and action.disabled and action.tooltip_text:
            info.text+="\n\n"+L.game(action.tooltip_text)
        elif action and action.text.begins_with("Equip") and current.filled:
            info.text+="\n\n"+L.t("Replaces ","Заменит ")+L.game(current.item)
        info.scroll_to_line(0)
        if action:
            apply.text=L.t("Unequip","Снять") if action.text=="Unequip" else L.t("Equip","Надеть")
        else:
            apply.text=L.t("View in list","Открыть в списке")
        apply.disabled=action.disabled if action else false
        apply.tooltip_text=L.game(action.tooltip_text) if action else L.t("See the full set of actions for this item",
            "Показать все действия с этим предметом")
        apply.set_meta("choice",action if action else tab)
    var first:Button
    for part in ["equipped","ready","carried"]:
        var entries:Array=pieces[part]
        if entries.is_empty():
            continue
        var caption:String={"equipped":L.t("Worn now","Надето"),
            "ready":L.t("Other hands & flying","В руках и в полёте"),
            "carried":L.t("Fits this slot","Подходят")}[part]
        var header:=_caption(caption+"  ·  "+str(entries.size()),JADE if part=="equipped" else TEXT)
        header.theme_type_variation="SectionLabel"
        header.uppercase=true
        groups.add_child(header)
        var flow:=_flow()
        groups.add_child(flow)
        for e in entries:
            var tile:=_tile(e)
            _fitting_text(e)
            # Retain the game's own grade-coloured rim inside the button frame.
            var sprite:=tile.get_child(0) as TextureRect
            sprite.texture=e.icon
            options[tile]=e
            tile.pressed.connect(choose.bind(tile))
            flow.add_child(tile)
            if not first:
                first=tile
    if pieces.more:
        var more:=_gear_button(L.game(pieces.more.text))
        groups.add_child(more)
        more.pressed.connect(func():
            requested=key
            _invoke(pieces.more))
    choose.call(first)
    apply.pressed.connect(func():
        var action=apply.get_meta("choice")
        if action==tab:
            _close()
            use_grid=false
            tab.call_deferred("DevEquipment",key)
        elif is_instance_valid(action) and action is Button:
            _invoke(action))

func _dismiss(event:InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
        get_viewport().set_input_as_handled()
        _close()

func _input(event:InputEvent) -> void:
    if is_instance_valid(menu) and event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_ESCAPE:
            _close()
        if event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
            get_viewport().set_input_as_handled()
