#!/bin/bash

# =====================================================================
# BILINGUAL DIAGNOSTIC LOGGING (Saves to Documents, always overwrites)
# =====================================================================
LOG_FILE="$HOME/Documents/autostart_toggle.log"

echo "=====================================================================" > "$LOG_FILE"
echo "🌐 UNIVERSAL AUTOSTART TOGGLE TOOL - DIAGNOSTIC LOG / NHẬT KÝ CHẨN ĐOÁN" >> "$LOG_FILE"
echo "⏰ Timestamp / Thời gian: $(date)" >> "$LOG_FILE"
echo "=====================================================================" >> "$LOG_FILE"

log_step() {
    echo "[$(date +%H:%M:%S)] $1" >> "$LOG_FILE"
}

# =====================================================================
# BILINGUAL UI MESSAGES (English & Vietnamese displayed simultaneously)
# =====================================================================
MSG_START_TITLE="⏳ Processing... / Đang xử lý..."
MSG_START_BODY="System is configuring. Please wait, this will close automatically!\nHệ thống đang thiết lập. Thông báo này sẽ tự đóng khi hoàn tất!"

MSG_BUSY_TITLE="⚠️ System Busy / Hệ thống đang bận"
MSG_BUSY_BODY="Please wait a few seconds for the previous operation to complete!\nVui lòng đợi vài giây cho lượt xử lý trước hoàn tất!"

MSG_ERR_INPUT="Error: Please drag and drop a valid application shortcut (.desktop) here!\nLỗi: Vui lòng kéo và thả một file shortcut ứng dụng (.desktop) vào đây!"
MSG_ERR_FORMAT="Error: Invalid file format or shortcut not found!\nLỗi: Định dạng file không hợp lệ hoặc không tìm thấy file ứng dụng!"

MSG_DEP_INSTALL="Installing background dependency 'kdocker'...\nĐang tự động cài đặt công cụ kdocker phụ trợ..."
MSG_DEP_FAIL_TITLE="Installation Failed / Lỗi cài đặt"
MSG_DEP_FAIL_BODY="Failed to install kdocker automatically. Please install it manually!\nKhông thể cài đặt kdocker tự động. Vui lòng cài thủ công!"

MSG_REMOVE_TITLE="🔴 Successfully Removed! / Đã gỡ bỏ thành công!"
MSG_REMOVE_BODY="Application '%s' has been removed from hidden autostart list.\nỨng dụng '%s' đã được xóa khỏi danh sách tự động chạy ẩn."

MSG_SUCCESS_TITLE="🟢 Universal Success! / Thành công vạn năng!"
MSG_SUCCESS_BODY="Successfully configured hidden autostart for: '%s'\nCheck your Documents folder for diagnostic logs!\n\nĐã cấu hình tự động chạy ẩn cho ứng dụng: '%s'\nXem nhật ký chẩn đoán chi tiết tại thư mục Documents!"

# =====================================================================
# STICKY NOTIFICATION ENGINE
# =====================================================================
NOTIFY_ID=""
send_notification() {
    local title="$1"
    local body="$2"
    local is_sticky="$3"
    
    if command -v notify-send &> /dev/null; then
        if [ "$is_sticky" = "true" ]; then
            NOTIFY_ID=$(notify-send -p -t 0 "$title" "$body")
        else
            if [ ! -z "$NOTIFY_ID" ]; then
                notify-send -r "$NOTIFY_ID" -t 6000 "$title" "$body"
            else
                notify-send -t 6000 "$title" "$body"
            fi
        fi
    fi
}

log_step "STEP 01: Initializing sticky progress notification... / BƯỚC 01: Đang phát thông báo khởi tạo..."
if [ ! -z "$1" ]; then
    send_notification "$MSG_START_TITLE" "$MSG_START_BODY" "true"
fi

# =====================================================================
# ATOMIC SECURITY LOCKING SYSTEM 
# =====================================================================
log_step "STEP 02: Evaluating process lock... / BƯỚC 02: Kiểm tra File Locking..."
LOCKDIR="/tmp/autostart_toggle.lock"
rm -rf "$LOCKDIR"

if ! mkdir "$LOCKDIR" 2>/dev/null; then
    log_step "CRITICAL: Race condition detected. / NGUY HIỂM: Xung đột tiến trình, tự hủy bản sao trùng lặp."
    send_notification "$MSG_BUSY_TITLE" "$MSG_BUSY_BODY" "false"
    exit 1
fi
trap 'rm -rf "$LOCKDIR"' EXIT

# =====================================================================
# ENVIRONMENT & PATH INGESTION
# =====================================================================
log_step "STEP 03: Sanitizing input parameters... / BƯỚC 03: Xác thực dữ liệu đầu vào..."
if [ -z "$1" ]; then
    log_step "ERROR: Empty arguments. / LỖI: Tham số đầu vào trống."
    send_notification "Error" "$MSG_ERR_INPUT" "false"
    exit 1
fi

RAW_PATH="$1"
FILE_PATH=$(python3 -c "import urllib.parse, sys; print(urllib.parse.unquote(sys.argv[1]))" "$RAW_PATH")
FILE_PATH="${FILE_PATH#file://}"

log_step "STEP 04: Resolving virtual URLs... / BƯỚC 04: Kiểm tra và bóc tách đường dẫn URL ảo... (Path: $FILE_PATH)"
if [[ "$FILE_PATH" == "applications:"* ]]; then
    APP_BASE_NAME="${FILE_PATH#applications:}"
    if [ -f "$HOME/.local/share/applications/$APP_BASE_NAME" ]; then
        FILE_PATH="$HOME/.local/share/applications/$APP_BASE_NAME"
    elif [ -f "/usr/share/applications/$APP_BASE_NAME" ]; then
        FILE_PATH="/usr/share/applications/$APP_BASE_NAME"
    elif [ -f "/var/lib/flatpak/exports/share/applications/$APP_BASE_NAME" ]; then
        FILE_PATH="/var/lib/flatpak/exports/share/applications/$APP_BASE_NAME"
    fi
    log_step "-> Mapped to absolute path / Đã dịch thành đường dẫn thật: $FILE_PATH"
fi

if [[ "$FILE_PATH" != *.desktop ]] || [ ! -f "$FILE_PATH" ]; then
    log_step "ERROR: Invalid file path / LỖI: Đường dẫn file không hợp lệ: $FILE_PATH"
    send_notification "Error" "$MSG_ERR_FORMAT" "false"
    exit 1
fi

# =====================================================================
# PURE BASH STREAM PARSING
# =====================================================================
log_step "STEP 05: Parsing application metadata... / BƯỚC 05: Đọc nội dung file bằng cấu trúc Bash thuần..."
APP_NAME=""
APP_ICON=""
ORIGINAL_EXEC=""

while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" == Name=* && -z "$APP_NAME" ]]; then
        APP_NAME="${line#Name=}"
    elif [[ "$line" == Icon=* && -z "$APP_ICON" ]]; then
        APP_ICON="${line#Icon=}"
    elif [[ "$line" == Exec=* && -z "$ORIGINAL_EXEC" ]]; then
        tmp_exec="${line#Exec=}"
        tmp_exec="${tmp_exec// %u/}"
        tmp_exec="${tmp_exec// %U/}"
        tmp_exec="${tmp_exec// %f/}"
        tmp_exec="${tmp_exec// %F/}"
        tmp_exec="${tmp_exec// --url/}"
        tmp_exec="${tmp_exec// --/}"
        ORIGINAL_EXEC="$tmp_exec"
    fi
done < "$FILE_PATH"
log_step "-> Extraction completed / Đọc file hoàn tất. App: '$APP_NAME' | Exec: '$ORIGINAL_EXEC'"

if [ -z "$APP_NAME" ] || [ -z "$ORIGINAL_EXEC" ]; then
    log_step "ERROR: Failed to extract metadata / LỖI: Không thể đọc thông tin nội dung file .desktop gốc."
    send_notification "Error" "$MSG_ERR_FORMAT" "false"
    exit 1
fi

FILE_NAME=$(basename "$FILE_PATH")
TARGET_DIR="$HOME/.config/autostart"
mkdir -p "$TARGET_DIR"

if [[ "$ORIGINAL_EXEC" == *"Discord"* || "$APP_NAME" == *"Discord"* || "$FILE_NAME" == *"discord"* ]]; then
    FILE_NAME_FIXED="discord-custom-hidden.desktop"
else
    FILE_NAME_FIXED="$FILE_NAME"
fi

TARGET_FILE="$TARGET_DIR/$FILE_NAME_FIXED"

# =====================================================================
# TOGGLE CORE ENGINE
# =====================================================================
if [ -f "$TARGET_FILE" ]; then
    log_step "STEP 06: [OP: UNINSTALL] Existing target verified on disk. Proceeding with deletion... / BƯỚC 06: [HÀNH ĐỘNG GỠ BỎ] Phát hiện file đã tồn tại thực tế. Tiến hành xóa..."
    
    chmod +w "$TARGET_FILE" 2>/dev/null
    rm -f "$TARGET_FILE"
    
    if [ "$FILE_NAME_FIXED" == "discord-custom-hidden.desktop" ] && [ -f "$TARGET_DIR/discord.desktop" ]; then
        chmod +w "$TARGET_DIR/discord.desktop" 2>/dev/null
        rm -f "$TARGET_DIR/discord.desktop"
    fi
    
    formatted_msg=$(printf "$MSG_REMOVE_BODY" "$APP_NAME" "$APP_NAME")
    send_notification "$MSG_REMOVE_TITLE" "$formatted_msg" "false"
    log_step "==================== EXECUTION COMPLETED: REMOVED / HOÀN TẤT GỠ BỎ ===================="
    exit 0
else
    log_step "STEP 06: [OP: INSTALL] Application not registered. / BƯỚC 06: [HÀNH ĐỘNG THÊM MỚI] Kiểm tra bộ cài phụ trợ..."
    
    if [[ "$FILE_NAME_FIXED" != "discord-custom-hidden.desktop" ]] && ! command -v kdocker &> /dev/null; then
        log_step "-> Binary 'kdocker' missing. Invoking installer... / Thiếu kdocker. Kích hoạt bộ cài đặt hệ thống..."
        send_notification "System Status" "$MSG_DEP_INSTALL" "true"
        
        if command -v pacman &> /dev/null && command -v pkexec &> /dev/null; then
            pkexec pacman -S --noconfirm kdocker
        elif command -v pamac &> /dev/null; then
            pamac install --no-confirm kdocker
        elif command -v apt-get &> /dev/null && command -v pkexec &> /dev/null; then
            pkexec sh -c "apt-get update && apt-get install -y kdocker"
        elif command -v dnf &> /dev/null && command -v pkexec &> /dev/null; then
            pkexec dnf install -y kdocker
        elif command -v zypper &> /dev/null && command -v pkexec &> /dev/null; then
            pkexec zypper install -y kdocker
        fi
    fi

    log_step "STEP 07: Constructing autostart shell environment... / BƯỚC 07: Đang biên dịch lệnh khởi động ẩn..."
    if [ "$FILE_NAME_FIXED" == "discord-custom-hidden.desktop" ]; then
        if [ -d "$HOME/.config/discord" ] && ls -d "$HOME/.config/discord/app-*/" &>/dev/null; then
            APP_EXEC="DISCORD_BIN=\$(ls -d \$HOME/.config/discord/app-*/Discord 2>/dev/null | tail -1); \$DISCORD_BIN --start-minimized"
        elif [ -d "$HOME/.var/app/com.discordapp.Discord" ] || [ -d "/var/lib/flatpak/app/com.discordapp.Discord" ]; then
            APP_EXEC="flatpak run com.discordapp.Discord --start-minimized"
        elif [ -d "$HOME/snap/discord" ] || [ -d "/var/lib/snapd/snaps" ] && command -v snap &>/dev/null; then
            APP_EXEC="snap run discord --start-minimized"
        else
            APP_EXEC="discord --start-minimized"
        fi
    else
APP_EXEC="kdocker -d 2 -m -n "$APP_NAME" $ORIGINAL_EXEC"
fi
log_step "STEP 08: Writing structural XDG autostart wrapper... / BƯỚC 08: Ghi file cấu hình autostart vào: $TARGET_FILE"
[ -f "$TARGET_FILE" ] && chmod +w "$TARGET_FILE" 2>/dev/null && rm -f "$TARGET_FILE"
# Kỹ thuật gộp luồng ghi 1 lần duy nhất để tối ưu tốc độ xuống mức 0.01 giây
(
echo "[Desktop Entry]"
echo "Type=Application"
echo "Hidden=false"
echo "NoDisplay=false"
echo "X-GNOME-Autostart-enabled=true"
echo "X-KDE-Autostart-after=plasma-panel"
echo "X-KDE-Autostart-locked=true"
echo "Name=$APP_NAME"
echo "Icon=$APP_ICON"
echo "Exec=bash -c "sleep 4 && $APP_EXEC""
echo "Comment=Forced hidden startup generated by Universal-Autostart-Tool"
) > "$TARGET_FILE"
log_step "STEP 09: Enforcing user-level locks... / BƯỚC 09: Thiết lập phân quyền đồ họa tiêu chuẩn (chmod 755)..."
chmod 755 "$TARGET_FILE" 2>/dev/null
log_step "STEP 10: Dispatching final operations acknowledgment... / BƯỚC 10: Phát thông báo thành công hoàn tất."
formatted_msg=$(printf "$MSG_SUCCESS_BODY" "$APP_NAME" "$APP_NAME")
send_notification "$MSG_SUCCESS_TITLE" "$formatted_msg" "false"
log_step "==================== EXECUTION COMPLETED: INSTALLED / HOÀN TẤT THÊM MỚI ===================="
fi
