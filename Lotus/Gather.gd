extends VBoxContainer
## Presentation only. Sort native Gather options without replacing their actions.
## Modern English UI, Ascension Sandbox 0.14.19.
const Weights := preload("res://Lotus/GatherWeights.gd")
const CONFIG := "user://lotus_gather.cfg"
const ROMAN := ["I","II","III","IV","V","VI","VII"]
# Keep the original [herbs] section for users upgrading from 0.14.18.
const SECTIONS := {"Herb":"herbs","Ore":"ore","Wood":"wood","Jade":"jade"}
const DIM := Color("a99b85")
const JADE := Color("8fdecc")

class Filters:
    var bar:=HFlowContainer.new()
    var count_label:=Label.new()
    var tier_buttons:Array[Button]=[]
    var by_grade:Button
    var by_weight:Button
    var hidden_tiers:=0
    var rarity:=false
    var descending:=true

    func before(a:Dictionary,b:Dictionary) -> bool:
        if rarity and a.weight!=b.weight:
            if a.weight<0 or b.weight<0:
                return b.weight<0
            return a.weight<b.weight if descending else a.weight>b.weight
        if a.tier!=b.tier:
            return a.tier>b.tier if descending else a.tier<b.tier
        return a.order<b.order

var panel:Control
var rows:VBoxContainer
var bars:Dictionary={}
var prefs:=ConfigFile.new()
var empty_hint:=Label.new()
var queued:=false
var expanded_to:=0
var tier_pattern:=RegEx.create_from_string("^(Herb|Ore|Wood|Jade), tier ([0-9]+),")

func build(chooser:Control,list:VBoxContainer) -> void:
    panel=chooser
    rows=list
    # Leave the game's empty location dialog and unrelated choices alone.
    var kinds:Dictionary={}
    for b in panel.get("HeadBox").find_children("*","Button",true,false):
        var kind:String=b.text.get_slice(" (",0)
        if b.has_meta("page_button") and SECTIONS.has(kind):
            kinds[kind]=true
    if kinds.is_empty():
        for b in rows.find_children("*","Button",true,false):
            var kind:String=b.tooltip_text.get_slice(", tier ",0)
            if SECTIONS.has(kind):
                kinds[kind]=true
    if kinds.is_empty():
        return
    name="LotusGather"
    add_theme_constant_override("separation",4)
    prefs.load(CONFIG)
    for kind in kinds:
        _make_bar(kind)
    empty_hint.text="All matching materials are hidden. Select All to show them."
    empty_hint.add_theme_color_override("font_color",DIM)
    empty_hint.add_theme_font_size_override("font_size",14)
    empty_hint.hide()
    add_child(empty_hint)
    hide()
    panel.call("HeadTools",self)
    # Native tabs, search, folding and pagination replace rows in place.
    rows.child_entered_tree.connect(_schedule)
    _refresh()

func _make_bar(kind:String) -> void:
    var f:=Filters.new()
    bars[kind]=f
    var section:String=SECTIONS[kind]
    f.hidden_tiers=int(prefs.get_value(section,"hidden",0)) & 127
    f.rarity=bool(prefs.get_value(section,"rarity",false))
    f.descending=bool(prefs.get_value(section,"descending",true))
    f.bar.name=kind+"Filters"
    f.bar.add_theme_constant_override("h_separation",5)
    f.bar.add_theme_constant_override("v_separation",4)
    f.bar.hide()
    add_child(f.bar)
    f.count_label.custom_minimum_size.x=105
    f.count_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    f.count_label.add_theme_font_size_override("font_size",14)
    f.count_label.tooltip_text="Visible / matching materials. These filters only change the list. Gathering still includes all tiers."
    f.bar.add_child(f.count_label)
    for i in ROMAN.size():
        var b:=_button(f.bar,"Tier"+str(i+1),ROMAN[i],46,true)
        b.tooltip_text="Show or hide "+Weights.GRADES[i+1]+"-grade "+section+" in the list."
        b.pressed.connect(_toggle.bind(kind,i))
        f.tier_buttons.append(b)
    var reset:=_button(f.bar,"ShowAll","All",51,false)
    reset.tooltip_text="Show all tiers of "+section+"."
    reset.pressed.connect(_reset.bind(kind))
    var gap:=Control.new()
    gap.custom_minimum_size.x=8
    f.bar.add_child(gap)
    f.by_grade=_button(f.bar,"GradeSort","Tier",94,true)
    f.by_grade.tooltip_text="Sort "+section+" by tier. Click again to reverse."
    f.by_grade.pressed.connect(_sort.bind(kind,false))
    f.by_weight=_button(f.bar,"WeightSort","Rarity",110,true)
    f.by_weight.tooltip_text="Sort "+section+" by base rarity. Lower weight means rarer finds before local bonuses. Unknown weights come last. Click again to reverse."
    f.by_weight.pressed.connect(_sort.bind(kind,true))

func _button(bar:Control,id:String,caption:String,width:int,toggle:bool) -> Button:
    var b:=Button.new()
    b.name=id
    b.text=caption
    b.theme_type_variation="TabButton"
    b.custom_minimum_size=Vector2(width,32)
    b.toggle_mode=toggle
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.focus_mode=Control.FOCUS_NONE
    bar.add_child(b)
    return b

func _changed(kind:String) -> void:
    var f:Filters=bars[kind]
    var section:String=SECTIONS[kind]
    prefs.set_value(section,"hidden",f.hidden_tiers)
    prefs.set_value(section,"rarity",f.rarity)
    prefs.set_value(section,"descending",f.descending)
    if prefs.save(CONFIG)!=OK:
        push_warning("Lotus: could not save the Gather preferences.")
    _refresh()
    rows.get_parent().scroll_vertical=0

func _toggle(kind:String,i:int) -> void:
    bars[kind].hidden_tiers ^= 1 << i
    _changed(kind)

func _reset(kind:String) -> void:
    bars[kind].hidden_tiers=0
    _changed(kind)

func _sort(kind:String,weight:bool) -> void:
    var f:Filters=bars[kind]
    f.descending=not f.descending if weight==f.rarity else true
    f.rarity=weight
    _changed(kind)

func _schedule(_row:Node) -> void:
    if not queued:
        queued=true
        _refresh.call_deferred()

func _entry(row:Node) -> Dictionary:
    for b in row.find_children("*","Button",true,false):
        if b.text.begins_with("Any "):
            var any_kind:String=b.text.substr(4).capitalize()
            if bars.has(any_kind):
                _note(b,"All tiers",bars[any_kind].hidden_tiers!=0)
            break
        if not b.text.begins_with("Mostly "):
            continue
        var mat:=tier_pattern.search(b.tooltip_text)
        if not mat:
            continue
        var kind:=mat.get_string(1)
        var tier:=int(mat.get_string(2))
        if not bars.has(kind) or tier<1 or tier>ROMAN.size():
            continue
        var weight:float=-1.0 if "; new: " in b.tooltip_text else Weights.lookup(kind,tier,b.text)
        if not row.has_meta("lotus_order"):
            row.set_meta("lotus_order",row.get_index())
        return {"row":row,"button":b,"kind":kind,"tier":tier,"weight":weight,"order":row.get_meta("lotus_order")}
    return {}

func _refresh() -> void:
    queued=false
    if not is_inside_tree() or not is_instance_valid(rows) or not rows.is_inside_tree():
        return
    var groups:Dictionary={}
    var children:=rows.get_children()
    var more:Button
    for row in children:
        if row is Button and row.text.begins_with("Show ") and "not shown" in row.text:
            more=row
        if not row is VBoxContainer:
            continue
        var e:=_entry(row)
        if e.is_empty():
            continue
        if not groups.has(e.kind):
            groups[e.kind]={"items":[],"positions":[]}
        groups[e.kind].items.append(e)
        groups[e.kind].positions.append(row.get_index())
    # Load native pages before sorting. Require progress on every request.
    if more and not more.disabled and not groups.is_empty() and children.size()>expanded_to:
        expanded_to=children.size()
        more.pressed.emit()
        return
    expanded_to=0
    # Search spans tabs. Give each matching kind its own controls and keep
    # Any, unrelated actions and each other kind's original row positions.
    var shown:=0
    var layout_changed:=false
    for kind in bars:
        var f:Filters=bars[kind]
        if f.bar.visible!=groups.has(kind):
            f.bar.visible=groups.has(kind)
            layout_changed=true
        if groups.has(kind):
            shown+=_apply(kind,f,groups[kind],children)
    for i in children.size():
        if children[i].get_index()!=i:
            rows.move_child(children[i],i)
    visible=not groups.is_empty()
    var empty:=shown==0 and visible
    if empty_hint.visible!=empty:
        empty_hint.visible=empty
        layout_changed=true
    if layout_changed and panel.has_method("QueueFit"):
        panel.call("QueueFit")

func _apply(kind:String,f:Filters,group:Dictionary,children:Array) -> int:
    var shown:=0
    var items:Array=group.items
    items.sort_custom(f.before)
    for i in items.size():
        var e:Dictionary=items[i]
        var keep:bool=(f.hidden_tiers & (1 << (e.tier-1)))==0
        e.row.visible=keep
        if keep:
            shown+=1
        children[group.positions[i]]=e.row
        var value:=String.num(e.weight,3) if e.weight>=0 else "?"
        _note(e.button,"Base weight "+value,f.rarity)
    f.count_label.text="%s  %d / %d"%[SECTIONS[kind].capitalize(),shown,items.size()]
    f.count_label.add_theme_color_override("font_color",JADE if shown else Color("e8c66e"))
    for i in f.tier_buttons.size():
        var enabled:bool=(f.hidden_tiers & (1 << i))==0
        f.tier_buttons[i].set_pressed_no_signal(enabled)
        f.tier_buttons[i].self_modulate=Color.WHITE if enabled else Color("908894")
    f.by_grade.set_pressed_no_signal(not f.rarity)
    f.by_weight.set_pressed_no_signal(f.rarity)
    var arrow:=" ↓" if f.descending else " ↑"
    f.by_grade.text="Tier"+("" if f.rarity else arrow)
    f.by_weight.text="Rarity"+(arrow if f.rarity else "")
    return shown

func _note(b:Button,caption:String,enabled:bool) -> void:
    var label:=b.get_node_or_null("LotusNote") as Label
    if not label and enabled:
        label=Label.new()
        label.name="LotusNote"
        label.set_meta("caption",caption)
        label.add_theme_font_size_override("font_size",13)
        label.add_theme_color_override("font_color",DIM)
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        label.mouse_filter=Control.MOUSE_FILTER_IGNORE
        b.add_child(label)
        label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        label.offset_right=-12
        b.resized.connect(_fit_note.bind(b,label))
    if label:
        label.set_meta("enabled",enabled)
        _fit_note(b,label)

func _fit_note(b:Button,label:Label) -> void:
    var font:=b.get_theme_font("font")
    var title_width:=font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
    # Long spirit wood names can occupy nearly all of a folded row.
    var room:=b.size.x-title_width-84
    var caption:String=label.get_meta("caption")
    var note_font:=label.get_theme_font("font")
    if note_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>room:
        caption=caption.replace("Base weight ","Weight ")
    label.text=caption
    label.visible=label.get_meta("enabled",false) and room>note_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
