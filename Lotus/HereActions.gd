extends RefCounted
## F3 / Here, card view in Ascension 0.14.19.
## Keep live buttons intact. Only missing, recurring actions need a stand-in.
const L := preload("res://Lotus/Locale.gd")
const HEIGHT := 102
# PlaceIcons.Icon and its normal foreground colour. Godot converts a null
# String argument to "", which is not a valid tint for LocationTab.Card.
const COIN := [4,"ffd76a"]
const SWORDS := [5,"d9c9a3"]
const HOUSE := [6,"d0573f"]
const STAR := [8,"b98cff"]
const SCROLL := [9,"e8dcb8"]
const CROSS := [12,"d9c9a3"]
const HAMMER := [13,"9fc3e8"]
const PERSON := [16,"e8c9a0"]
const FISH := [23,"e8c66e"]
const FESTIVALS := {1:"Lantern Festival",5:"Dragon Boat Festival",7:"Qixi, the Night of Lovers",
    8:"Mid-Autumn Festival",9:"Double Ninth Festival"}

# Match native source text before costs, names or counts. Alternatives share
# a slot. Optional stand-in fields: English title, icon, hint, RU title, RU hint.
# The English title also keys the live timetable, regardless of UI language.
const MERCHANT := ["Visit the travelling merchant","Travelling merchant",COIN,
    "The travelling merchant isn't here this month. Visits last one month.",
    "Заезжий торговец","В этом месяце торговца здесь нет. Он приезжает на один месяц."]
const MARKET := [
    ["Stone gambling"], ["Food stalls"], ["Open a shop of your own|Your shop ("],
    ["Buy a stake in its trade|Your stake in a business"], ["Send a caravan"],
    MERCHANT,
]
const AUCTION := [
    ["Attend the grand auction","Grand auction",COIN,
        "The grand auction is held once a year. Check the calendar for the next date.",
        "Большой аукцион","Большой аукцион проходит раз в год. Ближайшая дата указана в календаре."],
    ["Consign to the auction"], ["Consign several"],
    ["Your consignments here","Your consignments",COIN,"You have no items up for auction here.",
        "Ваши лоты","Вы ничего не выставили на этот аукцион."],
]
const UNDERWORLD := [
    ["The black market"], ["The assassins' guild"], ["The soul shelf"],
]
const BUYERS := ["Ask who buys souls","Ask who buys souls",COIN,
    "Soul buyers make offers only in times of need.",
    "Покупатели душ","Покупатели делают предложения, только когда им нужны души."]
const TOWN := [
    ["Wed a townsperson"], ["Teahouse"], ["Help the mortals"], ["Request board"],
    ["Hire a guard","Hire a guard",PERSON,"No guards are available for hire here.",
        "Нанять охранника","Здесь нет свободных охранников."],
    ["Find work","Find work",HAMMER,"There is no work available to you here.",
        "Найти работу","Здесь для вас нет работы."],
    ["Keep the ","Festival",STAR,"There is no festival here this month.",
        "Праздник","В этом месяце здесь нет праздников."],
    ["Mortal callings"],
]
const MASK := ["Commission a mask","Commission a mask",PERSON,
    "You already have a mask. You can only commission one at a time.",
    "Заказать маску","У вас уже есть маска. Вторую заказать нельзя."]
const ERRANDS := [
    ["Adopt an orphan"], ["Your requests (","Your requests",SCROLL,
        "No active requests. Accept a request from the request board.",
        "Ваши поручения","У вас нет поручений. Возьмите одно с доски поручений."],
    ["See a physician","See a physician",CROSS,"You have no lingering afflictions to treat.",
        "К лекарю","У вас нет затяжных недугов, требующих лечения."],
    ["Ask the shaman","Ask the shaman",HOUSE,"No shaman is available for a rite here.",
        "К шаману","Здесь нет шамана, который мог бы провести обряд."],
]
const SERVICES := [
    ["The temple...|Your temple..."], ["Gambling hall:|Raise a gambling hall"],
    ["Fortune-teller"], ["Heavenly Pavilion"], ["Hire a boat"], ["The old gate"],
]
const MORTALS := [
    ["Render its mortals"], ["Look for the desperate","Look for the desperate",HOUSE,
        "Requires a cultivator in the lower world with soul contracts enabled.",
        "Найти отчаявшихся","Доступно практикам в нижнем мире, если включены договоры на души."],
    ["Break the market open"], ["Lead them out by night"], ["Slaughter its mortals"],
]
const CONTEST := [
    ["Fighting pit"], ["Bet on a bout"],
    ["Enter the contest","Enter the contest",SWORDS,"This venue isn't taking contest entries now.",
        "Участвовать","Сейчас здесь нет записи на состязание."],
    ["The bouts...","The bouts",SWORDS,"There is no active tournament bracket here.",
        "Поединки","Сейчас здесь не проходит турнир."],
    ["Place a bet...","Place a bet",SWORDS,"Tournament bets open here before the first round.",
        "Сделать ставку","Ставки на турнир принимают до первого раунда."],
]
const SEEK := [
    ["Plan a venture|Your venture:"], ["Fish the River of Time"],
    ["Explore (1 month)"], ["Explore a year"], ["Gather..."], ["Where can I find"],
    ["Hunt beasts"], ["Hunt a particular beast"], ["Waylay travellers"],
    ["Lay a bait"], ["Wait in ambush"], ["Prepare this ground"],
    ["Search for hidden treasure|Dig up the hidden cache"],
    ["Fish the ","Go fishing",FISH,"Fishing requires suitable water here.",
        "На рыбалку","Поблизости нет подходящего места для рыбалки."],
]
const BAIT := ["Take up your bait","Take up your bait",[0,"ffd76a"],"You have no bait laid here.",
    "Забрать приманку","Вы не оставляли здесь приманку."]

static func arrange(tab: VBoxContainer, column: VBoxContainer) -> void:
    if not tab.has_method("Card"):
        return
    var skyline: TextureRect
    var summary: RichTextLabel
    var heading := ""
    var flows := {}
    for node in column.get_children():
        if node is TextureRect and node.custom_minimum_size.y==112:
            skyline=node
        elif node is RichTextLabel and skyline and not summary:
            summary=node
        elif node is HBoxContainer:
            heading=_heading(node)
        elif node is HFlowContainer and heading:
            if _has_cards(node):
                flows[heading]=node
            heading=""
    if not summary or flows.is_empty():
        return
    var place:=L.raw(summary).get_slice("\n",0)
    var city:=place.begins_with("Cultivator City")
    var gate:=place.begins_with("Sect Mountain Gate")
    var low:=flows.get("Low Quarter") as HFlowContainer
    # The board is a stable marker for the town menu even if the town's
    # type has a custom display name. Beasts and special realms differ.
    var settlement:bool=low!=null and _has(low,"Request board")
    if settlement:
        var market:=flows.get("Market Quarter") as HFlowContainer
        if market:
            var trade:=MARKET.duplicate()
            if city or _has(market,"Consign to the auction"):
                trade.append_array(AUCTION)
            if _has(market,"The black market"):
                trade.append_array(UNDERWORLD)
                if _has(market,"The soul shelf"):
                    trade.append(BUYERS)
            _place(tab,market,trade,_fair_dates(column))
        var street:=TOWN.duplicate()
        var dates: Dictionary={}
        # Mask commissions and mortal callings are both absent above the clouds.
        if _has(low,"Mortal callings"):
            street.append(MASK)
            if not _has(low,"Keep the "):
                dates=_festival_date(tab)
        street.append_array(ERRANDS)
        street.append_array(SERVICES)
        street.append_array(MORTALS)
        _place(tab,low,street,dates)
        if city and flows.has("Arena"):
            _place(tab,flows["Arena"],CONTEST)
        if flows.has("High Quarter"):
            _place(tab,flows["High Quarter"],[["Surgery table"],["Attend "],["Give a lecture"]])
    if gate and flows.has("Foot of the Mountain") and _has(flows["Foot of the Mountain"],"Explore ("):
        var market:=flows.get("Market Street") as HFlowContainer
        if not market:
            market=_market_street(tab,column)
        if market:
            _place(tab,market,[MERCHANT],_fair_dates(column))
    for name in ["Seek and gather","Outskirts and Fields","Foot of the Mountain"]:
        var row:=flows.get(name) as HFlowContainer
        if not row or not _has(row,"Fish the River of Time"):
            continue
        var plan:=SEEK.duplicate()
        if _has(row,"Lay a bait"):
            plan.append(BAIT)
        _place(tab,row,plan)
    if settlement or gate or flows.has("Seek and gather"):
        # A weather report normally adds a line above all cards. Use that
        # space from the panorama while keeping the entire report readable.
        summary.resized.connect(_balance.bind(skyline,summary))

static func _balance(skyline: TextureRect, summary: RichTextLabel) -> void:
    if is_instance_valid(skyline) and summary.size.y>0:
        skyline.custom_minimum_size.y=clampf(169.0-summary.size.y,44.0,119.0)

static func _heading(box: HBoxContainer) -> String:
    if box.get_child_count()!=2 or not box.get_child(0) is TextureRect:
        return ""
    var title:=box.get_child(1)
    if title is RichTextLabel:
        return L.raw(title).get_slice("  ",0)
    return title.text if title is Label else ""

static func _has_cards(flow: HFlowContainer) -> bool:
    for b in flow.get_children():
        if b is Button and b.icon and b.custom_minimum_size.x>=100 and b.custom_minimum_size.y>=60:
            return true
    return false

static func _has(flow: HFlowContainer, prefix: String) -> bool:
    for b in flow.get_children():
        if b is Button and b.text.begins_with(prefix):
            return true
    return false

static func _fair_dates(column: VBoxContainer) -> Dictionary:
    # Read the town's own timetable. The visited place determines the dates.
    var dates: Dictionary={}
    for label in column.find_children("*","Label",true,false):
        if not label.text.begins_with("Travelling merchant: ") and not label.text.begins_with("Grand auction: "):
            continue
        for line in label.text.split("  ·  "):
            var service:String=line.get_slice(": ",0)
            if service in ["Travelling merchant","Grand auction"] and "this month" not in line:
                dates[service]=_fair_hint(line,service) if L.ru() else line
        break
    return dates

static func _until(months: int) -> String:
    if months==1:
        return L.t("next month","в следующем месяце")
    return L.t("in %d months","через %d мес.")%months

static func _fair_hint(line: String, service: String) -> String:
    # Fairs.When supplies both the calendar month and the time left. Keep
    # those numbers even when the catalogue has no entry for the whole line.
    var pattern:=RegEx.create_from_string(r": the (.+?) \((\d+)\) \(in (\d+) months?\)(?: \(a (\w+) city, about (\d+) lots\))?$")
    var date:=pattern.search(line)
    if not date:
        return L.game(line)
    var title:="Странствующий торговец" if service=="Travelling merchant" else "Большой аукцион"
    var timing:="%s (%s) · %s"%[L.game(date.get_string(1)),date.get_string(2),_until(int(date.get_string(3)))]
    var hint:=title+"\n"+timing
    if date.get_string(5)!="":
        var sizes:={"modest":"Небольшой","prosperous":"Зажиточный","great":"Богатый"}
        if not sizes.has(date.get_string(4)):
            return L.game(line)
        hint+="\n%s город · около %s лотов"%[sizes[date.get_string(4)],date.get_string(5)]
    return hint

static func _festival_date(tab: VBoxContainer) -> Dictionary:
    # Town customs can add festivals between regular dates. Only announce
    # a regular festival and let the game's live button override this hint.
    var screen: Node=tab
    while screen and not (screen.get_script() and screen.get_script().resource_path=="res://src/Ui/GameScreen.cs"):
        screen=screen.get_parent()
    if not screen:
        return {}
    for label in screen.find_children("*","Label",true,false):
        if not label.text.begins_with("Year ") or not label.text.ends_with(")"):
            continue
        var month:=int(label.text.get_slice("(",1).trim_suffix(")"))
        if month<1 or month>12 or FESTIVALS.has(month):
            return {}
        for delta in range(1,13):
            var next:=(month+delta-1)%12+1
            if FESTIVALS.has(next):
                var hint:=L.t("No festival here this month.\n%s · Month %d (%s)",
                    "В этом месяце здесь нет праздников.\n%s · %d-й месяц (%s)")
                return {"Festival":hint % [L.game(FESTIVALS[next]),next,_until(delta)]}
    return {}

static func _place(tab: VBoxContainer, flow: HFlowContainer, layout: Array, hints: Dictionary={}) -> void:
    if flow.has_meta("lotus_slots"):
        return
    flow.set_meta("lotus_slots",true)
    var available:=flow.get_children()
    var index:=0
    for slot in layout:
        var b:=_take(available,slot[0])
        if not b:
            if slot.size()==1:
                continue
            b=Button.new()
            L.keep(b)
            b.text=L.t(slot[1],slot[4])
            b.disabled=true
            b.focus_mode=Control.FOCUS_NONE
            b.tooltip_text=hints.get(slot[1],L.t(slot[3],slot[5]))
            b.set_meta("lotus_inactive",true)
            tab.call("Card",b,slot[2][0],slot[2][1])
            flow.add_child(b)
        elif L.ru() and slot[0]=="Keep the ":
            # The stock "Keep the {0}" means keeping an item. Use the name
            # of the live festival, including local festivals, on this card.
            var festival:=L.game(b.text.trim_prefix("Keep the "))
            var tip:=L.game(b.tooltip_text)
            L.keep(b)
            b.text=festival
            b.tooltip_text=tip
        flow.move_child(b,index)
        index+=1
    # Never remove an unrecognised or repeated action. It keeps its original
    # button and order after the regular slots, including one-off encounters.

static func _take(available: Array, prefixes: String) -> Button:
    for prefix in prefixes.split("|"):
        for b in available:
            if b is Button and b.icon and b.text.begins_with(prefix):
                available.erase(b)
                return b
    return null

static func _market_street(tab: VBoxContainer, column: VBoxContainer) -> HFlowContainer:
    # At a sect gate the trader may be the only trade action. Reserve its
    # heading as well, otherwise the entire mountain moves down on arrival.
    for node in column.get_children():
        if not node is HBoxContainer or _heading(node) not in ["Arena","Foot of the Mountain"]:
            continue
        var at:=node.get_index()
        var title:=tab.call("CardHeading","Market Street",COIN[0]) as HBoxContainer
        # Match the district heading's font, wrapping and height.
        if node.get_child(1) is RichTextLabel:
            var words:=node.get_child(1).duplicate(0) as RichTextLabel
            L.keep(words)
            words.text="[color=#e8c66e]%s[/color]  [color=#a89a84]%s[/color]"%[
                L.game("Market Street"),L.t("where traders meet below the gate","здесь, у ворот, собираются торговцы")]
            title.get_child(1).free()
            title.add_child(words)
        var flow:=HFlowContainer.new()
        column.add_child(title)
        column.move_child(title,at)
        column.add_child(flow)
        column.move_child(flow,at+1)
        return flow
    return null
