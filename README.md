# Left 4 Dead 2 — Bộ Pack USB 7–12+ Người Chơi (Mang Ra Quán Net)

Bộ mod/plugin đóng gói sẵn cho **Left 4 Dead 2 (Steam, Windows)**, dễ chép vào USB mang ra quán net chơi cùng nhóm đông **7–12+ người**, kèm 3 mức độ khó quái nhân hệ số, 8 nhân vật gốc không trùng và giao diện máu đồ họa 8 khung góc dưới trái.

## Tính năng chính

- **Hỗ trợ 7–12+ người chơi cùng lúc:** Mặc định `sv_maxplayers 12` (đổi nhanh giữa `8 / 10 / 12 / 16` người qua menu cấu hình).
- **Không tự thả bot đồng đội:** Mặc định đặt tối thiểu 1 người (`l4d_multislots_min_survivors 1`), kể cả nhóm chỉ có 2–3 người game vẫn không thả bot AI vào chiếm chỗ. Có thể bật lại chế độ đủ 4 hoặc 8 bot nếu muốn.
- **3 mức độ khó quái nhân hệ số:**
  - `1_vua_tay` — Vừa Tay: tăng nhẹ máu/số lượng quái đặc biệt cho nhóm đông.
  - `2_kho_cang` — Khó Căng (mặc định): cân bằng tốt cho 7–8 người bắn đã tay.
  - `3_dia_nguc` — Địa Ngục: quái đông, Tank máu trâu, AI Special Infected hung hãn.
- **8 nhân vật gốc không trùng lặp:** Tự động phân đều đủ 8 nhân vật (`Nick, Rochelle, Coach, Ellis, Bill, Zoey, Francis, Louis`). Gõ `!csm` trong khung chat để tự chọn lại nhân vật bất cứ lúc nào.
- **HUD đồ họa 8 khung góc dưới trái (`usb_8player_hud.vpk`, ~607 KB):**
  - Ẩn hoàn toàn thanh 4 đồng đội mặc định ở giữa dưới.
  - Ẩn bản thân khỏi danh sách đồng đội.
  - Hiển thị 8 ô ảnh chân dung màu sắc riêng + thanh máu xanh 8 vạch và số máu rõ ràng, gọn gàng, không che tầm bắn.

## Hướng dẫn cài đặt nhanh

Tải về bằng nút **Code -> Download ZIP** (hoặc tải trực tiếp bản nén nhánh `main`), rồi giải nén ra thư mục bất kỳ hoặc chép thẳng vào USB.

### 1. Máy Host (người tạo phòng)
1. Mở game Steam sẵn trên máy, sau đó chạy **`1_CAI_VA_MO_GAME_HOST.bat`**.
   - Script tự tìm thư mục Left 4 Dead 2 trên Steam, chép pack và mở game kèm cờ `-insecure` (an toàn VAC).
2. Vào game, tạo phòng chế độ **Local Server** để bạn bè cùng vào.
3. Muốn đổi độ khó, số người tối đa hoặc bật/tắt bot đồng đội: chạy **`2_DOI_DO_KHO_VA_SO_NGUOI.bat`**.
4. Chơi xong muốn trả máy về nguyên bản sạch sẽ: chạy **`3_GO_BO_MOD_KHOI_PHUC.bat`**.

### 2. Máy Bạn Bè (người vào phòng)
- Không cần cài plugin hay chạy `-insecure`.
- Chỉ cần chạy **`4_CAI_HUD_8_NGUOI_CHO_BAN_BE.bat`** — script chỉ chép đúng 1 file giao diện **`usb_8player_hud.vpk`** (~607 KB), an toàn VAC 100%.

## Cấu trúc thư mục

- `1_CAI_VA_MO_GAME_HOST.bat` — Cài trọn bộ cho máy Host và mở game đúng cờ.
- `2_DOI_DO_KHO_VA_SO_NGUOI.bat` — Đổi preset độ khó (`1/2/3`), số slot (`8/10/12/16`) và chế độ bot (`1/4/8`).
- `3_GO_BO_MOD_KHOI_PHUC.bat` — Gỡ sạch mod khỏi thư mục game.
- `4_CAI_HUD_8_NGUOI_CHO_BAN_BE.bat` — Cài riêng HUD 8 người cho máy bạn bè.
- `HUONG_DAN_RA_NET.txt` — Ghi chú nhanh mang ra quán net.
- `pack/` — Toàn bộ Metamod, SourceMod, plugin `.smx`, cấu hình và `usb_8player_hud.vpk`.
- `presets/` — 3 bộ cấu hình độ khó (`1_vua_tay`, `2_kho_cang`, `3_dia_nguc`).
- `scripts/` — Các script PowerShell được gọi bởi 4 file `.bat`.

## Lưu ý

- Máy Host **phải** chạy bằng `1_CAI_VA_MO_GAME_HOST.bat` (có sẵn `-insecure`) khi dùng plugin SourceMod.
- Khi chơi xong ở quán net, bạn có thể chạy `3_GO_BO_MOD_KHOI_PHUC.bat` để dọn sạch file mod trên máy.
