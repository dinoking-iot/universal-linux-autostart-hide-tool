<div align="center">

# 🚀 Universal Autostart Toggle Tool (v3.6)
### Công cụ Bật/Tắt Tự Chạy Ẩn Đa Nền Tảng cho Linux

[![Linux](https://shields.io)](#)
[![KDE Plasma](https://shields.io)](#)
[![Shell Script](https://shields.io)](#)
[![License](https://shields.io)](#)

**One-click or drag-and-drop utility to make any Linux app launch silently minimized at login — and run it again to cleanly remove.**  
*Tiện ích một chạm hoặc kéo-thả giúp bất kỳ ứng dụng Linux nào tự khởi động ẩn khi đăng nhập — và chạy lại lần nữa để gỡ bỏ hoàn toàn.*

</div>

---

## ✨ Key Features / Tính năng nổi bật

* 🔄 **Smart One-Step Toggle / Bật-Tắt thông minh chỉ với 1 bước**  
  Run once to enable hidden autostart; run again with the same app to remove all generated hooks, runners, and logs.  
  *Chạy lần đầu để bật chế độ tự chạy ẩn; chạy lại với chính ứng dụng đó để tự động dọn dẹp và gỡ bỏ toàn bộ cấu hình.*

* 🪟 **Native Wayland & X11 Window Hiding / Ẩn cửa sổ chuẩn trên cả Wayland & X11**  
  Automatically injects a temporary, self-cleaning **KWin D-Bus script** on KDE Wayland (no extra packages needed) and falls back to `xdotool` / `kdotool` / `kdocker` on X11 & XWayland.  
  *Tự động nạp script **KWin D-Bus** tạm thời và tự dọn dẹp trên KDE Wayland (không cần cài thêm gói), đồng thời hỗ trợ `xdotool` / `kdotool` / `kdocker` cho X11 & XWayland.*

* 🎯 **Smart App Detection & Flatpak Support / Nhận diện thông minh & Hỗ trợ Flatpak**  
  Distinguishes native apps (like native Discord with `--start-minimized`) from browser web-apps, strips Flatpak field codes (`@@u @@`), and differentiates duplicate app names automatically.  
  *Phân biệt chính xác ứng dụng gốc (như Discord bản gốc dùng cờ `--start-minimized`) với web-app trình duyệt, tự động lọc mã Flatpak (`@@u @@`) và phân tách các ứng dụng trùng tên.*

* 📌 **Auto-Pin to KDE Task Manager / Tự động ghim vào thanh Taskbar KDE**  
  Automatically pins hidden apps to the Plasma Task Manager so they don't vanish when closed, and safely unpins them on removal (only if pinned by this tool).  
  *Tự động ghim ứng dụng chạy ẩn lên thanh Taskbar của KDE Plasma để tránh bị mất biểu tượng khi đóng, và tự gỡ ghim khi tắt (chỉ gỡ nếu do chính công cụ này ghim).*

* 🖥️ **Interactive App Picker & Menu Launcher / Danh sách chọn trực quan & Ghim ra Menu**  
  Launch without arguments to open a clean GUI picker (`kdialog` / `zenity` / `yad`), or use `--pin` to create a Start Menu / Panel launcher that accepts drag-and-drop `.desktop` files.  
  *Chạy không kèm tham số để mở danh sách chọn ứng dụng bằng giao diện (`kdialog` / `zenity` / `yad`), hoặc dùng cờ `--pin` để tạo lối tắt trên Menu/Panel hỗ trợ kéo-thả trực tiếp file `.desktop`.*

* 📊 **System Tray Monitor & Clean Diagnostic Logs / Biểu tượng khay hệ thống & Nhật ký gọn gàng**  
  Includes a lightweight tray icon for quick log access, separating full app output (`~/Documents/autostart_<app>.log`) from filtered critical errors (`~/Documents/autostart_toggle.log`).  
  *Tích hợp biểu tượng dưới khay hệ thống để xem nhanh nhật ký, tách biệt log chi tiết của từng app (`~/Documents/autostart_<app>.log`) khỏi log lỗi chính (`~/Documents/autostart_toggle.log`).*

---

## 🚀 Quick Start & Usage / Hướng dẫn sử dụng nhanh

### 1. Make Executable / Cấp quyền thực thi
```bash
chmod +x Universal_Autostart_Toggle_Tool.sh
Use code with caution.

2. Choose Your Preferred Mode / Chọn cách sử dụng phù hợp


Command / Lệnh	Action / Chức năng
./Universal_Autostart_Toggle_Tool.sh
	GUI App Picker: Opens a searchable window to pick an installed app to toggle.
Mở hộp thoại giao diện để chọn ứng dụng muốn bật/tắt tự chạy ẩn.
./Universal_Autostart_Toggle_Tool.sh /path/to/app.desktop
	Direct / Drag & Drop: Pass a .desktop file path or drag-and-drop it directly onto the script.
Truyền đường dẫn hoặc kéo-thả trực tiếp file .desktop vào script.
./Universal_Autostart_Toggle_Tool.sh --pin
	Create Menu Launcher: Installs a launcher in your Application Menu (and pins it to KDE Panel) so you can drop .desktop files onto it anytime.
Tạo lối tắt trong Menu ứng dụng (và ghim lên thanh Panel KDE) để kéo-thả file tiện lợi.
./Universal_Autostart_Toggle_Tool.sh --unpin
	Remove Launcher: Cleanly removes the menu launcher and helper copy.
Gỡ bỏ hoàn toàn lối tắt đã tạo khỏi Menu và hệ thống.


⚙️ How It Works / Cơ chế hoạt động

1. Input & Validation / Kiểm tra đầu vào: Decodes file:// or applications: URIs, resolves duplicate .desktop entries, and parses the [Desktop Entry] block safely.
Giải mã đường dẫn file:// hoặc applications:, xử lý trùng tên file .desktop và trích xuất thông tin chuẩn xác.
2. Runner Generation / Tạo trình khởi chạy riêng: Builds an isolated wrapper script in ~/.local/bin/<app>-runner.sh with shell-escaped parameters (printf %q) and a desktop settle delay (AUTOSTART_DELAY=6).
Tạo script chạy độc lập tại ~/.local/bin/<app>-runner.sh được mã hóa ký tự an toàn (printf %q) kèm độ trễ chờ hệ thống ổn định (AUTOSTART_DELAY=6).
3. Window Minimization / Thu nhỏ cửa sổ tự động:
	• KDE Wayland: Loads a transient KWin JavaScript watcher via busctl that catches the first matching window and sets w.minimized = true, then immediately unloads itself.
Nạp script KWin tạm thời qua busctl để bắt cửa sổ đầu tiên khớp tên và thu nhỏ ngay lập tức, sau đó tự giải phóng.
	• X11 / XWayland: Matches window class via xdotool / kdotool (or docks to tray if kdocker is available).
Tìm lớp cửa sổ qua xdotool / kdotool để thu nhỏ (hoặc đưa vào khay hệ thống nếu có kdocker).
4. Autostart Hook / Đăng ký khởi động: Writes a clean XDG entry to ~/.config/autostart/<app>-hidden-autostart.desktop.
Tạo file cấu hình XDG chuẩn tại ~/.config/autostart/<app>-hidden-autostart.desktop.

🛠️ Environment Variables & Logs / Biến môi trường & Nhật ký lỗi

• Custom Timing / Tùy chỉnh thời gian chờ:
You can override the default startup delay (6s) or window wait cycles (120 × 0.5s = 60s) before launching:
Bạn có thể thay đổi độ trễ khởi động mặc định (6 giây) hoặc số lần quét cửa sổ (120 × 0.5s = 60s):bash
AUTOSTART_DELAY=10 AUTOSTART_HIDE_TRIES=160 ./Universal_Autostart_Toggle_Tool.sh
Use code with caution.
• Diagnostic Logs / Xem nhật ký chẩn đoán:
	• Main tool log / Nhật ký chính của công cụ: ~/Documents/autostart_toggle.log
	• Per-app output log / Nhật ký đầu ra riêng từng ứng dụng: ~/Documents/autostart_<app>.log

📋 Requirements / Yêu cầu hệ thống

• Core / Cơ bản: bash, dbus (busctl for KDE Plasma), libnotify (notify-send for desktop notifications).
• GUI Picker & Tray (at least one) / Hộp thoại & Khay hệ thống (cần ít nhất 1): kdialog, zenity, yad, or python3 with PyQt5/PyQt6.
• X11 Window Hiding (auto-installed if missing) / Ẩn cửa sổ trên X11 (tự cài nếu thiếu): xdotool (optional: kdotool, kdocker).
