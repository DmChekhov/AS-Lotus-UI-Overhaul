extends RefCounted

# Read the game's active locale, including when it changes in Settings.
# Both the stock translation and an external ru.csv use the same locale.
static func ru() -> bool:
    return TranslationServer.get_locale().get_slice("_", 0).get_slice("-", 0).to_lower() == "ru"

static func t(en: String, ru_text: String) -> String:
    return ru_text if ru() else en

# Only for Lotus-owned strings that are already ready for display. In
# particular, the game's catalogue would translate "II" as a full word.
static func keep(node: Node) -> void:
    if ru():
        node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED

static func game(en: String) -> String:
    return String(TranslationServer.translate(en)) if ru() else en

# These are display labels in the modern UI. Leave keys, callbacks, item
# counts and selection state with the original game controls.
static func compact(btn: Button) -> void:
    if not is_instance_valid(btn) or not ru():
        return
    var title := btn.text
    if title.replace("\u00a0", "").strip_edges() == "Guide" and str(btn.get_meta("shortcut_action", "")) == "hub.guide":
        title = "Справка\u00a0\u00a0"
    elif title.begins_with("Formation disks ("):
        title = title.replace("Formation disks", "Диски формаций")
    elif title.begins_with("You buy ("):
        title = title.replace("You buy", "Купить")
    elif title.begins_with("You sell ("):
        title = title.replace("You sell", "Продать")
    elif title == "Finger guards: empty":
        title = "Напальчники: пусто"
    elif title == "Clear" and btn.tooltip_text == "untick everything on both sides":
        title = "Сбросить"
    else:
        return
    keep(btn)
    btn.text = title
    if not btn.tooltip_text.is_empty():
        btn.tooltip_text = game(btn.tooltip_text)

# Match the original game markup rather than the translated display text.
static var _tags: RegEx

static func raw(rich: RichTextLabel) -> String:
    if not ru() or not rich.bbcode_enabled or rich.text.is_empty():
        return rich.get_parsed_text()
    if _tags == null:
        _tags = RegEx.new()
        _tags.compile("\\[/?(?:color|b|i|u|s|url|font|font_size|outline_color|outline_size|bgcolor|hint|center|right|left)(?:[= ][^\\]]*)?\\]")
    return _tags.sub(rich.text, "", true)
