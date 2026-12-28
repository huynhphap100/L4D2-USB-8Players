# Left 4 Dead 2 — Bộ Pack USB 7–12 Người Chơi (Mang Ra Quán Net)

Bộ mod/plugin đóng gói sẵn cho **Left 4 Dead 2 (Steam, Windows)**, dễ chép vào USB mang ra quán net chơi cùng nhóm đông **7–12 người**, kèm quái thường tự động tăng giảm theo số người, 3 mức độ khó, 8 nhân vật gốc không trùng và giao diện máu đồ họa 8–12 khung góc dưới trái.

## Tính năng chính

- **Hỗ trợ 7–12 người chơi cùng lúc:** Mặc định `sv_maxplayers 12` (đổi nhanh giữa `8 / 10 / 12` người qua file số 2 để khớp đúng tối đa 12 thẻ HUD).
- **Không tự thả bot đồng đội:** Mặc định đặt tối thiểu 1 người (`l4d_multislots_min_survivors 1`), kể cả nhóm chỉ có 2–3 người game vẫn không thả bot AI vào chiếm chỗ. Có thể bật lại chế độ đủ 4 hoặc 8 nhân vật nếu muốn.
- **Zombie thường tự động tăng giảm theo số người (`usb_dynamic_horde.smx`):**
  - Nhóm 2–3 người sẽ gặp lượng zombie thường sát game gốc hơn, không bị ngợp bởi số lượng của nhóm 8.
  - Càng đông người (4–12 người) lượng zombie thường và bầy lớn tự tăng lên theo 3 mức độ khó.
- **3 mức độ khó rõ rệt:**
  - `1_vua_tay` — Vừa tay: **tắt `AI_HardSI`** để quái đặc biệt dễ thở hơn thật sự, lượng quái thường nhẹ, 1 Tank.
  - `2_kho_cang` — Khó căng (mặc định): bật `AI_HardSI`, tối đa 8 quái đặc biệt, 2 Tank.
  - `3_dia_nguc` — Địa ngục: bật `AI_HardSI`, quái đông 10–12 quái đặc biệt, 2–3 Tank, bầy zombie dày đặc.
- **8 nhân vật gốc không trùng lặp:** Tự động phân đều đủ 8 nhân vật (`Nick, Rochelle, Coach, Ellis, Bill, Zoey, Francis, Louis`). Gõ `!csm` trong khung chat để tự chọn lại nhân vật bất cứ lúc nào.
- **HUD đồ họa 8–12 khung góc dưới trái (`usb_8player_hud.vpk`, ~607 KB):**
  - Ẩn hoàn toàn thanh 4 đồng đội mặc định ở giữa dưới và thay bằng 8–12 thẻ chân dung phối màu + thanh máu xanh 8 vạch và số máu rõ ràng.
  - Cắt tên tiếng Việt dài đúng ranh giới ký tự UTF-8, không bị lỗi ký tự cuối.

## Hướng dẫn cài đặt nhanh

Tải về bằng nút **Code -> Download ZIP** (hoặc tải trực tiếp bản nén nhánh `main`), rồi giải nén ra thư mục bất kỳ hoặc chép thẳng vào USB.

### 1. Máy Host (người tạo phòng)
1. Mở sẵn Steam, sau đó chạy **`1_CAI_VA_MO_GAME_HOST.bat`**.
   - Script tự tìm thư mục Left 4 Dead 2 (dùng chung logic dò ổ đĩa/Steam cho cả 4 file), sao lưu các file gốc bị ghi đè (như `listenserver.cfg`), chép pack và mở game kèm cờ `-insecure` (an toàn VAC).
2. Vào game, tạo phòng chế độ **Local Server** để bạn bè cùng vào.
3. Muốn đổi độ khó, số người tối đa (`8 / 10 / 12`) hoặc bật/tắt bot đồng đội (`1 / 4 / 8`): chạy **`2_DOI_DO_KHO_VA_SO_NGUOI.bat`**.
4. Chơi xong muốn trả máy về nguyên bản sạch sẽ: chạy **`3_GO_BO_MOD_KHOI_PHUC.bat`** (tự khôi phục file cấu hình gốc đã sao lưu, xóa sạch mod, HUD và các file/log phát sinh khi chạy).

### 2. Máy Bạn Bè (người vào phòng)
- Không cần cài plugin hay chạy `-insecure`.
- Chạy **`4_CAI_HUD_8_NGUOI_CHO_BAN_BE.bat`** để chọn:
  - `[1]` **Cài HUD 8–12 người** (chép đúng 1 file `usb_8player_hud.vpk` ~607 KB, an toàn VAC).
  - `[2]` **Gỡ HUD 8–12 người** (trả lại thanh máu 4 người mặc định khi chơi phòng thường).

## Cấu trúc thư mục

- `1_CAI_VA_MO_GAME_HOST.bat` — Sao lưu file gốc, cài trọn bộ cho máy Host và mở game đúng cờ.
- `2_DOI_DO_KHO_VA_SO_NGUOI.bat` — Đổi preset độ khó (`1/2/3`), số slot (`8/10/12`) và chế độ bot (`1/4/8`).
- `3_GO_BO_MOD_KHOI_PHUC.bat` — Khôi phục file gốc, gỡ sạch mod, HUD và file/log phát sinh.
- `4_CAI_HUD_8_NGUOI_CHO_BAN_BE.bat` — Menu Cài / Gỡ riêng HUD 8–12 người cho máy bạn bè.
- `HUONG_DAN_RA_NET.txt` — Ghi chú nhanh mang ra quán net.
- `pack/` — Toàn bộ Metamod, SourceMod, plugin `.smx`, cấu hình và `usb_8player_hud.vpk`.
- `presets/` — 3 bộ cấu hình độ khó (`1_vua_tay`, `2_kho_cang`, `3_dia_nguc`), mỗi bộ gồm `coop.cfg`, `usb_difficulty.cfg` và `AI_HardSI.cfg`.
- `scripts/` — Script PowerShell (`common_l4d2.ps1` dùng chung + 4 script tương ứng 4 file `.bat`).
- `source/` — Mã nguồn đầy đủ để tự chỉnh sửa và biên dịch lại: `usb_team_hud.sp`, `usb_dynamic_horde.sp`, `build_hud_vpk.py`, `include/l4d2_ems_hud.inc`.

## Lưu ý

- Máy Host **phải** chạy bằng `1_CAI_VA_MO_GAME_HOST.bat` (có sẵn `-insecure`) khi dùng plugin SourceMod.
- Khi chơi xong ở phòng thường hoặc trên máy nhà, nhớ bấm gỡ HUD bằng file số 4 (hoặc gỡ trọn bộ bằng file số 3) để lấy lại thanh máu 4 người mặc định.
