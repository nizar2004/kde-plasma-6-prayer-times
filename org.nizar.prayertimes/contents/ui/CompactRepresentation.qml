import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

QQC2.Button {
    id: root

    required property PlasmoidItem plasmoidItem
    required property string tooltipText

    Layout.minimumWidth: 28
    Layout.minimumHeight: 28
    Layout.preferredWidth: 28
    Layout.preferredHeight: 28
    implicitWidth: 28
    implicitHeight: 28
    padding: 0
    flat: true
    focusPolicy: Qt.StrongFocus
    background: Item {}

    Accessible.name: i18n("Prayer Times")
    Accessible.description: tooltipText
    Accessible.role: Accessible.Button

    onClicked: {
        // Plasma 6 keeps expanded/hideOnWindowDeactivate on PlasmoidItem.
        // This is the Plasma 6 equivalent of plasmoid.expanded = !plasmoid.expanded.
        plasmoidItem.expanded = !plasmoidItem.expanded;
    }

    // The tray uses the same supplied vector artwork as the popup header.
    // Image preserves the artwork's original gold fill instead of converting
    // it into a flat theme mask.
    Image {
        id: trayLogo

        anchors.fill: parent
        anchors.margins: 1
        source: Qt.resolvedUrl("../icons/logo.svg")
        sourceSize.width: Math.max(1, Math.round(trayLogo.width))
        sourceSize.height: Math.max(1, Math.round(trayLogo.height))
        fillMode: Image.PreserveAspectFit
        smooth: true
        opacity: root.hovered ? 1.0 : 0.92
    }
}
