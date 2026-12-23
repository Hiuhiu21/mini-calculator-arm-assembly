# Mini Calculator using ARM Assembly (Raspberry Pi 3 Model B Bare-Metal)

Đồ án cuối kỳ môn **Kiến trúc máy tính và Hợp ngữ**: Xây dựng máy tính bỏ túi kiểu điện thoại chạy trực tiếp (**bare-metal ARMv7 32-bit**, không hệ điều hành) trên **Raspberry Pi 3 Model B V1.2**, biên dịch bằng **FASMARM**, hiển thị giao diện đồ họa lên **màn hình HDMI 640×480 (8BPP)** và điều khiển bằng **1 Joystick KY-023** qua chân GPIO.

## Tính năng chính

- **Giao diện kiểu máy tính điện thoại (640×480, 4 màu):**
  - Khung màn hình LCD 2 dòng phía trên: Dòng 1 hiển thị biểu thức (`11 / 8 =`) hoặc thông báo lỗi; Dòng 2 hiển thị số đang nhập hoặc kết quả (`1.375`, `-0.25`, `162`).
  - Lưới 18 phím 4×5 (`C`, `<`, `N`, `/`, `7 8 9 *`, `4 5 6 -`, `1 2 3 +`, phím `0` rộng không gạch chéo, `=`), viền trắng làm nổi bật phím đang chọn, vẽ lại từng phím thay đổi chống nhấp nháy.
- **Lõi tính toán ARMv7 thuần lệnh cơ bản (`src_basic/math.asm`):**
  - Hỗ trợ đầy đủ `+`, `-`, `*`, `/` cho số nguyên 32-bit có dấu, nhập nhiều chữ số, đổi dấu `N` (`+/-`), xóa lùi `<` (Backspace), xóa hết `C`, tính nối tiếp (`5 + 3 * 2 = 16`).
  - Phép chia `/` tự tính và hiển thị tối đa **4 chữ số sau dấu phẩy** hoàn toàn bằng số học nguyên (tự cắt số `0` thừa ở cuối: `11 / 8 = 1.375`, `10 / 2 = 5`, `-1 / 4 = -0.25`).
  - Phát hiện và báo lỗi an toàn khi chia cho `0` (`ERR: DIV BY 0`) hoặc tràn số 32-bit (`ERR: OVERFLOW`).

## Cấu trúc mã nguồn (`src_basic/`)

| File | Chức năng |
|---|---|
| `src_basic/kernel7.asm` | Chương trình chính (`org $8000`, `sp = $1000`), khóa core phụ, cấu hình GPIO9/10/11 + pull-up, vòng lặp điều khiển, vẽ phím và máy trạng thái |
| `src_basic/math.asm` | Các hàm số học 32-bit (`Op_Add`, `Op_Sub`, `Op_Mul`, `UDiv32`, `Op_Div` 4 chữ số thập phân, `Append_Digit`) chỉ dùng tập lệnh ARM cơ bản |
| `src_basic/display.asm` | Chuyển số nguyên sang chuỗi (`IntToStr`), vẽ chuỗi (`Draw_Str`), hiển thị khung LCD 2 dòng & định dạng số thập phân (`Draw_Display`) |
| `src_basic/FBinit8.asm` | Khởi tạo Framebuffer HDMI 640×480 8BPP (4 màu) qua giao thức Mailbox Property Interface |
| `src_basic/Font8x8.asm` | Bộ font bitmap 8×8 ký tự ASCII (đã chỉnh nét số `0` bo tròn không gạch chéo) |
| `src_basic/timer2_2Param.asm` | Hàm tạo trễ `TIMER` theo System Timer (`BASE + $3000`), tái sử dụng nguyên bản từ bài thực hành của lớp |
| `src_basic/config.txt` | Cấu hình boot Raspberry Pi 32-bit (`arm_64bit=0`, `kernel=kernel7.img`, `disable_overscan=1`) |

## Sơ đồ nối 5 dây — Điều khiển ĐỦ 4 HƯỚNG (Raspberry Pi 3B + 1 Joystick KY-023)

> **Cảnh báo an toàn:** Rút nguồn trước khi cắm dây. **Tuyệt đối không cắm dây nào vào Pin 2 hoặc Pin 4 (`5V`)!** Cả 5 dây đều cắm vào các chân GPIO `3.3V` nằm liền kề ở hàng 9–12.

**Nguyên lý đảo cực 2 pha (không cần ADC ngoài):** Chân `+5V` và `GND` của biến trở Joystick được nối vào 2 chân Output (`GPIO24`, `GPIO25`, dòng tiêu thụ chỉ `0.66 mA`, hoàn toàn an toàn). Phần mềm đảo cực nhanh giữa Pha 1 (`3.3V / 0V`) và Pha 2 (`0V / 3.3V`): ở tâm giữa `VRx`/`VRy` luôn đọc mức `1` (`~1.73V`), còn khi gạt về bất kỳ 1 trong 4 hướng sẽ kéo về `0V` (`0`) ở đúng pha tương ứng!

Đặt Raspberry Pi theo chiều cổng `DISPLAY` / `Made in the UK` ở **phía trên**, hàng 40 chân GPIO dọc **bên phải**, đếm từ trên xuống:

| Chân Joystick | Chân Raspberry Pi 3B | Vị trí (từ trên xuống) | Chức năng |
|---|---|---|---|
| **`+5V`** | **Pin 18 (`GPIO24`)** | Hàng 9, cột NGOÀI | Output đảo cực `3.3V / 0V` |
| **`VRx`** | **Pin 19 (`GPIO10`)** | Hàng 10, cột TRONG | Input pull-up: **Trái / Phải** |
| **`SW`** | **Pin 21 (`GPIO9`)** | Hàng 11, cột TRONG | Input pull-up: **Ấn xuống = Chọn phím** |
| **`GND`** | **Pin 22 (`GPIO25`)** | Hàng 11, cột NGOÀI | Output đảo cực `0V / 3.3V` |
| **`VRy`** | **Pin 23 (`GPIO11`)** | Hàng 12, cột TRONG | Input pull-up: **Lên / Xuống** |

*(Nếu khi cầm Joystick bị ngược trục Trái↔Phải hoặc Lên↔Xuống, chỉ cần xoay Joystick hoặc đảo 2 dây `Pin 18 ↔ Pin 22` / `Pin 19 ↔ Pin 23`.)*

## Cách biên dịch & chạy trên Raspberry Pi 3B

1. Mở `src_basic/kernel7.asm` trong **FASMWARM 1.43** và bấm **Compile (`Ctrl + F9`)** để tạo `src_basic/kernel7.img`.
2. Format thẻ nhớ microSD định dạng **FAT32** và chép đủ **4 file** vào thư mục gốc thẻ nhớ:
   - `bootcode.bin` và `start.elf` *(lấy từ `tài liệu tkhao/Resources/Resources/2B-3B/`)*
   - `src_basic/config.txt`
   - `src_basic/kernel7.img`
3. Cắm thẻ nhớ, cáp HDMI và cấp nguồn cho Raspberry Pi 3B.

### Chạy kiểm tra hiển thị trên QEMU (tùy chọn)
```powershell
cd "C:\hoc tap\Mini Calculator using ARM Assembly"
qemu-system-arm -M raspi2b -device loader,file=src_basic\kernel7.img,addr=0x8000,force-raw=on -device loader,addr=0x8000,cpu-num=0
```

## Tài liệu tham khảo

1. **COS10004 Computer Systems — Raspberry Pi Labs** (`CHAR4-DIY_KBD`, `DrawPixel-example`, `OK04-Input`, `Resources/2B-3B`).
2. **Peter Lemon (Krom)** — *Raspberry Pi Bare Metal Assembly* (`Font8x8.asm`, cấu trúc vẽ ký tự Framebuffer 8BPP).
3. **Raspberry Pi Firmware Wiki** — *Mailbox Property Interface*: https://github.com/raspberrypi/firmware/wiki/Mailbox-property-interface
4. **Broadcom** — *BCM2835 ARM Peripherals Datasheet* (mục 6.1 GPIO `GPFSEL`/`GPLEV0`/`GPPUD`/`GPPUDCLK0`, mục 12 System Timer).
5. **ARM Limited** — *ARMv7-A/R Architecture Reference Manual* (tập lệnh cơ bản, cờ trạng thái `NZCV`, thanh ghi `MPIDR`).
