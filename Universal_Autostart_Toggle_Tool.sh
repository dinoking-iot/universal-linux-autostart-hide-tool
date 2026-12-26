#!/usr/bin/env bash
# =============================================================================
# Universal Autostart Toggle Tool v3 / Cong cu bat-tat tu chay an v3
#
# Usage / Cach dung:
#   ./Universal_Autostart_Toggle_Tool.sh /path/to/app.desktop
#   (or drag & drop a .desktop file onto this script / hoac keo-tha file .desktop)
# Run again with the same app to remove it (toggle) / Chay lai de go bo (bat-tat).
#   ./Universal_Autostart_Toggle_Tool.sh            -> pick an app from a list
#   ./Universal_Autostart_Toggle_Tool.sh --pin      -> create menu launcher (then add to panel)
#   ./Universal_Autostart_Toggle_Tool.sh --unpin    -> remove that launcher
#
# -----------------------------------------------------------------------------
# AI CHANGELOG / NHAT KY LOI & BAN VA (do not repeat fixed bugs / khong sua lai)
# -----------------------------------------------------------------------------
# v1  BUG: stray "Use code with caution." lines broke the script.
#     BUG: rm -rf $LOCKDIR right before mkdir -> lock never worked.
#     BUG: runner built with echo+sed (quote/escape errors); kdocker got a PID
#          where it needs a window id.
# v2  FIX: flock lock, printf %q runner, yad tray, xdotool/kdotool/kdocker.
#     RESULT (log 09/10/2026, BigLinux, KDE Wayland):
#       Discord OK (--start-minimized).
#       Sober NOT hidden: its .desktop has no StartupWMClass and Exec starts with
#         "flatpak", so the class fell back to "flatpak" (never matches); kdotool
#         was missing and xdotool only sees XWayland windows.
#       Tray NOT visible: yad "notification" uses GtkStatusIcon, which does not
#         work on a native-Wayland GTK backend; yad stderr was also discarded.
#       Log flooded by app stdout (hundreds of lines) -> real errors hard to find.
# v3  FIX: window matching uses several hints (flatpak app id, --command=, Name...)
#          instead of the word "flatpak".
#     FIX: KDE Wayland -> a temporary KWin script (via D-Bus, no extra package)
#          minimizes the first matching new window; it is unloaded afterwards.
#     FIX: yad is started with GDK_BACKEND=x11 (XEmbed -> Plasma tray); if it dies,
#          a PyQt tray is tried; yad/python errors now go to the log.
#     FIX: flatpak field codes "@@u @@" stripped from Exec.
# v3.1 FIX: tray inherited the flock fd 9 and kept the lock forever -> install/uninstall
#          always failed with "System busy". Tray is now started with.
# v3.3 NEW: run with no argument -> app picker (kdialog/zenity/yad), so the tool can sit
#          in the panel; "--pin" creates a menu launcher (accepts dropped .desktop files),
#          "--unpin" removes it. Error filter narrowed + repeated lines suppressed.
#     RESULT (log 09/10/2026 21:22): Sober hidden OK by KWin script; Discord OK.
#       Discord runner still had the v3.2 filter (runners are only rewritten when the app
#       is toggled off and on again). Roblox "Critical [DFLog::Mimalloc]" info lines passed
#       the filter. Sober icon vanished from the taskbar after closing (not pinned).
# v3.4 NEW: KDE Plasma: apps hidden via KWin are pinned to the Task Manager automatically
#          (D-Bus evaluateScript); removed on uninstall ONLY if this tool added the pin.
#          "--pin" of this tool pins its own launcher the same way. Falls back to a
#          one-line manual instruction. Mimalloc/Build-system lines excluded from errors.
#     RESULT (log 10/10/2026 06:57): Sober + Kate hidden OK. The "Discord" chosen in the list
#       was the Brave web-app (brave-discord.com__-Default), not native Discord:
#       (1) picker dropped entries with the same Name -> native Discord could not be chosen;
#       (2) "*discord*" matched the web-app too, so "--start-minimized" (meaningless for
#           Brave) was used and the Brave window stayed visible;
#       (3) taskbar pin: evaluateScript returns nothing -> result "" counted as an error.
# v3.5 FIX: picker lists every app; duplicate names get "(file name)" appended.
#     FIX: "--start-minimized" only for the NATIVE Discord (exec binary / Flatpak id);
#          web-apps and everything else use the KWin / xdotool hiding path.
#     FIX: taskbar pin is verified by reading the Plasma config (waits up to 20 s)
#          instead of trusting the D-Bus reply.
#     RESULT (log 10/10/2026 07:05): Discord (native, tray), Sober OK. Kate NOT pinned although the
#       log said "EXISTS": plasmashell writes its config file with a delay, so the file still held
#       the old entry right after the user unpinned Kate by hand, and v3.5 skipped the real pin.
# v3.6 FIX: the pin/unpin script is ALWAYS sent to the running plasmashell (it is idempotent:
#          it does nothing if the launcher is already there). The config file is only used to
#          decide the status word / whether this tool "owns" the pin, never to skip the action.
#     NEW: full app output -> Documents/autostart_<app>.log (overwritten each start),
#          only error-like lines are copied into the main log as [APP-ERR].
# =============================================================================
set -u

# ---------- Paths (always the CURRENT user / luon theo nguoi dung hien tai) ----
DOCS_DIR="$(xdg-user-dir DOCUMENTS 2>/dev/null || true)"
if [ -z "$DOCS_DIR" ] || [ "$DOCS_DIR" = "$HOME" ]; then DOCS_DIR="$HOME/Documents"; fi
mkdir -p "$DOCS_DIR"
LOG_FILE="$DOCS_DIR/autostart_toggle.log"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
TARGET_DIR="$HOME/.config/autostart"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="$HOME/.local/state/autostart-toggle"
SESSION_TYPE="${XDG_SESSION_TYPE:-unknown}"
mkdir -p "$TARGET_DIR" "$BIN_DIR"

# ---------- 1. Logging (overwritten each run / ghi de moi lan chay) -----------
{
    echo "====================================================================="
    echo "UNIVERSAL AUTOSTART TOGGLE TOOL v3.6 - DIAGNOSTIC LOG / NHAT KY GO LOI"
    echo "Time / Thoi gian      : $(date)"
    echo "User / Nguoi dung     : ${USER:-$(id -un)}"
    echo "Session / Phien       : $SESSION_TYPE | Desktop: ${XDG_CURRENT_DESKTOP:-unknown}"
    echo "Kernel                : $(uname -r)"
    echo "====================================================================="
} > "$LOG_FILE"

log_step() { echo "[$(date +%H:%M:%S)] $1" >> "$LOG_FILE"; }

# ---------- 2. Bilingual messages (English first / tieng Anh la chinh) --------
MSG_START_TITLE="Processing... / Dang xu ly..."
MSG_START_BODY=$'Configuring autostart. Please wait!\nDang cau hinh tu dong chay. Vui long cho!'
MSG_BUSY_TITLE="System busy / He thong dang ban"
MSG_BUSY_BODY=$'Another operation is running. Please wait!\nMot tac vu khac dang chay. Vui long doi!'
MSG_ERR_INPUT=$'Error: please drag and drop a valid .desktop shortcut!\nLoi: vui long keo-tha mot file shortcut .desktop!'
MSG_ERR_FORMAT=$'Error: invalid file structure or application not found!\nLoi: file khong hop le hoac khong tim thay ung dung!'
MSG_REMOVE_TITLE="Removed! / Da go bo!"
MSG_REMOVE_BODY=$'Autostart for \'%s\' has been removed.\nDa xoa tu dong chay cua \'%s\'.'
MSG_SUCCESS_TITLE="Success! / Thanh cong!"
MSG_SUCCESS_BODY=$'Hidden autostart configured for: \'%s\'\nErrors: %d (details: Documents/autostart_toggle.log)\n\nDa cau hinh tu dong chay an cho: \'%s\'\nSo loi: %d'
MSG_PIN_TITLE="Launcher created! / Da tao loi tat!"
MSG_PIN_BODY=$'Launcher "Autostart Toggle Tool" created in the app menu.
Da tao loi tat trong menu ung dung.'
MSG_PIN_ADDED=$'Pinned to the taskbar.
Da ghim vao thanh taskbar.'
MSG_PIN_EXISTS=$'Already pinned to the taskbar.
Da co san tren thanh taskbar.'
MSG_PIN_MANUAL=$'Auto-pin failed. Right-click the app in the Start menu and choose "Pin to Task Manager".
Ghim tu dong that bai. Bam chuot phai vao ung dung trong menu Start, chon "Pin to Task Manager".'
MSG_UNPIN_TITLE="Launcher removed / Da go loi tat"
MSG_UNPIN_BODY=$'Remove the panel icon manually if it is still there.\nHay go bieu tuong tren panel neu con.'
MSG_PICK_TITLE="Autostart Toggle Tool"
MSG_PICK_TEXT="Choose an app to toggle hidden autostart / Chon ung dung de bat-tat tu chay an"
MSG_NO_PICKER=$'No dialog tool found (kdialog/zenity/yad). Drag a .desktop file onto the script instead.\nKhong co cong cu hop thoai; hay keo-tha file .desktop vao script.'
MSG_WARN_NOHIDE=$'No window-hiding method found for this session.\nThe app will start but its window may stay visible.\nKhong co cach an cua so cho phien nay; ung dung van chay nhung co the khong bi an.'

# ---------- 3. Sticky notification (no alert spam) ----------------------------
NOTIFY_ID=""
send_notification() {
    local title="$1" body="$2" sticky="${3:-false}"
    command -v notify-send >/dev/null 2>&1 || return 0
    if [ "$sticky" = "true" ]; then
        NOTIFY_ID="$(notify-send -p -t 0 "$title" "$body" 2>/dev/null | tr -d '\n')"
    elif [ -n "$NOTIFY_ID" ]; then
        notify-send -r "$NOTIFY_ID" -t 5000 "$title" "$body" 2>/dev/null
        NOTIFY_ID=""
    else
        notify-send -t 5000 "$title" "$body" 2>/dev/null
    fi
}

# ---------- 3a. KDE Plasma: pin / unpin a launcher in the Task Manager ---------
# usage: plasma_launcher add|remove <desktop-file-id>   -> prints a status word
launcher_present() { [ -f "$1" ] && grep -E '^launchers=' "$1" | grep -qF "applications:$2"; }
plasma_launcher() {
    local mode="$1" id out js cfg i present_before
    id="$(printf '%s' "$2" | tr -cd 'A-Za-z0-9._-')"
    [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || { echo "NOT_KDE"; return 1; }
    command -v busctl >/dev/null 2>&1       || { echo "NO_BUSCTL"; return 1; }
    js="$(cat <<'JS'
var mode = "__MODE__"; var id = "applications:__ID__"; var res = "NO_TASKMANAGER";
var ps = panels();
for (var i = 0; i < ps.length; i++) {
    var ws = ps[i].widgets();
    for (var j = 0; j < ws.length; j++) {
        var w = ws[j];
        if (w.type != "org.kde.plasma.icontasks" && w.type != "org.kde.plasma.taskmanager") continue;
        w.currentConfigGroup = ["General"];
        var cur = w.readConfig("launchers"), arr = [];
        if (typeof cur === "string") { if (cur.length) arr = cur.split(","); }
        else if (cur && cur.length !== undefined) { for (var k = 0; k < cur.length; k++) arr.push(String(cur[k])); }
        if (arr.length == 0) { res = "NO_LAUNCHERS_KEY"; continue; }
        var idx = arr.indexOf(id);
        if (mode == "add") {
            if (idx < 0) { arr.push(id); w.writeConfig("launchers", arr.join(",")); w.reloadConfig(); res = "ADDED"; }
            else if (res != "ADDED") res = "EXISTS";
        } else {
            if (idx >= 0) { arr.splice(idx, 1); w.writeConfig("launchers", arr.join(",")); w.reloadConfig(); res = "REMOVED"; }
            else if (res != "REMOVED") res = "ABSENT";
        }
    }
}
res
JS
)"
    cfg="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
    present_before=false
    launcher_present "$cfg" "$id" && present_before=true      # may be stale: informational only
    js="${js//__MODE__/$mode}"; js="${js//__ID__/$id}"
    out="$(busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$js" 2>&1)" \
        || { echo "DBUS_FAIL"; log_step "plasma_launcher D-Bus error: $out"; return 1; }
    # The script above ran against the LIVE panel. The config file is saved with a delay,
    # so it is only used for the status word (and to know if the pin was already there).
    if [ "$mode" = "add" ]; then
        $present_before && { echo "EXISTS"; return 0; }
    else
        $present_before || { echo "ABSENT"; return 0; }
    fi
    for ((i = 0; i < 40; i++)); do
        sleep 0.5
        if [ "$mode" = "add" ]; then
            launcher_present "$cfg" "$id" && { echo "ADDED"; return 0; }
        else
            launcher_present "$cfg" "$id" || { echo "REMOVED"; return 0; }
        fi
    done
    log_step "plasma_launcher: change not visible in $cfg after 20 s (D-Bus reply: ${out:-empty})"
    echo "UNVERIFIED"; return 1
}

# ---------- 3b. Launcher pin / unpin ------------------------------------------
LAUNCHER_FILE="$HOME/.local/share/applications/autostart-toggle-tool.desktop"
TOOL_COPY="$BIN_DIR/Universal_Autostart_Toggle_Tool.sh"
case "${1:-}" in
    --pin)
        mkdir -p "$(dirname "$LAUNCHER_FILE")"
        [ "$(readlink -f "$0")" = "$(readlink -f "$TOOL_COPY")" ] || cp -f "$0" "$TOOL_COPY"
        chmod 755 "$TOOL_COPY"
        {
            echo "[Desktop Entry]"
            echo "Type=Application"
            echo "Name=Autostart Toggle Tool"
            echo "Name[vi]=Bat-tat tu chay an"
            echo "Comment=Click to pick an app, or drop a .desktop file here / Bam de chon ung dung hoac keo-tha file .desktop"
            echo "Exec=$TOOL_COPY %F"
            echo "Icon=system-run"
            echo "Terminal=false"
            echo "Categories=Utility;"
        } > "$LAUNCHER_FILE"
        chmod 644 "$LAUNCHER_FILE"
        update-desktop-database "$(dirname "$LAUNCHER_FILE")" 2>/dev/null
        for k in kbuildsycoca6 kbuildsycoca5; do command -v "$k" >/dev/null 2>&1 && { "$k" >/dev/null 2>&1; break; }; done
        log_step "PIN: launcher created: $LAUNCHER_FILE (script copy: $TOOL_COPY)"
        res="$(plasma_launcher add autostart-toggle-tool.desktop)"
        log_step "PIN: taskbar pin result: $res"
        pin_note="$MSG_PIN_MANUAL"
        case "$res" in
            ADDED)  mkdir -p "$STATE_DIR"; : > "$STATE_DIR/pinned_tool"; pin_note="$MSG_PIN_ADDED" ;;
            EXISTS) pin_note="$MSG_PIN_EXISTS" ;;
            NOT_KDE) pin_note="" ;;
        esac
        send_notification "$MSG_PIN_TITLE" "$MSG_PIN_BODY${pin_note:+$'\n\n'$pin_note}" "false"
        exit 0 ;;
    --unpin)
        if [ -f "$STATE_DIR/pinned_tool" ]; then
            plasma_launcher remove autostart-toggle-tool.desktop >/dev/null
            rm -f "$STATE_DIR/pinned_tool"
        fi
        rm -f "$LAUNCHER_FILE" "$TOOL_COPY"
        for k in kbuildsycoca6 kbuildsycoca5; do command -v "$k" >/dev/null 2>&1 && { "$k" >/dev/null 2>&1; break; }; done
        log_step "UNPIN: launcher and script copy removed."
        send_notification "$MSG_UNPIN_TITLE" "$MSG_UNPIN_BODY" "false"
        exit 0 ;;
esac

ARG="${1:-}"
[ -n "$ARG" ] && send_notification "$MSG_START_TITLE" "$MSG_START_BODY" "true"

# ---------- 4. Lock (PID-based, self-healing, cannot be inherited) -------------
# flock was dropped: any child process (tray, app) inherits the descriptor and keeps
# the lock alive. A directory + PID file is checked for staleness instead.
log_step "STEP 01: Acquiring lock..."
LOCK_DIR="$RUN_DIR/autostart-toggle.lockdir"
SELF="Universal_Autostart_Toggle_Tool"   # fixed token: works for renamed/copied files
acquire_lock() {
    local old cmd
    if mkdir "$LOCK_DIR" 2>/dev/null; then echo "$$" > "$LOCK_DIR/pid"; return 0; fi
    old="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
    cmd=""
    [ -n "$old" ] && [ -r "/proc/$old/cmdline" ] && cmd="$(tr '\0' ' ' < "/proc/$old/cmdline")"
    if [ -n "$cmd" ] && [[ "$cmd" == *"$SELF"* ]]; then
        return 1                                   # a real instance is running
    fi
    log_step "Stale lock removed (old pid: ${old:-none})."
    rm -rf "$LOCK_DIR"
    mkdir "$LOCK_DIR" 2>/dev/null && echo "$$" > "$LOCK_DIR/pid"
}
if ! acquire_lock; then
    log_step "CRITICAL: another instance is running (pid $(cat "$LOCK_DIR/pid" 2>/dev/null)). Exiting."
    send_notification "$MSG_BUSY_TITLE" "$MSG_BUSY_BODY" "false"
    exit 1
fi
trap 'rm -rf "$LOCK_DIR"' EXIT

# ---------- 5. Tray monitor (single instance, survives until reboot/Exit) -----
TRAY_TIP="Autostart Toggle Tool - Logging / Nhat ky"

# Fallback tray written in Python (Qt uses StatusNotifierItem: works on KDE,
# XFCE, and GNOME with the AppIndicator extension).
TRAY_PY='
import sys, subprocess
log = sys.argv[2]
try:
    from PyQt6.QtWidgets import QApplication, QSystemTrayIcon, QMenu
    from PyQt6.QtGui import QIcon, QAction
except ImportError:
    from PyQt5.QtWidgets import QApplication, QSystemTrayIcon, QMenu, QAction
    from PyQt5.QtGui import QIcon
app = QApplication([])
app.setQuitOnLastWindowClosed(False)
tray = QSystemTrayIcon(QIcon.fromTheme("system-run"))
tray.setToolTip(sys.argv[3])
menu = QMenu()
menu.addAction("View log / Xem nhat ky").triggered.connect(lambda: subprocess.Popen(["xdg-open", log]))
menu.addAction("Exit / Thoat").triggered.connect(app.quit)
tray.setContextMenu(menu)
tray.show()
sys.exit(app.exec())
'

tray_running() { pgrep -u "$(id -u)" -f "autostart-toggle-tray" >/dev/null 2>&1; }

start_tray_monitor() {
    if tray_running; then
        log_step "[TRAY] Monitor already running, not starting a second one."
        return 0
    fi
    local menu="View log / Xem nhat ky!xdg-open '$LOG_FILE'|Exit / Thoat!quit"
    if command -v yad >/dev/null 2>&1; then
        # GtkStatusIcon needs X11: force XWayland so Plasma can show it via XEmbed.
        GDK_BACKEND=x11 setsid -f yad --notification --name=autostart-toggle-tray \
            --image=system-run --text="$TRAY_TIP" \
            --command="xdg-open '$LOG_FILE'" --menu="$menu" >/dev/null 2>>"$LOG_FILE"
        sleep 1.5
        if tray_running; then log_step "[TRAY] yad tray started (GDK_BACKEND=x11)."; return 0; fi
        log_step "[TRAY] yad exited immediately (see its error above). Trying Python Qt tray..."
    fi
    if command -v python3 >/dev/null 2>&1 && \
       { python3 -c 'import PyQt6' >/dev/null 2>&1 || python3 -c 'import PyQt5' >/dev/null 2>&1; }; then
        setsid -f python3 -c "$TRAY_PY" autostart-toggle-tray "$LOG_FILE" "$TRAY_TIP" >/dev/null 2>>"$LOG_FILE"
        sleep 1.5
        if tray_running; then log_step "[TRAY] Python Qt tray started."; return 0; fi
        log_step "[TRAY] Python Qt tray failed to start."
    fi
    log_step "[TRAY] No working tray. Install 'yad' (or python-pyqt5/6). On GNOME also install the AppIndicator extension."
    return 1
}
start_tray_monitor

# ---------- 5b. App picker (used when no argument is given) -------------------
pick_app() {
    local dirs=("$HOME/.local/share/applications" /usr/share/applications \
                /var/lib/flatpak/exports/share/applications \
                "$HOME/.local/share/flatpak/exports/share/applications" "$HOME/Desktop")
    local f line name nodisp type rows=() sorted=() items=() n
    local id; declare -A seen_id count
    while IFS= read -r f; do
        name="" nodisp="" type=""
        while IFS= read -r line; do
            [[ "$line" == "[Desktop Action"* ]] && break
            case "$line" in
                Name=*)      [ -z "$name" ] && name="${line#Name=}" ;;
                NoDisplay=*) nodisp="${line#NoDisplay=}" ;;
                Type=*)      type="${line#Type=}" ;;
            esac
        done < "$f"
        [ "$type" = "Application" ] && [ "$nodisp" != "true" ] && [ -n "$name" ] || continue
        id="$(basename "$f")"
        [ -n "${seen_id[$id]:-}" ] && continue          # same file id in several folders
        seen_id[$id]=1
        count[$name]=$(( ${count[$name]:-0} + 1 ))
        rows+=("$name"$'\t'"$f")
    done < <(find "${dirs[@]}" -maxdepth 1 -name '*.desktop' 2>/dev/null)
    local labeled=() lbl
    for n in "${rows[@]}"; do
        lbl="${n%%$'\t'*}"; f="${n#*$'\t'}"
        [ "${count[$lbl]}" -gt 1 ] && lbl="$lbl ($(basename "$f" .desktop))"   # tell duplicates apart
        labeled+=("$lbl"$'\t'"$f")
    done
    mapfile -t sorted < <(printf '%s\n' "${labeled[@]}" | sort -f -t$'\t' -k1,1)
    if command -v kdialog >/dev/null 2>&1; then
        for n in "${sorted[@]}"; do items+=("${n#*$'\t'}" "${n%%$'\t'*}"); done
        kdialog --title "$MSG_PICK_TITLE" --menu "$MSG_PICK_TEXT" "${items[@]}" 2>/dev/null
    elif command -v zenity >/dev/null 2>&1; then
        for n in "${sorted[@]}"; do items+=("${n%%$'\t'*}" "${n#*$'\t'}"); done
        zenity --list --title="$MSG_PICK_TITLE" --text="$MSG_PICK_TEXT" --column="Application" --column="File" \
            --hide-column=2 --print-column=2 --width=520 --height=620 "${items[@]}" 2>/dev/null
    elif command -v yad >/dev/null 2>&1; then
        for n in "${sorted[@]}"; do items+=("${n%%$'\t'*}" "${n#*$'\t'}"); done
        yad --list --title="$MSG_PICK_TITLE" --text="$MSG_PICK_TEXT" --column="Application" --column="File" \
            --hide-column=2 --print-column=2 --separator= --width=520 --height=620 "${items[@]}" 2>/dev/null
    else
        return 2
    fi
}

# ---------- 6. Input validation ----------------------------------------------
log_step "STEP 02: Validating input..."
ERRORS_COUNT=0
if [ -z "$ARG" ]; then
    log_step "No argument given: showing app picker."
    ARG="$(pick_app)"; rc=$?
    if [ "$rc" -eq 2 ]; then
        log_step "ERROR: no dialog tool (kdialog/zenity/yad)."
        send_notification "Error / Loi" "$MSG_NO_PICKER" "false"
        exit 1
    fi
    if [ -z "$ARG" ]; then log_step "Picker cancelled."; exit 0; fi
    send_notification "$MSG_START_TITLE" "$MSG_START_BODY" "true"
fi

RAW_PATH="${ARG#file://}"
FILE_PATH="$(printf '%b' "${RAW_PATH//%/\\x}")"   # full URL-decoding

if [[ "$FILE_PATH" == applications:* ]]; then
    base="${FILE_PATH#applications:}"
    for d in "$HOME/.local/share/applications" /usr/share/applications \
             /var/lib/flatpak/exports/share/applications \
             "$HOME/.local/share/flatpak/exports/share/applications"; do
        [ -f "$d/$base" ] && { FILE_PATH="$d/$base"; break; }
    done
fi
if [ ! -f "$FILE_PATH" ] && [ -f "/usr/share/applications/$(basename "$FILE_PATH")" ]; then
    FILE_PATH="/usr/share/applications/$(basename "$FILE_PATH")"
fi
if [[ "$FILE_PATH" != *.desktop ]] || [ ! -f "$FILE_PATH" ]; then
    log_step "ERROR: invalid target: $FILE_PATH"
    send_notification "Error / Loi" "$MSG_ERR_FORMAT" "false"
    exit 1
fi

# ---------- 7. Parse .desktop (main [Desktop Entry] section only) -------------
log_step "STEP 03: Parsing $FILE_PATH"
APP_NAME="" APP_ICON="" ORIGINAL_EXEC="" WM_CLASS_RAW=""
while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" == "[Desktop Action"* ]] && break
    case "$line" in
        Name=*)             [ -z "$APP_NAME" ]      && APP_NAME="${line#Name=}" ;;
        Icon=*)             [ -z "$APP_ICON" ]      && APP_ICON="${line#Icon=}" ;;
        StartupWMClass=*)   [ -z "$WM_CLASS_RAW" ]  && WM_CLASS_RAW="${line#StartupWMClass=}" ;;
        Exec=*)             [ -z "$ORIGINAL_EXEC" ] && ORIGINAL_EXEC="$(printf '%s' "${line#Exec=}" \
                                | sed -E 's/ ?%[a-zA-Z]//g; s/ ?@@[uUfF]?//g; s/ --$//')" ;;
    esac
done < "$FILE_PATH"
log_step "-> App: '$APP_NAME' | Exec: '$ORIGINAL_EXEC' | StartupWMClass: '${WM_CLASS_RAW:-none}'"

if [ -z "$APP_NAME" ] || [ -z "$ORIGINAL_EXEC" ]; then
    log_step "ERROR: missing Name= or Exec= in the .desktop file."
    send_notification "Error / Loi" "$MSG_ERR_FORMAT" "false"
    exit 1
fi

RAW_BASE_NAME="$(basename "$FILE_PATH" .desktop)"
TARGET_FILE="$TARGET_DIR/${RAW_BASE_NAME}-hidden-autostart.desktop"
LEGACY_FILE="$TARGET_DIR/${RAW_BASE_NAME}-custom-hidden.desktop"   # from v1
RUNNER_FILE="$BIN_DIR/${RAW_BASE_NAME}-runner.sh"
APP_LOG="$DOCS_DIR/autostart_${RAW_BASE_NAME}.log"

# ---------- 8. Toggle ---------------------------------------------------------
if [ -f "$TARGET_FILE" ] || [ -f "$LEGACY_FILE" ] || [ -f "$RUNNER_FILE" ]; then
    log_step "STEP 04: [UNINSTALL] removing hook, runner, legacy files and app log..."
    rm -f "$TARGET_FILE" "$LEGACY_FILE" "$RUNNER_FILE" "$APP_LOG"
    if [ -f "$STATE_DIR/pinned_$RAW_BASE_NAME" ]; then      # only if WE added the pin
        log_step "-> Taskbar unpin: $(plasma_launcher remove "$RAW_BASE_NAME.desktop")"
        rm -f "$STATE_DIR/pinned_$RAW_BASE_NAME"
    fi
    # shellcheck disable=SC2059
    send_notification "$MSG_REMOVE_TITLE" "$(printf "$MSG_REMOVE_BODY" "$APP_NAME" "$APP_NAME")" "false"
    log_step "======== UNINSTALL COMPLETED ========"
    exit 0
fi

log_step "STEP 04: [INSTALL]"

# ---------- 9. Window-matching hints (lowercase, several candidates) ----------
HINTS=""
add_hint() {
    local h
    h="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9._-')"
    [ "${#h}" -ge 3 ] || return 0
    case " $HINTS " in *" $h "*) ;; *) HINTS="${HINTS:+$HINTS }$h" ;; esac
}
PROC_NAME="$(basename "$(printf '%s' "$ORIGINAL_EXEC" | awk '{print $1}')")"
FLATPAK_ID=""
if [ "$PROC_NAME" = "flatpak" ]; then
    seen_run=false
    for t in $ORIGINAL_EXEC; do
        if $seen_run; then
            [[ "$t" == -* ]] && continue
            FLATPAK_ID="$t"; break
        fi
        [ "$t" = "run" ] && seen_run=true
    done
fi
# Native Discord has its own "start minimized" flag (no window hiding needed).
# Web-apps (Brave/Chrome "discord.com") are NOT native: they go through window hiding.
MINIMIZE_FLAG=""
if [[ "${PROC_NAME,,}" == discord* || "${FLATPAK_ID,,}" == com.discordapp.discord* ]]; then
    MINIMIZE_FLAG="--start-minimized"
fi
[[ "$ORIGINAL_EXEC" =~ --command=([^[:space:]]+) ]] && add_hint "${BASH_REMATCH[1]}"
add_hint "$WM_CLASS_RAW"
add_hint "$FLATPAK_ID"
add_hint "${FLATPAK_ID##*.}"
[ "$PROC_NAME" != "flatpak" ] && add_hint "$PROC_NAME"
add_hint "$RAW_BASE_NAME"
add_hint "$APP_NAME"
log_step "-> Window match hints: $HINTS"

install_pkg() {
    command -v pkexec >/dev/null 2>&1 || return 1
    if   command -v pacman  >/dev/null 2>&1; then pkexec pacman -S --noconfirm --needed "$1"
    elif command -v apt-get >/dev/null 2>&1; then pkexec apt-get install -y "$1"
    elif command -v dnf     >/dev/null 2>&1; then pkexec dnf install -y "$1"
    elif command -v zypper  >/dev/null 2>&1; then pkexec zypper --non-interactive install "$1"
    else return 1; fi
}

if [ -z "$MINIMIZE_FLAG" ]; then
    have_hider=false
    if [ "$SESSION_TYPE" = "wayland" ] && [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] && command -v busctl >/dev/null 2>&1; then
        have_hider=true      # KWin script over D-Bus: nothing to install
    fi
    for t in xdotool kdotool; do command -v "$t" >/dev/null 2>&1 && have_hider=true; done
    if ! $have_hider; then
        log_step "-> No hiding method available, trying to install xdotool..."
        install_pkg xdotool >> "$LOG_FILE" 2>&1
        if ! command -v xdotool >/dev/null 2>&1; then
            ERRORS_COUNT=$((ERRORS_COUNT + 1))
            log_step "WARN: could not install xdotool."
            send_notification "Warning / Canh bao" "$MSG_WARN_NOHIDE" "false"
        fi
    fi
fi

# ---------- 10. Build runner (values are shell-quoted with %q) ---------------
log_step "STEP 05: Building runner $RUNNER_FILE"
{
    echo '#!/usr/bin/env bash'
    printf 'LOG_FILE=%q\n'      "$LOG_FILE"
    printf 'APP_LOG=%q\n'       "$APP_LOG"
    printf 'APP_EXEC=%q\n'      "$ORIGINAL_EXEC"
    printf 'APP_NAME=%q\n'      "$APP_NAME"
    printf 'HINTS=%q\n'         "$HINTS"
    printf 'MINIMIZE_FLAG=%q\n' "$MINIMIZE_FLAG"
    cat <<'RUNNER'
log() { echo "[$(date +%H:%M:%S)] [RUNNER] $*" >> "$LOG_FILE"; }
DELAY="${AUTOSTART_DELAY:-6}"           # seconds to let the desktop settle
TRIES="${AUTOSTART_HIDE_TRIES:-120}"    # x0.5 s waiting for the window
SESSION="${XDG_SESSION_TYPE:-unknown}"
TAG="[autostart-toggle:$$]"
KWIN_JS="${XDG_RUNTIME_DIR:-/tmp}/autostart-toggle-kwin-$$.js"
KWIN_NAME="autostart-toggle-$$"
KWIN_ON=false

log "Starting '$APP_NAME' (session: $SESSION, desktop: ${XDG_CURRENT_DESKTOP:-?}, hints: $HINTS)"
sleep "$DELAY"

# --- KDE Wayland: temporary KWin script that minimizes the first matching window
kwin_load() {
    command -v busctl >/dev/null 2>&1 || { log "busctl missing, KWin script skipped."; return 1; }
    local list out id
    list="$(printf '"%s",' $HINTS)"; list="[${list%,}]"
    {
        echo "var hints = $list; var tag = \"$TAG\"; var hits = 0;"
        cat <<'JS'
function cls(w) { return ((w.resourceClass || "") + " " + (w.resourceName || "") + " " + (w.desktopFileName || "")).toLowerCase(); }
function check(w) {
    if (hits >= 1 || !w.normalWindow) return;
    var c = cls(w);
    print(tag + " window seen: class=[" + c + "] caption=[" + w.caption + "]");
    for (var i = 0; i < hints.length; i++) {
        if (c.indexOf(hints[i]) >= 0) { w.minimized = true; hits++; print(tag + " minimized: " + c); return; }
    }
}
function watch(w) {
    check(w);
    try { w.windowClassChanged.connect(function () { check(w); }); } catch (e) {}
    try { w.captionChanged.connect(function () { check(w); }); } catch (e) {}
}
var sig = workspace.windowAdded || workspace.clientAdded;
sig.connect(watch);
JS
    } > "$KWIN_JS"
    out="$(busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript ss "$KWIN_JS" "$KWIN_NAME" 2>&1)" \
        || { log "KWin loadScript failed: $out"; return 1; }
    id="${out##* }"
    busctl --user call org.kde.KWin "/Scripting/Script$id" org.kde.kwin.Script run >/dev/null 2>&1 \
        || busctl --user call org.kde.KWin "/$id" org.kde.kwin.Script run >/dev/null 2>&1 \
        || { log "KWin script run failed (id=$id)."; return 1; }
    log "KWin script loaded (id=$id)."
    return 0
}
kwin_unload() {
    $KWIN_ON || return 0
    busctl --user call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s "$KWIN_NAME" >/dev/null 2>&1
    rm -f "$KWIN_JS"
}
kwin_journal() {
    journalctl --since "-5min" --no-pager -q "_UID=$(id -u)" 2>/dev/null | grep -F "$TAG"
}

if [ -z "$MINIMIZE_FLAG" ] && [ "$SESSION" = "wayland" ] && [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
    kwin_load && KWIN_ON=true     # must be loaded BEFORE the app opens its window
fi

# --- Launch. Full output -> APP_LOG, only error-like lines -> main log.
( eval "$APP_EXEC $MINIMIZE_FLAG" 2>&1 \
    | tee "$APP_LOG" \
    | grep --line-buffered -E 'ERROR:|FATAL|[, ]Error[ :]|Critical \[|crashed|segfault|SIGSEGV|Traceback|Exception|Permission denied' \
    | grep --line-buffered -v -E 'DFLog::Mimalloc|Build system id|mi_option' \
    | awk -v n="$APP_NAME" '{ k = $0; gsub(/0x[0-9a-f]+/, "0x#", k); gsub(/[0-9]+/, "#", k); c[k]++
                              if (c[k] <= 2) { print "[APP-ERR " n "] " $0; fflush() } else sup++ }
                            END { if (sup) print "[APP-ERR " n "] (" sup " repeated lines suppressed - see app log)" }' >> "$LOG_FILE" ) &
disown 2>/dev/null

if [ -n "$MINIMIZE_FLAG" ]; then
    log "Native minimize flag used ($MINIMIZE_FLAG). Done."
    exit 0
fi

# --- X11 / XWayland / kdotool path
hide_window() {
    local h wid
    for h in $HINTS; do
        if command -v xdotool >/dev/null 2>&1; then
            wid="$(xdotool search --class "$h" 2>/dev/null | head -n 1)"
            [ -z "$wid" ] && wid="$(xdotool search --classname "$h" 2>/dev/null | head -n 1)"
            if [ -n "$wid" ]; then
                if command -v kdocker >/dev/null 2>&1; then
                    kdocker -w "$wid" >> "$LOG_FILE" 2>&1 && { log "Docked window $wid to tray (kdocker, hint=$h)."; return 0; }
                fi
                xdotool windowminimize "$wid" && { log "Minimized window $wid (xdotool, hint=$h)."; return 0; }
            fi
        fi
        if command -v kdotool >/dev/null 2>&1; then
            wid="$(kdotool search --class "$h" 2>/dev/null | head -n 1)"
            if [ -n "$wid" ]; then
                kdotool windowminimize "$wid" && { log "Minimized window $wid (kdotool, hint=$h)."; return 0; }
            fi
        fi
    done
    return 1
}

HIDDEN=false
for ((i = 0; i < TRIES; i++)); do
    sleep 0.5
    if hide_window; then HIDDEN=true; break; fi
    if $KWIN_ON && (( i % 4 == 3 )) && kwin_journal | grep -qF "minimized:"; then
        log "SUCCESS: KWin script minimized the window."; HIDDEN=true; break
    fi
done

if $KWIN_ON; then
    { echo "[$(date +%H:%M:%S)] [RUNNER] KWin script report:"; kwin_journal | tail -n 15; } >> "$LOG_FILE"
fi
kwin_unload

if $HIDDEN; then
    log "Window hidden."
else
    log "FAILED: window not hidden within $((TRIES / 2))s. hints=[$HINTS] xdotool=$(command -v xdotool || echo no) kdotool=$(command -v kdotool || echo no) kwin_script=$KWIN_ON"
    if $KWIN_ON; then
        log "TIP: the 'window seen' lines above show the real window class; send this log to the developer."
    else
        log "TIP: run the app visibly and check its class with: xprop WM_CLASS (click the window)."
    fi
fi
RUNNER
} > "$RUNNER_FILE"
chmod 755 "$RUNNER_FILE"

# ---------- 11. XDG autostart entry ------------------------------------------
log_step "STEP 06: Writing autostart entry $TARGET_FILE"
{
    echo "[Desktop Entry]"
    echo "Type=Application"
    echo "Name=$APP_NAME Hidden Autostart"
    [ -n "$APP_ICON" ] && echo "Icon=$APP_ICON"
    echo "Exec=$RUNNER_FILE"
    echo "Terminal=false"
    echo "X-GNOME-Autostart-enabled=true"
    echo "Comment=Hidden startup created by Universal Autostart Toggle Tool"
} > "$TARGET_FILE"
chmod 644 "$TARGET_FILE"
[ -f "$TARGET_FILE" ] || ERRORS_COUNT=$((ERRORS_COUNT + 1))

# ---------- 12. Taskbar pin (KDE only, only for apps hidden to the taskbar) ----
PIN_NOTE=""
if [ -z "$MINIMIZE_FLAG" ] && [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
    menu_id=""
    for d in "$HOME/.local/share/applications" /usr/share/applications \
             /var/lib/flatpak/exports/share/applications \
             "$HOME/.local/share/flatpak/exports/share/applications"; do
        [ -f "$d/$RAW_BASE_NAME.desktop" ] && { menu_id="$RAW_BASE_NAME.desktop"; break; }
    done
    if [ -n "$menu_id" ]; then
        res="$(plasma_launcher add "$menu_id")"
        log_step "STEP 07: Taskbar pin result: $res"
        case "$res" in
            ADDED)  mkdir -p "$STATE_DIR"; : > "$STATE_DIR/pinned_$RAW_BASE_NAME"; PIN_NOTE="$MSG_PIN_ADDED" ;;
            EXISTS) PIN_NOTE="$MSG_PIN_EXISTS" ;;
            *)      PIN_NOTE="$MSG_PIN_MANUAL"; ERRORS_COUNT=$((ERRORS_COUNT + 1)) ;;
        esac
    else
        log_step "STEP 07: No menu entry for $RAW_BASE_NAME.desktop, taskbar pin skipped."
    fi
fi

# shellcheck disable=SC2059
send_notification "$MSG_SUCCESS_TITLE" "$(printf "$MSG_SUCCESS_BODY" "$APP_NAME" "$ERRORS_COUNT" "$APP_NAME" "$ERRORS_COUNT")${PIN_NOTE:+$'\n\n'$PIN_NOTE}" "false"
log_step "======== INSTALL COMPLETED (errors: $ERRORS_COUNT) ========"
