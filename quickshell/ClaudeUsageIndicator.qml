import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// One ring per Claude account showing 5h session usage. Hover for details, click to refresh.
// Installed by claude-session-usage/install.sh.
MouseArea {
    id: root
    implicitWidth: row.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight
    visible: ClaudeUsage.accounts.length > 0
    hoverEnabled: !Config.options.bar.tooltips.clickToShow
    acceptedButtons: Qt.LeftButton
    onClicked: ClaudeUsage.refresh()

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: ClaudeUsage.accounts

            RowLayout {
                id: account
                required property var modelData
                readonly property bool warning: modelData.sessionPct >= 0.8
                spacing: 3

                ClippedFilledCircularProgress {
                    id: ring
                    Layout.alignment: Qt.AlignVCenter
                    lineWidth: Appearance.rounding.unsharpen
                    value: account.modelData.sessionPct
                    implicitSize: 20
                    colPrimary: account.warning ? Appearance.colors.colError : Appearance.colors.colOnSecondaryContainer
                    accountForLightBleeding: !account.warning
                    enableAnimation: false

                    Item {
                        anchors.centerIn: parent
                        width: ring.implicitSize
                        height: ring.implicitSize
                        MaterialSymbol {
                            anchors.centerIn: parent
                            font.weight: Font.DemiBold
                            fill: 1
                            text: account.modelData.ok ? ClaudeUsage.iconFor(account.modelData.name) : "cloud_off"
                            iconSize: Appearance.font.pixelSize.normal
                            color: Appearance.m3colors.m3onSecondaryContainer
                        }
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    color: account.warning ? Appearance.colors.colError : Appearance.colors.colOnLayer1
                    font.pixelSize: Appearance.font.pixelSize.small
                    text: `${Math.round(account.modelData.sessionPct * 100)}%`
                }
            }
        }
    }

    ClaudeUsagePopup {
        hoverTarget: root
    }
}
