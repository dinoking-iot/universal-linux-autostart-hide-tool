<div align="center">
<h1>👻 Universal Autostart Toggle Tool</h1>
<p>
<img src="https://img.shields.io/badge/Platform-All_Linux_Distros-FCC624?style=for-the-badge&logo=linux&logoColor=black" alt="Platform" />
<img src="https://img.shields.io/badge/Desktop-KDE_Plasma_Wayland_%2B_X11-1D99F3?style=for-the-badge&logo=kde&logoColor=white" alt="Desktop" />
<img src="https://img.shields.io/github/v/release/dinoking-iot/universal-linux-autostart-hide-tool?style=for-the-badge&label=Version&color=blue&display_name=release" alt="Version" />
<img src="https://img.shields.io/badge/Support-Native_%2B_Flatpak-4EAA25?style=for-the-badge&logo=flatpak&logoColor=white" alt="Support" />
<img src="https://img.shields.io/badge/Mode-One--Step_Smart_Toggle-orange?style=for-the-badge" alt="Mode" />
</p>
</div>

> EN: A lightweight Linux utility that makes any application launch silently minimized at login via a single click or drag-and-drop, and removes all hooks cleanly when triggered again.

> VI: Tiện ích gọn nhẹ trên Linux giúp mọi ứng dụng tự khởi động ẩn khi đăng nhập chỉ qua một lần nhấp hoặc kéo-thả, và tự dọn sạch toàn bộ cấu hình khi kích hoạt lại.

---

📊 Technical Specs / Thông số kỹ thuật

---

• Display Protocols / Giao thức hiển thị: KDE Wayland (KWin D-Bus) and X11 / XWayland (Tự nạp mã ẩn cửa sổ trên KDE Wayland và hỗ trợ đầy đủ X11)

• App Compatibility / Tương thích ứng dụng: Native desktop apps, Electron clients, browser web-apps, and Flatpak (Nhận diện tốt ứng dụng gốc, web-app và gói Flatpak)

• Taskbar & Tray / Thanh tác vụ & Khay: Auto-pin to Plasma Task Manager and tray log monitor (Tự ghim ứng dụng lên thanh tác vụ và tích hợp biểu tượng xem nhật ký)

• Timing & Logs / Thời gian chờ & Nhật ký: 6-second default settle delay with separated logs in ~/Documents/ (Chờ 6 giây sau đăng nhập và tách riêng nhật ký lỗi trong thư mục Documents)

---

✨ Key Highlights / Điểm nổi bật

---

• One-Step Smart Toggle / Bật-tắt thông minh một bước: Run the tool once with an application to enable silent startup, and trigger it again with the same app to remove all generated wrappers and startup entries. (Chạy một lần với ứng dụng để bật tự khởi động ẩn, kích hoạt lại với chính ứng dụng đó để xóa sạch mọi tệp cấu hình đã tạo.)

• Wayland & X11 Window Hiding / Ẩn cửa sổ trên cả Wayland & X11: Loads a temporary window-minimizing script on KDE Wayland without extra dependencies, and supports standard window utilities on X11 sessions. (Nạp đoạn mã thu nhỏ cửa sổ tạm thời trên KDE Wayland mà không cần cài thêm gói, đồng thời tương thích công cụ cửa sổ chuẩn trên X11.)

• Native & Flatpak Detection / Nhận diện ứng dụng gốc & Flatpak: Separates standard desktop software from browser web-apps, cleans up Flatpak launch parameters, and handles duplicate application names accurately. (Phân biệt rõ phần mềm gốc với ứng dụng web, tự lọc tham số khởi chạy của Flatpak và xử lý chính xác các ứng dụng trùng tên.)

• Auto-Pin to Taskbar / Tự động ghim lên thanh tác vụ: Pins hidden applications to your KDE task manager so they remain accessible when minimized, and unpins them cleanly upon removal. (Tự động ghim ứng dụng chạy ẩn lên thanh tác vụ của KDE để dễ mở lại, và tự gỡ ghim khi tắt chế độ chạy ẩn.)

• Interactive Picker & Tray Logs / Danh sách chọn & Nhật ký khay hệ thống: Launch without arguments for a searchable app selection dialog, create a drop-target launcher on your menu, and inspect separated error logs from the system tray. (Mở hộp thoại chọn ứng dụng khi chạy trực tiếp, hỗ trợ ghim lối tắt kéo-thả ra menu và xem nhật ký lỗi riêng biệt ngay dưới khay hệ thống.)

---

🚀 Installation Guide / Hướng dẫn cài đặt

---

1. Download & Prepare / Tải về và cấp quyền: Grab the latest Universal_Autostart_Toggle_Tool.sh from the Releases section on the right sidebar and make it executable with chmod +x Universal_Autostart_Toggle_Tool.sh. (Tải tệp mới nhất ở mục Releases phía cột bên phải và cấp quyền thực thi bằng dòng lệnh.)
   
2. Choose Launch Mode / Chọn cách khởi chạy: Run ./Universal_Autostart_Toggle_Tool.sh to open the graphical app picker, drag any desktop shortcut onto the file, or pass --pin to place a drop-target icon on your panel. (Chạy trực tiếp để mở danh sách chọn bằng giao diện, kéo thả lối tắt ứng dụng vào tệp, hoặc thêm tham số ghim biểu tượng lên thanh công cụ.)
   
3. Toggle or Unpin / Gỡ bỏ hoặc dọn dẹp: Trigger the same app again to remove its hidden autostart setup, or run with --unpin to remove the panel launcher. (Kích hoạt lại với chính ứng dụng đó để xóa cấu hình chạy ẩn, hoặc chạy kèm tham số gỡ ghim để dọn sạch lối tắt.)

---

<div align="center">
<a href="https://github.com/dinoking-iot/universal-linux-autostart-hide-tool/releases/latest">
<img src="https://img.shields.io/badge/DOWNLOAD_LATEST_RELEASE-GitHub_Releases-2ea44f?style=for-the-badge&logo=github&logoColor=white" alt="Download Latest Release" />
</a>
</div>

---

🤝 Community & Feedback / Cộng đồng & Phản hồi

• Developer / Tác giả: dinoking

• Issue Reports / Báo cáo sự cố: Share diagnostic files from your Documents folder on GitHub Issues or with the community at facebook.com. (Gửi tệp nhật ký chẩn đoán trong thư mục Documents tại mục GitHub Issues hoặc nhóm hỗ trợ trên Facebook.)

If you find this project helpful, please click Star at the top to support future updates! / Nếu thấy dự án hữu ích, hãy nhấn Star ở góc trên để ủng hộ các bản cập nhật tiếp theo!
