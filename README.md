# Asset Library

Kho asset art chung cho team: tìm lại sprite/ảnh đã xuất, lấy ra dùng lại, đính kèm file gốc. Chạy bằng Edge/Chrome, **không cần cài gì**.

## Mở tool
Chạy `Mo-Tool.bat` (tự bật server nhỏ trên máy bạn, chỉ localhost, rồi mở Edge tại http://localhost:8765/).
Không dùng nữa thì chạy `Tat-Server.bat` (không bắt buộc, server rất nhẹ).

Lần đầu: **Chọn / tạo thư viện** → chọn thư mục `library` (hiện là `E:\tool_asset_game\library`, đã có sẵn ~8,5 nghìn asset cắt từ game ICA).
Lần sau tool tự nhớ thư viện (nếu trình duyệt hỏi quyền, bấm "Mở lại thư viện").

## Tìm và lấy asset
- Ô tìm kiếm: theo tên, tag, nhóm, màu — gõ tiếng Việt (có/không dấu) hoặc tiếng Anh đều được (vd `nút vàng`, `icon gold`, `xanh dương`). Lọc theo nhóm / **màu chủ đạo** / tag / cỡ / "Có file gốc".
- Nút **VI | EN** ở góc phải trên cùng để đổi ngôn ngữ giao diện (nhớ lựa chọn trên từng máy).
- Giao diện luôn vừa khít cửa sổ: trang không bị cuộn, chỉ danh sách asset / thanh bên / khung chi tiết cuộn bên trong.
- **Double-click** hoặc Enter = copy ảnh vào clipboard → Ctrl+V vào Godot, Photoshop, Figma…
- Panel bên phải: tải về, **Xuất vào Godot** (ghi file vào thư mục project, tuỳ chọn tạo thư mục theo nhóm / cắt viền trong suốt / ghi đè), xem lớn (click vào ảnh), đổi tên / nhóm / tag.
- Chọn nhiều (Ctrl/Shift+click, Ctrl+A): đổi nhóm, thêm tag, **tải zip**, xuất Godot, xóa.
- Phím tắt: ←↑→↓ di chuyển, Enter copy, Delete xóa, Esc bỏ chọn.
- Xóa = chuyển vào `library/_trash` (khôi phục thủ công).

## Thêm asset mới (artist)
- **➕ Thêm ảnh**, hoặc **kéo-thả** file/thư mục vào cửa sổ, hoặc **Ctrl+V** dán ảnh đang copy.
- Cửa sổ xem trước hiện tên, nhóm gợi ý, ảnh trùng; sửa nhóm, thêm tag chung rồi bấm Import.
- ✂ trên mỗi ảnh để cắt một atlas/spritesheet thành nhiều asset (tự dò mảnh rời nhau).
- **📂 Import thư mục**: quét cả thư mục (vd. project game), phân loại tự động, bỏ file trùng. Lọc theo đường dẫn → "Gán nhóm cho mọi ảnh đang hiện" để phân loại hàng loạt.

## File gốc (PSD / AI / Spine…)
Chọn asset → **📎 Đính kèm file gốc** (chọn được nhiều file, hoặc đính cho nhiều asset cùng lúc). File được copy vào `library/sources/`. Người sau mở asset → bấm ⬇ để tải file gốc về sửa. Asset có file gốc hiện biểu tượng 📎.

**Ghép hàng loạt:** nút 📎 trên thanh trên cùng (bấm = chọn thư mục chứa PSD/AI/KRA/FIG…, Shift+bấm = chọn file). Mỗi file gốc được ghép vào các asset có tên giống (vd. `UI_cau_nguyen.psd` ↔ `popup_cau_nguyen`); có thể đổi sang "Theo từ khóa" hoặc "Asset đang lọc". Ô lọc **File gốc** cạnh Zoom có mục *Chưa có file gốc* để cả team biết còn thiếu gì.

**Thư mục `library/PSD` = hộp thư file gốc:** bỏ PSD/AI… vào đó (có thể chia thư mục con). Mỗi lần mở tool hoặc bấm ⟳, tool đối chiếu tên với asset và hiện thanh "Thư mục PSD có N file gốc chưa ghép" → **Xem & ghép** để duyệt rồi xác nhận. File được giữ nguyên tại chỗ (chỉ ghi đường dẫn, không copy thêm). File tên quá chung (vd. `icon.psd` khớp cả nghìn icon) sẽ không tự ghép, bạn chọn "Theo từ khóa" hoặc lọc asset trước rồi chọn "Asset đang lọc".

**Nhập cả một event có sẵn PNG + file fake + PSD:**
```powershell
powershell -ExecutionPolicy Bypass -File tools\import-event.ps1 -Source E:\ICA_GAME\TUONG_THAN -Author <tên bạn>   # thêm -DryRun để xem trước
```
Ảnh trong `Art` thành asset (tag theo tên event), ảnh trong `File_fake` vào nhóm *Màn hình mẫu*, PSD copy vào `library/sources/` và ghép theo tên.

## Bản exe (1 file)
`dist\AssetLibrary.exe` chạy độc lập, đã nhúng sẵn tool: bấm đúp là mở, nằm ở khay hệ thống (chuột phải → Thoát). Sửa `app\index.html` xong thì build lại: `powershell -ExecutionPolicy Bypass -File tools\build-exe.ps1` (dùng csc.exe có sẵn của Windows, không cần cài thêm). Exe dùng cổng 8765 như `Mo-Tool.bat`; nếu bản cũ (`Mo-Tool.bat`) đang chạy thì chạy `Tat-Server.bat` trước, nếu không exe sẽ mở lại trang của server cũ.

## Hoàn tác và thùng rác
- **↶ Hoàn tác** (góc dưới bên phải, hoặc **Ctrl+Z**; thanh thông báo cũng có nút Hoàn tác trong 9 giây): quay lại chuyển nhóm, đổi tên, sửa tag, xóa (kể cả thao tác hàng loạt và "chuyển thêm asset cùng kiểu"). Nhớ tối đa 20 thao tác gần nhất trong phiên làm việc.
- **🗑 Thùng rác** (cuối cột Nhóm): xem asset đã xóa kèm người xóa, số ngày đã qua và số ngày còn lại; chọn rồi **Khôi phục** về nhóm cũ, hoặc **Xóa vĩnh viễn**.
- **Tự dọn:** mục ở thùng rác quá **30 ngày** sẽ bị xóa vĩnh viễn (cùng thumbnail và lịch sử phiên bản) khi ai đó mở tool hoặc mở thùng rác.

## Thay asset bằng phiên bản mới
Chọn asset → **⟳ Thay bản mới** (hoặc kéo ảnh mới thả lên ô xem trước của asset đó). Tên, nhóm, tag, file gốc giữ nguyên; ảnh cũ được lưu vào `library/_history/<id>/v1.png…`. Mục **Phiên bản** trong panel chi tiết cho tải về hoặc **↩ khôi phục** bất kỳ bản nào. Nếu ảnh mới lệch tỷ lệ/kích thước nhiều, tool hỏi lại trước khi thay.
Kéo-thả ảnh vào chỗ khác (không phải ô xem trước) thì **không tự đè gì cả**: tool mở màn hình Import; ảnh trùng tên một asset có sẵn sẽ có ô "⟳ Thay asset cùng tên" (mặc định không tick) và nút "Thay hết … asset trùng tên".

## Cắt asset từ project Godot (không cần mở game)
```powershell
powershell -ExecutionPolicy Bypass -File tools\extract-godot-assets.ps1 -Project <thư mục project> -Author <tên bạn>
# chỉ đếm, không ghi:   thêm -DryRun
```
Script đọc các file `.tres` (AtlasTexture) để cắt đúng vùng + đúng tên sprite, copy ảnh lẻ (bỏ qua thư mục `spine`, `bug`, `tests`, `docs`, `ios`), phân loại, bỏ ảnh trùng và tạo thumbnail. Chạy lại được (chỉ thêm cái mới, không ghi đè).

## Cấu trúc thư viện
```
library/assets/<nhóm>/<tên>.png        ảnh
library/assets/<nhóm>/<tên>.png.json   thông tin (tag, người thêm, nguồn, file gốc…)
library/_thumbs/   thumbnail           library/sources/   file gốc đính kèm
library/_trash/    asset đã xóa
```
Mỗi asset có file thông tin riêng nên nhiều người thêm cùng lúc không đè dữ liệu nhau. Bấm **⟳ Làm mới** để thấy asset người khác vừa thêm hoặc xóa (Shift+click = quét lại toàn bộ, cả chỉnh sửa tag của người khác). Mỗi máy giữ cache riêng để mở nhanh.

## Lưu ý
- Dùng Edge hoặc Chrome (cần File System Access API).
- Phân loại tự động dựa trên tên file/thư mục nên có thể sai; đổi nhóm hàng loạt trong tool.
- Dùng chung qua ổ mạng/Google Drive: sẽ làm sau khi tool ổn định (xem ghi chú Mirror files, thumbnail do script tạo sẵn).

## Bản test giống bản deploy (`Ban-Test.bat`)
Chạy đúng máy chủ (`server\server.js`, Node.js) và đúng `app\index.html` như bản trên link, nhưng dữ liệu là thư mục mẫu riêng `test_data` (mỗi nhóm ~25 asset lấy ngẫu nhiên từ thư viện thật, chỉ đọc). Sửa/xóa thoải mái, không ảnh hưởng thư viện thật và bản trên link.
- Mở: bấm đúp `Ban-Test.bat` → http://localhost:8810/ (cần Node.js). `Ban-Test.bat -Reset` để tạo lại dữ liệu mẫu.
- Sửa tool: sửa `app\index.html`, tải lại trang là thấy ngay. Hài lòng thì mới deploy lên link.

## Mới
- **Gộp file giống nhau**: lưới chỉ hiện 1 đại diện (dấu ×N), cột phải liệt kê các file tương tự; hộp "Gộp file giống nhau" bật/tắt. Không xóa gì.
- **Rê chuột để chọn liên tục**: giữ chuột trên 1 ảnh rồi rê (ngang, dọc, chéo) để chọn các ảnh đi qua; Ctrl + rê = thêm vào vùng đã chọn; rê sát mép trên/dưới thì lưới tự cuộn. Dùng được cả trong Thùng rác.
- `tools\cleanup-frames.ps1`: đưa frame animation / mảnh Spine vào thùng rác (mặc định chỉ xem trước; `-Apply` thực hiện, `-Undo <csv>` hoàn tác).
- **Phím tắt xem nhanh**: Space phóng to ảnh đang chọn (← → chuyển ảnh, Space/Esc đóng); chọn 2–4 ảnh rồi Space hoặc nút "So sánh" để xem cạnh nhau; `?` hoặc nút ? mở bảng hướng dẫn.
- **Kéo ảnh ra ngoài**: giữ Alt + kéo ảnh (ô lưới hoặc ảnh xem trước bên phải) thả vào Photoshop / Godot / thư mục (Chrome, Edge).
- **Tìm kiếm**: gợi ý khi gõ (tag, từ khóa, nhóm), nhớ 8 tìm kiếm gần đây, lọc "do tôi thêm" / "mới 7 ngày".
- **Họa sĩ (ai vẽ asset nào)**: mỗi asset ghi họa sĩ vẽ; cột trái có mục 🎨 Họa sĩ (bấm tên để lọc, ✎ để đổi tên/màu/gộp/xóa). Ai cũng tự thêm họa sĩ được (lưu ở `members.json` trên kho). Bấm 👤 để chọn "bạn là ai". Ảnh cũ lấy tên người thêm; ảnh chưa rõ nằm ở "Chưa rõ". Đặt họa sĩ cho 1 hoặc nhiều ảnh ở cột phải, hoặc chọn người vẽ ngay khi thêm ảnh.
- **Màn hình lỗi kho chung**: nếu link không vào được kho (hết phiên đăng nhập / máy chủ khởi động lại) tool báo rõ và có nút "Tải lại" thay vì hiện màn chọn thư mục.
- **Deploy lên link** (asset-ica.zingplay.dev): trong `dist\deploy` chạy `zdeploy.cmd app deploy -a Vw16x57GRF6lh53nrLjqj --local --dockerfile Dockerfile --build-type dockerfile -y` (đã `zdeploy login`). Sau deploy kiểm tra quyền truy cập vẫn là `zps` và ổ `/data` còn gắn.
- **Ghi chú**: kho GitHub chỉ chứa code (`library`, `test_data` không đưa lên vì nặng và là ảnh nội bộ).
