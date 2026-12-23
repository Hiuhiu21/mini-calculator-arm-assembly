# Script Thuyết Trình Phần Demo & Kiểm Thử Phần Cứng (Theo Report)

**Đề tài:** Mini Calculator using ARM Assembly on Raspberry Pi 3 Model B  
**Phạm vi:** Lắp ráp phần cứng, hiển thị HDMI, demo trực tiếp trên bo mạch thật và kết quả kiểm thử `TC01–TC14` (bám sát Mục 4.1–4.4 và Phần V của `MiniCalculator_ARM_Assembly_Report.docx`)  
**Thời lượng dự kiến:** ~6 phút (đã tính thời gian thao tác joystick trực tiếp trên bo mạch)

---

## 1. Giới thiệu phần cứng & Cách đấu nối thực tế (~1 phút 15 giây)

**Tài liệu đối chiếu:** Mục 4.1, 4.2 · `Figure 7` · `Table 1`

### Lời thoại

**`[Chỉ bo mạch thật / Figure 7 & Table 1]`**  
Bây giờ em xin trình bày phần triển khai thực tế và demo trực tiếp trên phần cứng **Raspberry Pi 3 Model B V1.2**.

Toàn bộ chương trình sau khi biên dịch bằng FASMARM chỉ là một file `kernel7.img` khoảng 12 KB. Em chép đúng **4 file** vào thư mục gốc thẻ nhớ microSD định dạng FAT32 gồm `bootcode.bin`, `start.elf`, `config.txt` và `kernel7.img`, nên khi cấp nguồn máy chạy thẳng bare-metal không qua hệ điều hành.

Về phần nối dây, em dùng **5 dây cắm trực tiếp** từ tay cầm joystick KY-023 vào 5 chân liền kề của Raspberry Pi là **Pin 18, 19, 21, 22 và 23** (nằm gọn trong hàng 9 đến hàng 12):
- Hai chân nguồn `+5V` và `GND` của joystick nối vào `GPIO24` (Pin 18) và `GPIO25` (Pin 22) để đảo cực 3.3 V.
- Ba chân tín hiệu `VRx`, `VRy` và nút nhấn `SW` nối vào `GPIO10`, `GPIO11` và `GPIO9` có bật điện trở kéo lên nội bộ.

Cách đấu này hoàn toàn không đụng vào hai chân nguồn `5 V` ở Pin 2 và Pin 4. Dòng điện chạy qua hai biến trở của joystick chỉ khoảng **0.66 mA**, rất nhỏ so với ngưỡng 16 mA của mỗi chân GPIO nên chạy lâu vẫn an toàn cho bo mạch.

---

## 2. Khởi động & Quan sát giao diện HDMI thật (~1 phút 15 giây)

**Tài liệu đối chiếu:** Mục 4.3, 4.4 · `Figure 8`

### Lời thoại

**`[Cấp nguồn / Chỉ màn hình HDMI hoặc Figure 8]`**  
Khi cắm cáp HDMI và cấp nguồn 5 V micro-USB, hệ thống đợi **0.5 giây** bằng System Timer để ổn định tín hiệu màn hình, sau đó hiển thị giao diện **640×480** nền đen kiểu máy tính điện thoại.

Phía trên là khung màn hình LCD 2 dòng viền trắng; phía dưới là lưới 18 phím chia rõ 2 màu: màu xám cho phím số và chức năng, màu cam cho cột phép tính. Mặc định khi mới lên, ô số **`7`** sẽ được tô viền trắng sẵn.

Có hai điểm em muốn nhấn mạnh khi trải nghiệm trực tiếp trên màn hình thật:
1. **Không bị nhấp nháy:** Toàn bộ màn hình chỉ vẽ một lần lúc khởi động. Khi gạt joystick, chương trình chỉ vẽ lại đúng 2 ô là xóa viền trắng ô cũ và tô viền trắng ô mới.
2. **Không bị nhảy kép phím:** Phần mềm bắt theo sườn xuống (từ `1` xuống `0`) và chèn khoảng chống rung **150 ms** sau mỗi thao tác, giúp di chuyển từng ô chắc tay dù joystick dùng biến trở analog.

*(Ghi chú nếu chỉ Figure 8 trong báo cáo: Ở đợt quay video thử nghiệm đầu tiên trên lớp như Figure 8, toán hạng thứ hai đang nằm ở Dòng 2; ngay sau đó em đã chỉnh lại hàm `dd_phase0` và `dd_phase1` trong `display.asm` để toàn bộ biểu thức nằm gọn trên Dòng 1, còn Dòng 2 chỉ hiển thị kết quả cuối hoặc dòng báo lỗi `PRESS C TO CLEAR`.)*

---

## 3. Kịch bản Demo trực tiếp trên Raspberry Pi 3B (~2 phút 30 giây)

**Tài liệu đối chiếu:** Mục 4.3–4.5 · `Table 4` · `Figure 8`, `Figure 9`

> **Mẹo lúc đứng demo:** Nói trước phép tính sắp bấm rồi mới gạt cần từ tốn từng nhịp 150 ms để thầy và cả lớp nhìn rõ khung trắng di chuyển.

### Bước 1 — Kiểm tra điều khiển 4 hướng không dùng ADC (`TC01`, `TC02`)
- **Thao tác tay:** Từ ô **`7`** đang sáng viền trắng → gạt **Phải** (`8`) → gạt **Xuống** (`5`) → gạt **Trái** (`4`) → gạt **Lên** (`7`).
- **Lời thoại:**  
  *"Đầu tiên em test điều khiển 4 hướng trên tay cầm KY-023. Từ phím 7 em gạt sang phải qua 8, xuống 5, sang trái 4 rồi lên lại 7. Cả 4 hướng đều nhận chính xác nhờ kỹ thuật đảo cực 2 pha mà không cần gắn thêm mạch ADC ngoài, và thầy có thể thấy màn hình không hề bị chớp nháy."*

### Bước 2 — Xóa lùi `<` và Trừ nhiều chữ số (`TC11`, `TC03` — `Figure 8`)
- **Thao tác tay:** Nhập **`8` `8`** → di chuyển tới **`<`** nhấn chọn (thấy lùi về `8`) → bấm **`C`** xóa → nhập **`5` `6` `-` `2` `3` `=`**.
- **Lời thoại:**  
  *"Tiếp theo em thử nhập nhầm số `88` rồi bấm phím `<` để xóa lùi — màn hình rút gọn ngay về `8`. Bây giờ em bấm `C` xóa màn hình và tính phép trừ nhiều chữ số `56 - 23 =`... kết quả hiển thị chính xác là `33` ở Dòng 2."*

### Bước 3 — Phép nhân và Tính nối tiếp (`TC05`, `TC10`)
- **Thao tác tay:** Bấm **`C`** → nhập **`5` `*` `5` `=`** (ra `25`) → **không bấm `C`**, bấm thẳng **`-` `6` `=`** (ra `19`).
- **Lời thoại:**  
  *"Em thử tiếp phép nhân và tính nối tiếp. Bấm `5 * 5 =` ra `25`. Lúc này không cần xóa, em bấm tiếp `- 6 =` thì máy tự lấy kết quả `25` trừ đi `6` ra đúng `19`, giống cách dùng trên máy tính điện thoại."*

### Bước 4 — Chia hết và Chia 4 chữ số thập phân (`TC07`, `TC06` — `Figure 9`)
- **Thao tác tay:** Bấm **`C`** → nhập **`6` `/` `3` `=`** (ra `2`) → bấm **`C`** → nhập **`1` `1` `/` `8` `=`** (ra `1.375`).
- **Lời thoại:**  
  *"Sang phần phép chia không dùng FPU. Với phép chia hết như `6 / 3 =`, máy hiện gọn số nguyên `2` chứ không bị dư `.0`. Còn với phép chia dư như `11 / 8 =`, thuật toán chia nguyên của em tính ra `3750` ở phần thập phân rồi tự cắt số `0` thừa ở cuối để hiển thị chuẩn `1.375`."*

### Bước 5 — Bắt lỗi chia cho 0 và Phục hồi trạng thái (`TC12`, `TC13`)
- **Thao tác tay:** Bấm **`C`** → nhập **`9` `/` `0` `=`** (hiện `ERR: DIV BY 0` / `PRESS C TO CLEAR`) → bấm **`C`** → nhập **`4` `+` `5` `=`** (ra `9`).
- **Lời thoại:**  
  *"Cuối cùng em test trường hợp lỗi chia cho 0: bấm `9 / 0 =`, máy chặn ngay và hiện `ERR: DIV BY 0` kèm hướng dẫn `PRESS C TO CLEAR` mà không bị treo hay sập chương trình. Bấm `C` để xóa lỗi rồi tính lại `4 + 5 =`, máy về trạng thái bình thường và trả ra `9`."*

---

## 4. Tổng kết kết quả kiểm thử trên phần cứng thật (~1 phút 15 giây)

**Tài liệu đối chiếu:** Phần V · `Table 4` · `Figure 8`, `Figure 9`

### Lời thoại

**`[Chỉ Table 4 trong báo cáo]`**  
Ngoài các thao tác vừa demo trực tiếp, nhóm em đã chạy kiểm tra đầy đủ **14 test case từ TC01 đến TC14** trong **Table 4** và toàn bộ đều đạt kết quả kỳ vọng:
- **Nhóm nhập liệu & tính toán cơ bản (`TC01–TC05`, `TC10`, `TC11`):** khởi động, di chuyển 4 hướng, cộng trừ nhân số nhiều chữ số, số âm (`3 - 10 = -7`, `-12 * 3 = -36`), đổi dấu bằng phím `N`, xóa lùi `<` và tính nối tiếp.
- **Nhóm phép chia thập phân (`TC06–TC09`):** chia hết (`6 / 3 = 2`), chia thập phân hữu hạn (`11 / 8 = 1.375`), phân số âm nằm giữa `-1` và `0` (`-1 / 4 = -0.25`) và số thập phân tuần hoàn lấy đúng 4 chữ số (`10 / 3 = 3.3333`).
- **Nhóm kiểm soát lỗi (`TC12–TC14`):** chia cho 0 (`ERR: DIV BY 0`), khôi phục sau lỗi bằng phím `C`, và kiểm tra tràn số nguyên có dấu 32-bit với `2147483647 + 1` báo đúng `ERR: OVERFLOW`.

Qua quá trình chạy thực tế liên tục trên Raspberry Pi 3B, mạch 5 dây nhận đủ 4 hướng và nút bấm ổn định, không bị tràn stack hay nhấp nháy hình ảnh. Phần demo và báo cáo kiểm thử phần cứng của em đến đây là hết, em mời thầy đặt câu hỏi ạ.

---

## 5. Q&A nhanh hay bị hỏi lúc đứng Demo phần cứng

1. **Hỏi: Cắm trực tiếp 2 đầu nguồn joystick vào chân GPIO có làm cháy chân Pi không?**  
   *Trả lời:* Dạ không ạ. Bên trong KY-023 có hai biến trở `10 kΩ` mắc song song nên tổng trở là `5 kΩ`. Ở mức `3.3 V`, dòng qua chân `GPIO24` và `GPIO25` chỉ là `0.66 mA`, thấp hơn rất nhiều so với giới hạn `16 mA` mỗi chân, và em tuyệt đối không nối dây nào vào chân `5 V` (Pin 2, Pin 4).

2. **Hỏi: Tại sao khi gạt joystick thì con trỏ đi từng ô một mà không bị trôi liên tục nhiều ô?**  
   *Trả lời:* Vì em kết hợp hai cơ chế: chỉ kích hoạt khi phát hiện **sườn xuống** (trạng thái trước là `1`, trạng thái hiện tại là `0`), và ngay khi nhận một bước di chuyển thì gọi hàm `TIMER` trễ **150 ms** để chống rung cho biến trở analog khi đi qua vùng chuyển mức `0.9 V – 1.6 V`.

3. **Hỏi: Tại sao màn hình không bị nhấp nháy lúc di chuyển giữa các phím?**  
   *Trả lời:* Em chỉ gọi `paint_all` vẽ toàn bộ 640×480 pixel đúng một lần khi khởi động. Khi di chuyển joystick, code chỉ vẽ lại đúng 2 ô phím là ô cũ (`ST_WAS`, trả viền đen) và ô mới (`ST_SEL`, vẽ viền trắng 4 px); phần màn hình LCD chỉ vẽ lại khi nhấn nút chọn phím.

4. **Hỏi: Tại sao trong ảnh video trên lớp (Figure 8) số thứ hai bị xuống dòng, còn bản demo/Figure 9 lại nằm chung một dòng?**  
   *Trả lời:* Ở phiên bản test đầu tiên lúc quay video trên lớp, em để toán hạng B hiển thị ở Dòng 2. Sau khi xem lại thấy dễ nhầm với kết quả, em đã cập nhật `dd_phase0` và `dd_phase1` trong `display.asm` để giữ nguyên cả biểu thức trên Dòng 1 và dành hẳn Dòng 2 cho kết quả sau khi bấm `=`.

5. **Hỏi: Nếu vừa chia `11 / 8 = 1.375` xong mà bấm nối tiếp `+ 2 =` thì máy tính ra bao nhiêu?**  
   *Trả lời:* Máy sẽ ra `3` ạ. Như em đã nêu rõ trong phần hạn chế của báo cáo (Mục VI), các thanh ghi toán hạng hiện đang lưu số nguyên 32-bit nên khi tính nối tiếp sau phép chia thập phân, máy lấy phần thương nguyên (`1`) để tính tiếp chứ chưa mang phần dư thập phân sang phép sau.
