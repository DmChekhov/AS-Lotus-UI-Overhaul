extends VBoxContainer
## Presentation only. Sort native Gather options without replacing their actions.
## Modern UI, Ascension Sandbox 0.14.19.
const L := preload("res://Lotus/Locale.gd")
const Weights := preload("res://Lotus/GatherWeights.gd")
const CONFIG := "user://lotus_gather.cfg"
const ROMAN := ["I","II","III","IV","V","VI","VII"]
# Keep the original [herbs] section for users upgrading from 0.14.18.
const SECTIONS := {"Herb":"herbs","Ore":"ore","Wood":"wood","Jade":"jade"}
const RU_SECTIONS := {"Herb":"Травы","Ore":"Руда","Wood":"Древесина","Jade":"Нефрит"}
const RU_STOCK := {"overflowing":"изобилие","rich":"богатые","worked":"частично истощены",
    "thinned":"скудные","bare":"почти исчерпаны"}
const RU_ANY := {"Herb":"Любая трава","Ore":"Любая руда","Wood":"Любая древесина","Jade":"Любой нефрит"}
const RU_TIERS := ["Жёлтый ранг","Сокровенный ранг","Земной ранг","Небесный ранг",
    "Бессмертный ранг","Ранг небожителей","Первородный ранг"]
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
            if L.ru():
                var heading: String = b.text
                L.keep(b)
                b.text = RU_SECTIONS[kind] + heading.substr(kind.length())
                b.tooltip_text = _resource_hint(b.tooltip_text)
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
    L.keep(empty_hint)
    empty_hint.text=L.t("All matching materials are hidden. Select All to show them.",
        "Все подходящие материалы скрыты. Нажмите «Все», чтобы их показать.")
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
    L.keep(f.count_label)
    f.count_label.custom_minimum_size.x=128 if L.ru() else 105
    f.count_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    f.count_label.add_theme_font_size_override("font_size",14)
    f.count_label.tooltip_text=L.t("Visible / matching materials. These filters only change the list. Gathering still includes all tiers.",
        "Видно / найдено. Фильтры меняют только список. При сборе по-прежнему попадаются материалы всех рангов.")
    f.bar.add_child(f.count_label)
    for i in ROMAN.size():
        var b:=_button(f.bar,"Tier"+str(i+1),ROMAN[i],40 if L.ru() else 46,true)
        b.tooltip_text=_tier_hint(kind,i)
        b.pressed.connect(_toggle.bind(kind,i))
        f.tier_buttons.append(b)
    var reset:=_button(f.bar,"ShowAll",L.t("All","Все"),51,false)
    reset.tooltip_text=L.t("Show all tiers of "+section+".","Показать все ранги в этой категории.")
    reset.pressed.connect(_reset.bind(kind))
    var gap:=Control.new()
    gap.custom_minimum_size.x=8
    f.bar.add_child(gap)
    f.by_grade=_button(f.bar,"GradeSort",L.t("Tier","Ранг"),94,true)
    f.by_grade.tooltip_text=L.t("Sort "+section+" by tier. Click again to reverse.",
        "Сортировать по рангу. Нажмите ещё раз, чтобы изменить порядок.")
    f.by_grade.pressed.connect(_sort.bind(kind,false))
    f.by_weight=_button(f.bar,"WeightSort",L.t("Rarity","Редкость"),110,true)
    f.by_weight.tooltip_text=L.t("Sort "+section+" by base rarity. Lower weight means rarer finds before local bonuses. Unknown weights come last. Click again to reverse.",
        "Сортировать по базовой редкости. Чем меньше вес, тем реже находка без учёта местных бонусов. Материалы с неизвестным весом всегда в конце. Повторное нажатие меняет порядок.")
    f.by_weight.pressed.connect(_sort.bind(kind,true))

func _tier_hint(kind:String,i:int) -> String:
    if not L.ru():
        return "Show or hide "+Weights.GRADES[i+1]+"-grade "+SECTIONS[kind]+" in the list."
    # Stock and community catalogues use different terms for three grades.
    var title:String=RU_TIERS[i]
    if i==1 and L.game("Mystic").to_lower()=="мистический":
        title="Мистический ранг"
    elif i==5 and L.game("Celestial").to_lower()=="божественный":
        title="Божественный ранг"
    elif i==6 and L.game("Primordial").to_lower()=="изначальный":
        title="Изначальный ранг"
    return "%s · %s · %s\nПоказать или скрыть этот ранг в списке." % [RU_SECTIONS[kind],ROMAN[i],title]

func _button(bar:Control,id:String,caption:String,width:int,toggle:bool) -> Button:
    var b:=Button.new()
    L.keep(b)
    if L.ru():
        b.add_theme_font_size_override("font_size",15)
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
        push_warning(L.t("Lotus: could not save the Gather preferences.","Не удалось сохранить настройки сбора в Lotus."))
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

func _resource_lead(text: String) -> String:
    if text == "whatever turns up.":
        return "Без приоритета."
    var kinds := RegEx.create_from_string("^(\\d+) (?:kinds grow|kind grows) here, tier ([1-7])(?: to ([1-7]))?(?:; (\\d+) spirit woods?, each found with a sapling ([\\d.,]+%) of the time)?\\.?$").search(text)
    if not kinds:
        return L.game(text)
    var result := "Видов — %s. Ранг %s" % [kinds.get_string(1), ROMAN[int(kinds.get_string(2))-1]]
    if not kinds.get_string(3).is_empty():
        result += "–" + ROMAN[int(kinds.get_string(3))-1]
    if not kinds.get_string(4).is_empty():
        result += ". Видов духовных деревьев — %s. Шанс найти саженец — %s" % [kinds.get_string(4), kinds.get_string(5)]
    return result + "."

# The game concatenates the stock report after the action description.
# Translate the known clauses only, preserving unfamiliar conditions.
func _resource_hint(text: String) -> String:
    var match_stock := RegEx.create_from_string("(Herbs|Ore and jade|Wood) here: (\\w+) \\((\\d+) of 100\\); (.+)$").search(text)
    if not match_stock or not RU_STOCK.has(match_stock.get_string(2)):
        return _resource_lead(text)
    var yield_text := match_stock.get_string(4)
    if yield_text == "finds are whole":
        yield_text = "обычный объём сбора"
    elif yield_text == "finds are a tenth larger, and finer":
        yield_text = "сбор на 10% больше, качество выше"
    elif yield_text.begins_with("finds are small"):
        yield_text = yield_text.replace("finds are smaller", "finds are small").replace(
            "finds are small (about ", "сбор около ").replace(" of the usual)", " от обычного").replace(
            " and the land's finest grade is not found", ", высший ранг здесь больше не встречается")
    else:
        yield_text = L.game(yield_text)
    var lead := _resource_lead(text.left(match_stock.get_start()).strip_edges())
    return "%s Запасы %s (%s из 100), %s." % [lead, RU_STOCK[match_stock.get_string(2)], match_stock.get_string(3), yield_text]

func _entry(row:Node) -> Dictionary:
    for b in row.find_children("*","Button",true,false):
        if b.text.begins_with("Any ") or b.has_meta("lotus_any"):
            var any_kind:String=b.get_meta("lotus_any", b.text.substr(4).capitalize())
            if bars.has(any_kind):
                if L.ru() and not b.has_meta("lotus_any"):
                    b.set_meta("lotus_any", any_kind)
                    L.keep(b)
                    b.text = RU_ANY[any_kind]
                    b.tooltip_text = _resource_hint(b.tooltip_text)
                    for line in row.find_children("*","Label",true,false):
                        if line.text.begins_with("whatever turns up."):
                            L.keep(line)
                            line.text = _resource_hint(line.text)
                _note(b,L.t("All tiers","Все ранги"),bars[any_kind].hidden_tiers!=0)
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
        _note(e.button,L.t("Base weight "+value,"Базовый вес "+value.replace(".",",")),f.rarity)
    var category:=L.t(SECTIONS[kind].capitalize(),RU_SECTIONS[kind])
    f.count_label.text="%s  %d / %d"%[category,shown,items.size()]
    f.count_label.add_theme_color_override("font_color",JADE if shown else Color("e8c66e"))
    for i in f.tier_buttons.size():
        var enabled:bool=(f.hidden_tiers & (1 << i))==0
        f.tier_buttons[i].set_pressed_no_signal(enabled)
        f.tier_buttons[i].self_modulate=Color.WHITE if enabled else Color("908894")
    f.by_grade.set_pressed_no_signal(not f.rarity)
    f.by_weight.set_pressed_no_signal(f.rarity)
    var arrow:=" ↓" if f.descending else " ↑"
    f.by_grade.text=L.t("Tier","Ранг")+("" if f.rarity else arrow)
    f.by_weight.text=L.t("Rarity","Редкость")+(arrow if f.rarity else "")
    return shown

func _note(b:Button,caption:String,enabled:bool) -> void:
    var label:=b.get_node_or_null("LotusNote") as Label
    if not label and enabled:
        label=Label.new()
        L.keep(label)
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
    var title_width:=font.get_string_size(L.game(b.text),HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x
    # Long spirit wood names can occupy nearly all of a folded row.
    var room:=b.size.x-title_width-84
    var caption:String=label.get_meta("caption")
    var note_font:=label.get_theme_font("font")
    if note_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x>room:
        caption=caption.replace(L.t("Base weight ","Базовый вес "),L.t("Weight ","Вес "))
    label.text=caption
    label.visible=label.get_meta("enabled",false) and room>note_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
