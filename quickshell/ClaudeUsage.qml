pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Claude plan usage (5-hour session + weekly) for every local Claude Code account.
 * Installed by claude-session-usage/install.sh. Do not edit the installed copy.
 */
Singleton {
    id: root

    property string scriptPath: "@SCRIPT_PATH@"
    property int updateInterval: 180000 // 3 min

    // [{ name, ok, error, plan, sessionPct, weeklyPct, weeklyOpusPct, weeklySonnetPct,
    //    sessionResetsAt, weeklyResetsAt }]  (pct values are 0..1, -1 = n/a)
    property var accounts: []
    property string error: ""
    property var lastUpdated: null

    function refresh() {
        if (!fetcher.running) fetcher.running = true;
    }

    function formatReset(date) {
        if (!date) return "—";
        const mins = Math.max(0, Math.round((date.getTime() - Date.now()) / 60000));
        const d = Math.floor(mins / 1440), h = Math.floor((mins % 1440) / 60), m = mins % 60;
        if (d > 0) return `${d}d ${h}h`;
        if (h > 0) return `${h}h ${m}m`;
        return `${m}m`;
    }

    function iconFor(name) {
        if (name === "work") return "work";
        if (name === "personal") return "person";
        return "neurology";
    }

    Timer {
        interval: root.updateInterval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: fetcher
        command: ["/usr/bin/python3", root.scriptPath]
        stdout: StdioCollector {
            onStreamFinished: {
                let res;
                try {
                    res = JSON.parse(text.trim());
                } catch (e) {
                    root.error = "bad output from script";
                    return;
                }
                root.error = "";
                const prev = {};
                for (const a of root.accounts) prev[a.name] = a;
                const pct = w => w ? w.pct / 100 : -1;
                root.accounts = (res.accounts ?? []).map(a => {
                    if (!a.ok) {
                        // keep last good numbers, just flag the error
                        const old = prev[a.name];
                        return Object.assign({}, old ?? {
                            name: a.name, plan: a.plan ?? "", sessionPct: 0, weeklyPct: 0,
                            weeklyOpusPct: -1, weeklySonnetPct: -1,
                            sessionResetsAt: null, weeklyResetsAt: null
                        }, { ok: false, error: a.error ?? "unknown error" });
                    }
                    return {
                        name: a.name, ok: true, error: "", plan: a.plan ?? "",
                        sessionPct: Math.max(0, pct(a.five_hour)),
                        weeklyPct: Math.max(0, pct(a.seven_day)),
                        weeklyOpusPct: pct(a.seven_day_opus),
                        weeklySonnetPct: pct(a.seven_day_sonnet),
                        sessionResetsAt: a.five_hour?.resets_at ? new Date(a.five_hour.resets_at) : null,
                        weeklyResetsAt: a.seven_day?.resets_at ? new Date(a.seven_day.resets_at) : null
                    };
                });
                root.lastUpdated = new Date();
            }
        }
    }
}
