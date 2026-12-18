# Funky Arrow! – Tap Puzzle (Godot 4)

Bản dựng lại cơ chế cốt lõi của **Maze Out! – Tap Puzzle** bằng **Godot 4.5 (GDScript)** với 5 màn chơi độ khó tăng dần, dữ liệu màn tách hoàn toàn khỏi code (`JSON`) và công cụ tự kiểm tra độ giải được của màn chơi.

**Chơi bản Web trên itch.io:** [Funky Arrow by jackkhi204](https://jackkhi204.itch.io/funky-arrow)

---

## 1. Bạn chọn game nào, và vì sao?

Tôi chọn **Maze Out! – Tap Puzzle** vì cơ chế giải đố của game khá mới lạ so với các dòng puzzle quen thuộc, đồng thời tôi muốn thử tự tay dựng lại lối chơi này một lần để hiểu rõ cách nó vận hành từ bên trong.

## 2. Bạn làm được gì, chưa làm được gì?

**Đã làm được:**
- Hoàn thiện trọn vẹn vòng lặp chơi chính: chạm mũi tên để thoát khỏi bàn nếu đường thẳng phía trước trống, va chạm và nháy đỏ + mất 1 mạng (tổng 3 mạng) nếu bị chặn, đồng hồ đếm ngược, điều kiện thắng/thua và nút chơi lại/chuyển màn.
- Tách hoàn toàn dữ liệu màn chơi ra file JSON ([data/levels_manifest.json](data/levels_manifest.json) và `data/level_01.json` – `level_05.json`); muốn thêm màn 6 chỉ cần thêm file JSON mới và khai báo một dòng trong manifest, không cần sửa code.
- Xây dựng công cụ tự kiểm tra màn chơi ([scripts/LevelValidator.gd](scripts/LevelValidator.gd) và [tools/validate_levels.gd](tools/validate_levels.gd)): kiểm tra trùng ô, hợp lệ đường đi, phát hiện vòng lặp deadlock, tính số bước tối thiểu (`min_steps`), số lớp phụ thuộc (`waves`) và in ra thứ tự giải hợp lệ ngay trong Godot Editor.

**Chưa làm được:**
- Chưa đầu tư nhiều về âm thanh và hiệu ứng âm thanh chất lượng (SFX khi chạm, thoát mũi tên, va chạm, thắng/thua, nhạc nền) cũng như các hiệu ứng đồ họa nâng cao.

## 3. Màn 5 khó hơn màn 1 ở chỗ nào? Bạn tăng độ khó bằng cách nào?

Màn 5 khó hơn màn 1 ở chỗ có rất nhiều mũi tên và chướng ngại vật đan xen sâu bên trong bàn chơi. Người chơi không thể chạm theo cảm tính mà buộc phải hiểu rõ cơ chế của game (mũi tên chỉ cần đường thẳng từ đầu mũi tên ra biên trống, thân uốn cong tự trượt theo) để gỡ từng lớp từ ngoài vào trong trước khi hết giờ.

Cách tăng độ khó qua 5 màn (kiểm chứng bằng chỉ số `waves` – số lớp phụ thuộc từ `LevelValidator`):

| Màn | Tên màn | Lưới | Số mũi tên | Số lớp (`waves`) | Thời gian | Điểm mới |
| :-: | --- | :-: | :-: | :-: | :-: | --- |
| 1 | First Steps | 4×4 | 5 | 2 | 45s | Mũi tên thẳng, làm quen đường trống và bị chặn |
| 2 | Around the Bend | 5×5 | 8 | 3 | 45s | Thêm mũi tên gập góc (chữ L) |
| 3 | Interlock | 6×6 | 12 | 5 | 50s | Các mũi tên uốn cong đan xen nhau |
| 4 | The Bottleneck | 7×7 | 15 | 6 | 55s | Nút thắt cổ chai, chỉ mở vài lối ra ban đầu |
| 5 | Grand Maze | 8×8 | 20 | 7 | 60s | Dày đặc chướng ngại vật bên trong, áp lực thời gian cao |

## 4. Nếu có thêm 1 tuần, bạn làm gì trước tiên?

Nếu có thêm 1 tuần, việc đầu tiên tôi sẽ làm là dành thời gian nghiên cứu kỹ hơn lý do vì sao bản gốc lại cuốn hút đến vậy (nhịp độ màn chơi, cảm giác phản hồi hình ảnh – âm thanh, cách dẫn dắt người chơi), đồng thời tìm hiểu sâu hơn về thuật toán sinh màn và xử lý cấu trúc màn chơi khi bản đồ ngày càng phức tạp hơn.

---

## Cách chạy & kiểm tra nhanh

- **Chơi thử:** Mở dự án bằng Godot 4.5+ và nhấn **F5** (scene chính: `res://scenes/Main.tscn`).
- **Thêm màn 6 (không sửa code):** Tạo `res://data/level_06.json` theo cấu trúc các màn cũ và thêm đường dẫn vào `res://data/levels_manifest.json`.
- **Chạy công cụ kiểm tra màn chơi trong Godot GUI:** Mở `res://tools/validate_levels.gd` trong Script Editor và nhấn **`Ctrl+Shift+X`** (**File → Run**); kết quả `[PASS]`/`[FAIL]`, số bước tối thiểu và thứ tự giải sẽ hiện ở khung **Output**.
