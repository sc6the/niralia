import QtQuick
import ".."

// Base of every widget. Content is drawn for a design size and scales with the widget.
Item {
    id: body
    property var frame: null
    property real designWidth: 280
    property real designHeight: 200
    readonly property string look: frame?.lookKey ?? ""
    readonly property real u: Math.max(.4, Math.min(width / designWidth, height / designHeight))
    // Set by widgets with a text field, so that a click gives them the keyboard.
    property bool wantsKeyboard: false

    function px(size: real): int { return Math.max(8, Math.round(size * u)); }
    function option(key: string): var { return WidgetStore.option(frame?.widget, key); }
    function save(key: string, value: var): void { WidgetStore.configure(frame.widgetId, key, value); }
}
