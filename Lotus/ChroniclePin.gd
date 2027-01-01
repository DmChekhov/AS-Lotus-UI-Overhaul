extends Button
## Pin the live, game-maintained brief log across modern tabs. Never change Prefs.
const L := preload("res://Lotus/Locale.gd")
var screen: Control
var brief: RichTextLabel
var status: VBoxContainer
var side: VBoxContainer
var scroll: ScrollContainer
var gauge: Control
var elapsed := 0.0
var pinned := false
var can_pin := false
var queued := false

static func install(game: Control) -> void:
    var log_view := game.get("briefChronicle") as RichTextLabel
    var native_side := game.get("tabSide") as VBoxContainer
    var stats := game.get("statusBox") as VBoxContainer
    if not log_view or not native_side or not stats or not game.has_method("ShowLeft"):
        return
    var area := log_view.get_parent().get_parent() as ScrollContainer
    if not area or not area.get_parent() is VBoxContainer or area.get_parent().has_node("LotusPin"):
        return
    var pin = new()
    pin.screen = game
    pin.brief = log_view
    pin.side = native_side
    pin.status = stats
    pin.scroll = area
    pin.name = "LotusPin"
    area.get_parent().add_child(pin)
    area.get_parent().move_child(pin, area.get_index())
    pin._setup()

func _setup() -> void:
    L.keep(self)
    theme_type_variation = &"TabButton"
    add_theme_font_size_override("font_size", 15)
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    var source := screen.get("qiBar") as Control
    if source and source.get_script() and source.get_script().can_instantiate():
        gauge = source.get_script().new()
        gauge.name = "LotusProgress"
        gauge.hide()
        get_parent().add_child(gauge)
        get_parent().move_child(gauge, scroll.get_index())
    pressed.connect(_toggle)
    for section in [brief, status, side]:
        section.visibility_changed.connect(_schedule)
    _sync()

func _schedule() -> void:
    # Let ShowLeft finish updating all three siblings before choosing our view.
    if not queued:
        queued = true
        _sync.call_deferred()

func _sync() -> void:
    if not is_inside_tree():
        return
    if status.visible:
        pinned = false
        can_pin = false
    elif brief.visible:
        # Only offer the switch once the game has enabled its live log.
        # It stays available alongside the filters after unpinning on F9.
        can_pin = true
    if pinned:
        side.hide()
        brief.show()
    visible = can_pin
    set_process(pinned and gauge != null)
    if gauge:
        if pinned:
            _progress()
        else:
            gauge.hide()
    text = L.t("Unpin chronicle", "Открепить летопись") if pinned else L.t("Pin chronicle", "Закрепить летопись")
    tooltip_text = L.t("Restore this tab's left panel.", "Вернуть левую панель текущей вкладки.") if pinned else L.t(
        "Keep recent F1 entries here instead of tab filters.", "Оставлять здесь последние события F1 вместо фильтров вкладок.")
    queued = false

func _process(delta: float) -> void:
    elapsed += delta
    if elapsed >= .2 and is_visible_in_tree():
        elapsed = 0.0
        _progress()

func _progress() -> void:
    # Mirror the rendered gauge. During time passage only the overlay has
    # the current snapshot. Never read or update the simulation on its worker.
    var source := screen.get("qiBar") as Control
    var overlay := screen.get("overlay") as Control
    if overlay and overlay.get_script() and overlay.get_script().resource_path.ends_with("/TimeOverlay.cs"):
        var live := overlay.get("qiBar") as Control
        if live and live.get_script() == gauge.get_script():
            source = live
    gauge.visible = source != null and source.visible
    if not gauge.visible:
        return
    var changed := false
    for key in ["Title","Value","Min","Max","Uncertainty","Fill","ShowValue","Inline","Unknown"]:
        var value = source.get(key)
        if gauge.get(key) != value:
            gauge.set(key, value)
            changed = true
    gauge.tooltip_text = source.tooltip_text
    if changed:
        gauge.queue_redraw()

func _toggle() -> void:
    pinned = not pinned
    if not pinned:
        screen.call("ShowLeft")
    scroll.scroll_vertical = 0
    _sync()
