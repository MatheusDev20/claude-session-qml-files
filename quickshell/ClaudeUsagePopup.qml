import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

// Installed by claude-session-usage/install.sh.
StyledPopup {
    id: root

    function pct(v) { return `${Math.round(v * 100)}%`; }

    Row {
        anchors.centerIn: parent
        spacing: 16

        Repeater {
            model: ClaudeUsage.accounts

            Column {
                required property var modelData
                anchors.top: parent.top
                spacing: 8

                StyledPopupHeaderRow {
                    icon: ClaudeUsage.iconFor(modelData.name)
                    label: modelData.plan.length > 0 ? `${modelData.name} (${modelData.plan})` : modelData.name
                }
                Column {
                    spacing: 4
                    StyledPopupValueRow {
                        icon: "timer"
                        label: Translation.tr("Session (5h):")
                        value: root.pct(modelData.sessionPct)
                    }
                    StyledPopupValueRow {
                        icon: "restart_alt"
                        label: Translation.tr("Resets in:")
                        value: ClaudeUsage.formatReset(modelData.sessionResetsAt)
                    }
                    StyledPopupValueRow {
                        icon: "calendar_month"
                        label: Translation.tr("Weekly:")
                        value: root.pct(modelData.weeklyPct)
                    }
                    StyledPopupValueRow {
                        visible: modelData.weeklyOpusPct >= 0
                        icon: "star"
                        label: "Opus (week):"
                        value: root.pct(modelData.weeklyOpusPct)
                    }
                    StyledPopupValueRow {
                        visible: modelData.weeklySonnetPct >= 0
                        icon: "bolt"
                        label: "Sonnet (week):"
                        value: root.pct(modelData.weeklySonnetPct)
                    }
                    StyledPopupValueRow {
                        icon: "restart_alt"
                        label: Translation.tr("Week resets:")
                        value: ClaudeUsage.formatReset(modelData.weeklyResetsAt)
                    }
                    StyledText {
                        visible: !modelData.ok
                        text: modelData.error ?? ""
                        color: Appearance.colors.colError
                        font.pixelSize: Appearance.font.pixelSize.small
                    }
                }
            }
        }

        StyledText {
            visible: ClaudeUsage.error.length > 0
            text: ClaudeUsage.error
            color: Appearance.colors.colError
            font.pixelSize: Appearance.font.pixelSize.small
        }
    }
}
