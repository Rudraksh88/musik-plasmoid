import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// A small list editor for the settings page: entries with a remove button
// each, an editable combo (with suggestions) plus Add, and a hint below.
ColumnLayout {
    id: root

    property var entries: []
    property var suggestions: []
    property string emptyText: ""
    property string hint: ""

    signal added(string text)
    signal removed(int index)

    spacing: Kirigami.Units.smallSpacing

    Label {
        visible: !root.entries || root.entries.length === 0
        text: root.emptyText
        opacity: 0.7
    }

    Repeater {
        model: root.entries

        RowLayout {
            required property string modelData
            required property int index

            Label {
                text: modelData
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                elide: Text.ElideRight
            }
            ToolButton {
                icon.name: "list-remove"
                display: AbstractButton.IconOnly
                text: i18n("Remove")
                onClicked: root.removed(index)
            }
        }
    }

    RowLayout {
        ComboBox {
            id: field
            editable: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 12
            model: root.suggestions
            onAccepted: root.added(editText)
        }
        Button {
            text: i18n("Add")
            icon.name: "list-add"
            onClicked: root.added(field.editText)
        }
    }

    Label {
        visible: root.hint.length > 0
        Layout.maximumWidth: Kirigami.Units.gridUnit * 22
        wrapMode: Text.WordWrap
        opacity: 0.7
        font: Kirigami.Theme.smallFont
        text: root.hint
    }
}
