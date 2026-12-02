#!/usr/bin/env bash
# Install / remove the Claude usage widget in the illogical-impulse Quickshell bar.
#   ./install.sh            install (or reinstall after editing files here)
#   ./install.sh uninstall  remove everything this script added
#   ./install.sh status     show what is installed
set -euo pipefail

PROJECT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
QS="${QS_CONFIG:-$HOME/.config/quickshell/ii}"
SERVICE="$QS/services/ClaudeUsage.qml"
INDICATOR="$QS/modules/ii/bar/ClaudeUsageIndicator.qml"
POPUP="$QS/modules/ii/bar/ClaudeUsagePopup.qml"
BAR="$QS/modules/ii/bar/BarContent.qml"
MARKER="// claude-session-usage"
LINE="            ClaudeUsageIndicator {} $MARKER"

die() { echo "error: $*" >&2; exit 1; }

remove_bar_line() {
    [[ -f "$BAR" ]] && grep -qF "$MARKER" "$BAR" && sed -i "\#$MARKER#d" "$BAR"
    return 0
}

add_bar_line() {
    grep -qF "$MARKER" "$BAR" && return 0
    # Insert after the closing brace of the first "Resources {" block.
    local tmp; tmp="$(mktemp)"
    awk -v line="$LINE" '
        !done && /^[[:space:]]*Resources[[:space:]]*\{/ { inres = 1 }
        { print }
        inres && /^[[:space:]]*\}[[:space:]]*$/ { print line; inres = 0; done = 1 }
        END { if (!done) exit 3 }
    ' "$BAR" > "$tmp" || { rm -f "$tmp"; die "could not find the Resources block in $BAR"; }
    cat "$tmp" > "$BAR"   # keep the original file's inode/permissions
    rm -f "$tmp"
}

do_install() {
    [[ -d "$QS" ]] || die "Quickshell config not found at $QS (set QS_CONFIG)"
    [[ -f "$BAR" ]] || die "$BAR not found"
    sed "s#@SCRIPT_PATH@#$PROJECT/claude_usage.py#" "$PROJECT/quickshell/ClaudeUsage.qml" > "$SERVICE"
    cp "$PROJECT/quickshell/ClaudeUsageIndicator.qml" "$INDICATOR"
    cp "$PROJECT/quickshell/ClaudeUsagePopup.qml" "$POPUP"
    add_bar_line
    echo "installed into $QS (Quickshell reloads automatically)"
}

do_uninstall() {
    remove_bar_line
    rm -f "$SERVICE" "$INDICATOR" "$POPUP"
    echo "removed from $QS"
}

do_status() {
    for f in "$SERVICE" "$INDICATOR" "$POPUP"; do
        [[ -f "$f" ]] && echo "present  $f" || echo "missing  $f"
    done
    grep -qF "$MARKER" "$BAR" 2>/dev/null && echo "present  bar line in $BAR" || echo "missing  bar line in $BAR"
}

case "${1:-install}" in
    install)   do_install ;;
    uninstall|remove) do_uninstall ;;
    status)    do_status ;;
    *) echo "usage: $0 [install|uninstall|status]"; exit 1 ;;
esac
