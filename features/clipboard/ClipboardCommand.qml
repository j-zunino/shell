import QtQuick
import qs.config
import qs.features.palette

Command {
    id: root

    title: "Clipboard history"
    alias: "clip"
    keywords: ["paste", "copy", "!"]
    icon: Icons.clip
    view: Component {
        ClipboardView {}
    }
}
