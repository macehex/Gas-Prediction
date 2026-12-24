#import "@preview/ilm:3.1.0": *
#import "cover.typ": cover

#set text(lang: "vi")

#let title = [PHÂN TÍCH THỊ TRƯỜNG VÀ DỰ BÁO GIÁ KHÍ ĐỐT TỰ NHIÊN]
#let date = datetime(year: 2026, month: 12, day: 22)

#let members = (
  (name: "Lê Ngọc Mai", id: "20236043"),
  (name: "Lê Hoàng Phương Linh", id: "20236037"),
  (name: "Lê Hoàng Ánh Nguyệt", id: "20236050"),
  (name: "Hoàng Khánh Trình", id: "20236056"),
)

#show: ilm.with(
  title: title,
  authors: members.map(m => m.name),
  date: date,
)

// Bảng biểu khoa học gọn cho các bảng kết quả chuyên sâu
#let acad-table(columns: auto, align: auto, ..args) = {
  set text(font: "New Computer Modern", size: 9.5pt)
  set par(leading: 0.65em, justify: false)
  show raw: set text(font: "DejaVu Sans Mono", size: 7.5pt)
  table(
    columns: columns,
    align: align,
    inset: (x: 5.5pt, y: 5.0pt),
    stroke: (x, y) => (
      top: if y == 0 { 1.15pt + rgb("#1E3A5F") } else if y == 1 { 0.75pt + rgb("#1E3A5F") } else { 0.35pt + rgb("#CBD5E1") },
      bottom: 0.85pt + rgb("#1E3A5F"),
      left: none,
      right: none,
    ),
    fill: (_, y) => if y == 0 { rgb("#E8EEF7") } else if calc.odd(y) { none } else { rgb("#F8FAFC") },
    ..args,
  )
}

#let compact-table(columns: auto, align: auto, ..args) = {
  set text(font: "New Computer Modern", size: 8.6pt)
  set par(leading: 0.58em, justify: false)
  show raw: set text(font: "DejaVu Sans Mono", size: 7.0pt)
  table(
    columns: columns,
    align: align,
    inset: (x: 4.2pt, y: 4.0pt),
    stroke: (x, y) => (
      top: if y == 0 { 1.15pt + rgb("#1E3A5F") } else if y == 1 { 0.75pt + rgb("#1E3A5F") } else { 0.3pt + rgb("#CBD5E1") },
      bottom: 0.8pt + rgb("#1E3A5F"),
      left: none,
      right: none,
    ),
    fill: (_, y) => if y == 0 { rgb("#E8EEF7") } else if calc.odd(y) { none } else { rgb("#F8FAFC") },
    ..args,
  )
}

// Cover page (original report)
#page(header: none, footer: none)[
  #cover(
    university: [HANOI UNIVERSITY OF SCIENCE AND TECHNOLOGY],
    school: [SCHOOL OF INFORMATION AND COMMUNICATION TECHNOLOGY],
    logo: image("logo.png", width: 2.4cm),
    report-type: [FINAL PROJECT REPORT],
    course: [Introduction To Data Science (IT4930)],
    title: title,
    instructor: [PhD. Đàm Quang Tuấn],
    group: 12,
    members: members,
    city: [Hanoi],
    date: date,
  )
]

// Table of contents
#outline()

= Giới thiệu

Giá khí đốt tự nhiên có thể tăng đột ngột, ảnh hưởng đến hóa đơn năng lượng, lạm phát và đầu tư. Chúng em nghiên cứu giá giao ngay Henry Hub, giá chuẩn của Mỹ. Câu hỏi đặt ra là yếu tố nào tác động đến giá này, và liệu có thể dự báo tháng tiếp theo tốt hơn giả định giá không đổi hay không.

== Mục tiêu

- Thu thập dữ liệu khí đốt, dầu, kinh tế, thời tiết và chứng khoán từ các nguồn công khai không cần khóa API.
- Làm sạch dữ liệu theo kiểm toán tường minh và ghi lại những gì đã loại bỏ.
- Khám phá các quy luật, mùa vụ, tương quan và mối liên hệ giữa các chuỗi.
- Kiểm tra dự báo so với mốc "giá không đổi" và hợp đồng tương lai `NG=F`.
- Trình bày kết quả trên bảng điều khiển tương tác.

== Phân công công việc

#figure(
  caption: [Phân công công việc],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header(
      [*Thành viên*],
      [*Công việc*],
    ),
    [Lê Ngọc Mai],
    [Làm sạch dữ liệu, đối chiếu nguồn, bảng theo tháng, kiểm thử, báo cáo],
    [Lê Hoàng Phương Linh],
    [Khám phá dữ liệu, bảng điều khiển Streamlit và biên tập báo cáo],
    [Lê Hoàng Ánh Nguyệt],
    [Thu thập dữ liệu đa nguồn, đối chiếu nguồn và báo cáo],
    [Hoàng Khánh Trình],
    [Đặc trưng, mô hình đa trường phái và kiểm định cuốn chiếu],
  ),
)

= Kiến trúc hệ thống

#figure(
  align(center)[
    #image("data_system.svg", width: 80%)
  ],
  caption: [Kiến trúc tổng thể của hệ thống thu thập, làm sạch, khám phá và mô hình hóa dữ liệu],
)

- Lưu trữ theo tầng: `data/raw/` là bản chụp không chỉnh sửa; `data/processed/` chứa bảng theo ngày và theo tháng đã làm sạch; `reports/` chứa hình và bảng kết quả.
- Lớp đặc trưng dùng chung: cả EDA và mô hình đều dùng `src/features.py`, nên các phép biến đổi giống nhau.
- Làm sạch theo luật: mỗi dòng thô đều được gán trạng thái, nên có thể kiểm tra lại thay vì xóa ngầm.
- Dữ liệu tháng đúng thời điểm: CPI và thất nghiệp lùi một tháng, GDP lùi ba tháng theo độ trễ công bố.
- Đánh giá: kiểm định cuốn chiếu so với mốc giá không đổi và hợp đồng tương lai `NG=F`, kèm khoảng tin cậy bootstrap theo khối và hiệu chỉnh đa kiểm định Holm–Bonferroni.

Quy trình là một chuỗi script một chiều. Mỗi bước chỉ đọc những gì bước trước đã lưu, nên có thể chạy lại riêng từng bước:

$ "collect" arrow.r "clean" arrow.r "eda" arrow.r "model" arrow.r {"deep_analysis", "extra_figures"} arrow.r "app" $

Kiến trúc bốn tầng, sơ đồ phụ thuộc mô-đun và quy trình kiểm toán dữ liệu được tóm tắt trong các phần kết quả và phụ lục.

= Thu thập dữ liệu

== Dữ liệu đầu vào thô

Ba nguồn công khai không yêu cầu khóa API (FRED, Yahoo Finance và NOAA NCEI) với tổng cộng 30 chuỗi, 370.660 dòng thô trên bốn tần suất ngày, tuần, tháng và quý. Mỗi chuỗi giữ nguyên tần suất gốc.

#figure(
  caption: [Các chuỗi từ FRED (18 chuỗi)],
  table(
    columns: (auto, 1fr, auto),
    align: left,
    table.header[*Nhóm*][*Chuỗi (mã FRED)*][*Tần suất*],
    [Năng lượng], [Khí Henry Hub giao ngay (`DHHNGSP`), khí Henry Hub tham chiếu tháng (`MHHNGSP`), dầu WTI (`DCOILWTICO`), dầu Brent (`DCOILBRENTEU`), giá xăng (`GASREGW`), giá khí châu Âu (`PNGASEUUSDM`), phân phối khí công nghiệp (`IPG2212S`)], [Ngày / tuần / tháng],
    [Lãi suất], [Lãi suất quỹ liên bang (`DFF`), lãi suất cơ bản (`DPRIME`), lợi suất trái phiếu 1 và 10 năm (`DGS1`, `DGS10`), lạm phát kỳ vọng 5 và 10 năm (`T5YIE`, `T10YIE`)], [Ngày],
    [Thị trường & vĩ mô], [Chỉ số VIX (`VIXCLS`), chỉ số USD thương mại (`DTWEXBGS`), CPI (`CPIAUCSL`), thất nghiệp (`UNRATE`), GDP danh nghĩa (`GDP`)], [Ngày / tháng / quý],
  ),
)

#figure(
  caption: [Các chuỗi từ Yahoo Finance (9 chuỗi) và NOAA NCEI (3 chuỗi)],
  table(
    columns: (auto, 1fr, auto),
    align: left,
    table.header[*Nhóm*][*Chuỗi (mã)*][*Tần suất*],
    [Chứng khoán Mỹ], [Dow Jones (`^DJI`), Nasdaq (`^IXIC`), S&P 500 (`^GSPC`)], [Ngày],
    [Chứng khoán quốc tế], [FTSE 100 (`^FTSE`), DAX (`^GDAXI`), Nikkei 225 (`^N225`)], [Ngày],
    [Biến động & năng lượng], [VIX (`^VIX`), hợp đồng tương lai dầu WTI (`CL=F`), khí tự nhiên (`NG=F`)], [Ngày],
    [Thời tiết Hoa Kỳ], [Chỉ số ngày độ sưởi ấm (`us_hdd`), ngày độ làm mát (`us_cdd`), nhiệt độ trung bình (`us_tavg`)], [Tháng, từ 1990],
  ),
)

== Cách thu thập

`src/collect.py` tải 18 chuỗi FRED, 9 mã Yahoo Finance và 3 chuỗi NOAA NCEI vào `data/raw/`, tổng cộng 30 chuỗi và 370.660 dòng thô. Giá trị được lưu đúng như khi tải về, kèm thời điểm tải và chữ ký kiểm tra toàn vẹn `SHA-256` trong `data/raw/manifest.json`. Việc làm sạch thực hiện sau. Dữ liệu EIA là nguồn tùy chọn cần khóa API nên không được sử dụng trong kết quả chính.

Các chuỗi FRED được yêu cầu lần lượt dưới dạng CSV và đọc dưới dạng văn bản, nên tệp thô giữ đúng nội dung nguồn gửi về. Chín mã Yahoo được tải cùng lúc và chuyển về cùng năm cột: `source`, `series_id`, `series`, `date` và `value`. Nếu một mã không trả về dữ liệu, chương trình dừng lại thay vì để lại lỗ hổng âm thầm. Trình tải NOAA chuyển trục `YYYYMM` thành ngày đầu tháng và bỏ qua dòng chú thích; trình tải EIA tùy chọn lấy kết quả theo từng trang 5.000 dòng và không bao giờ in URL yêu cầu, vì URL chứa khóa API.

= Làm sạch và xử lý dữ liệu

#figure(
  caption: [Ví dụ quy trình dữ liệu với 5 dòng],
  image("pipeline_example.png"),
)

Quy trình gồm 6 bước: từ thu thập dữ liệu thô, gán nhãn từng dòng, đến vector hóa dữ liệu và cuối cùng là dự báo tháng tiếp theo.

== Kiểm tra chất lượng dữ liệu

Mỗi dòng nhận một nhãn. Nếu nhiều luật cùng khớp, luật nằm thấp hơn trong bảng được ưu tiên.

#figure(
  caption: [Nhãn của dòng dữ liệu],
  table(
    columns: 2,
    align: left,
    table.header[*Luật*][*Nhãn*],
    [Không phát hiện vấn đề], [`kept`],
    [Bằng 0 hoặc âm ở nơi không thể như vậy], [`impossible_price`],
    [Ngày đã xuất hiện], [`duplicate`],
    [Giá trị không phải là số], [`not_a_number`],
    [Giá trị trống hoặc "."], [`empty_holiday_or_missing`],
    [Ngày nằm trước giá trị đầu tiên hoặc sau giá trị cuối cùng], [`outside_series_range`],
    [Không đọc được ngày], [`bad_date`],
  ),
)

Nhãn được gán theo từng chuỗi. Mọi dòng bắt đầu với nhãn `kept`, sau đó từng luật lần lượt ghi đè, nên luật áp dụng sau có quyền ưu tiên. Khoảng ngày hợp lệ được xác định trước, giúp tách phần đệm lịch khỏi lỗ hổng thật. Bảng kiểm tra ghi lại số dòng của mỗi chuỗi, ngày đầu và ngày cuối, khoảng cách ngày thường gặp và dài nhất, giá trị nhỏ nhất và lớn nhất.

== Luật làm sạch và dòng bị loại

Tệp thô không bao giờ bị chỉnh sửa. Chỉ các dòng `kept` được đi tiếp. Giá dầu WTI âm (tháng 4/2020) là có thật, nên được giữ lại.

== Biến động cực đoan và đối chiếu nguồn

Các biến động giá ngày lớn bất thường được gắn cờ. Chúng được giữ lại, không bị xóa.

Khi hai nguồn cung cấp giá tương tự, so sánh trên những ngày cả hai cùng có.

Gọi $r_t = P_t / P_(t-1) - 1$ là thay đổi trong ngày và $m_(t-1)$ là trung vị của $|r|$ trên 250 quan sát trước đó (tối thiểu 60). Một biến động bị gắn cờ khi thỏa mãn cả hai điều kiện:

$ |r_t| > 0.08 quad "và" quad |r_t| / m_(t-1) > 10 $

Trung vị được lùi một ngày, nên một đỉnh đột biến không thể tự nâng ngưỡng của chính nó, và trung vị cũng ít bị các đỉnh trước đó ảnh hưởng hơn độ lệch chuẩn.

Với mỗi cặp đối chiếu, tính chênh lệch tương đối $d_t = 100 |a_t - b_t| \/ |b_t|$ trên các ngày chung, rồi báo cáo trung vị, bách phân vị 99, số ngày chênh trên 10% và hệ số tương quan Pearson.

== Tổng hợp theo ngày và theo tháng

Bảng theo ngày có mỗi chuỗi một cột. Bảng theo tháng lấy giá trị cuối cùng của mỗi tháng, thêm giá khí trung bình và độ biến động của thay đổi giá khí hằng ngày. Tháng chưa kết thúc bị loại.

== Độ trễ công bố và dữ liệu đúng thời điểm

Dữ liệu kinh tế được công bố muộn. Lùi CPI và thất nghiệp một tháng, GDP ba tháng, để dự báo chỉ dùng những con số đã được công bố. Các khoảng trống ngắn được điền bằng giá trị gần nhất.

== Tạo đặc trưng và đánh giá nhóm đặc trưng

Giá được đổi thành lợi suất logarit hoặc phần trăm thay đổi, lãi suất được đổi thành hiệu số. 41 đặc trưng nhân quả chia thành năm nhóm nghiệp vụ: động lượng và mùa vụ khí đốt (11), đường cong kỳ hạn (4), cơ bản và thời tiết (6), liên thị trường dầu thô (6) và vĩ mô – tài chính (14). Bảy tổ hợp loại trừ được thử để xem mỗi nhóm đóng góp gì.

#figure(
  caption: [41 đặc trưng của mô hình],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Nhóm*][*Đặc trưng tại cuối tháng $t$*],
    [Khí đốt (11)], [Lợi suất logarit 1, 2, 3, 6 và 12 tháng; độ lệch so với MA6/MA12; độ biến động thực hiện 1 và 3 tháng; mã hóa chu kỳ tháng bằng sin và cos; cú sốc ngày lớn nhất trong tháng],
    [Đường cong kỳ hạn (4)], [`futures_basis`, thay đổi `basis` 1 tháng, lợi suất hợp đồng tương lai `NG=F` 1 và 3 tháng],
    [Cơ bản & thời tiết (6)], [Bất thường HDD/CDD nhân quả (PIT +1 tháng), nhiệt độ trung bình, lợi suất khí châu Âu (PIT +1 tháng), phân phối và tiêu thụ khí],
    [Dầu thô (6)], [Tỷ số logarit dầu/khí, lợi suất WTI 1 và 3 tháng, lợi suất Brent 1 tháng, chênh lệch WTI–Brent, độ biến động dầu],
    [Vĩ mô & tài chính (14)], [VIX, lợi suất S&P 500, cổ phiếu/ETF năng lượng (`XLE`, `UNG`, `EQT`, `LNG`), chỉ số USD, lãi suất Fed/10 năm, độ dốc đường cong lợi suất, CPI (+1 tháng), thất nghiệp (+1 tháng), GDP (+3 tháng)],
  ),
)

Tháng được mã hóa thành một điểm trên đường tròn, nên tháng 12 và tháng 1 nằm cạnh nhau:

$ s_t = sin((2 pi m_t) / 12), quad c_t = cos((2 pi m_t) / 12) $

Độ biến động là độ lệch chuẩn của thay đổi giá khí hằng ngày trong tháng $t$. Độ trễ công bố được áp dụng trước khi tính bất kỳ thay đổi nào. Khoảng trống ngắn được điền tối đa một tháng với CPI và thất nghiệp, hai tháng với GDP. Các dòng thiếu đặc trưng bị loại, còn lại 249 tháng sử dụng được từ tháng 02/2006 đến tháng 10/2026; tháng 11/2026 được giữ riêng cho dự báo trực tiếp tháng 12/2026. Khung kiểm định cuốn chiếu gồm 179 tháng ngoài mẫu từ tháng 01/2012 đến tháng 11/2026.

// ============================================================================
// PHẦN KẾT QUẢ BỔ SUNG TỪ BÁO CÁO DÀI (CHỌN LỌC NỘI DUNG LIÊN QUAN)
// ============================================================================

= Kết quả

== Kết quả làm sạch và chất lượng dữ liệu

Các dòng duy nhất bị loại là giá trị trống/ngày lễ và dòng nằm ngoài khoảng ngày hiệu lực của chuỗi. Không phát hiện dòng trùng, ngày lỗi hay giá không hợp lệ. Trên toàn bộ 370.660 bản ghi thô, 241.288 dòng (65,10%) được giữ lại, 118.573 dòng (31,99%) nằm ngoài phạm vi hiệu lực và 10.799 dòng (2,91%) là ngày lễ/giá trị trống. Với khí giao ngay, 5.751 giá hằng ngày được giữ lại và 2.059 dòng trống bị loại (tháng 01/1997 đến tháng 12/2026).

#figure(
  caption: [Đối chiếu giữa các nguồn],
  table(
    columns: (1.4fr, 0.8fr, 0.9fr, 1fr, 0.8fr),
    align: (left, right, right, right, right),
    table.header[*Cặp*][*Số ngày chung*][*Chênh lệch trung vị*][*Số ngày chênh trên 10%*][*Tương quan*],
    [Khí giao ngay và tương lai], [5.364], [2,58%], [587], [0,9451],
    [WTI giao ngay và tương lai], [6.230], [0,12%], [10], [0,9995],
    [VIX FRED và VIX Yahoo], [9.311], [0,00%], [1], [0,99999],
    [Trung bình ngày và tham chiếu tháng `MHHNGSP`], [358], [0,11%], [2], [0,9977],
  ),
)

Giá dầu khớp nhau rất sát, VIX gần như trùng khớp tuyệt đối và phép tổng hợp trung bình ngày sang tháng khớp với chuỗi tham chiếu của FRED. Ngược lại, giá khí giao ngay và tương lai chênh nhau thường xuyên hơn nhiều, phản ánh cấu trúc *basis* theo mùa và chính là tín hiệu dự báo mạnh nhất được phân tích ở các mục sau.

== Phân tích khám phá dữ liệu

Giai đoạn EDA (`src/eda.py`) kết hợp 9 biểu đồ vector định chuẩn (`01`–`09`) cùng hệ thống kiểm định giả thuyết kinh tế lượng.

=== Độ phủ dữ liệu, lịch sử giá 29 năm và giải phẫu sự kiện cực đoan

@fig-eda-missing và @fig-eda-prices trình bày mức độ đầy đủ dữ liệu theo từng chuỗi và diễn biến lịch sử giá Henry Hub (1997–2026) đối chiếu với dầu thô WTI và khí Châu Âu. Dữ liệu cho thấy thị trường khí đốt Hoa Kỳ trải qua bốn kỷ nguyên cấu trúc khác biệt rõ rệt: (1) kỷ nguyên khan hiếm trước đá phiến (2000–2008) với đỉnh trên 13–18 USD/MMBtu do bão Katrina/Rita và siêu chu kỳ hàng hóa; (2) kỷ nguyên bùng nổ khí đá phiến (2009–2019) kéo giá ổn định quanh 2–4 USD/MMBtu; (3) kỷ nguyên đại dịch COVID-19 (2020) làm sụp đổ cầu năng lượng và đẩy WTI xuống mức âm lịch sử; và (4) kỷ nguyên liên kết LNG toàn cầu và biến động cực đoan (2021–2026) với bão băng Uri (23,86 USD/MMBtu), khủng hoảng năng lượng Nga–Ukraina (khí Châu Âu TTF vượt 70 USD/MMBtu, Henry Hub chạm 9,85 USD/MMBtu), đợt rét Bắc Cực 01/2024 (+319% một phiên lên 13,20 USD/MMBtu) và đỉnh lịch sử mới ngày 01/2026 ở mức 30,72 USD/MMBtu.

#figure(
  image("figures/01_missing_by_series.svg", width: 92%),
  caption: [Tỷ lệ bản ghi hợp lệ và dữ liệu khuyết/ngày lễ trên toàn bộ các chuỗi sau kiểm toán.],
) <fig-eda-missing>

#figure(
  image("figures/02_prices.svg", width: 96%),
  caption: [Lịch sử giá giao ngay Henry Hub (1997–2026) chú thích các cú sốc lịch sử và tương quan với dầu thô WTI, khí Châu Âu.],
) <fig-eda-prices>

@tbl-events ghi nhận chín sự kiện cú sốc tiêu biểu từ `event_study.csv`, khẳng định rằng biến động giá ngày có thể vượt xa biến động đóng cửa cuối tháng do hiện tượng đảo chiều nhanh trong cùng tháng.

#figure(
  caption: [Chín sự kiện cú sốc lịch sử tiêu biểu trên thị trường khí đốt Henry Hub (1997–2026).],
  compact-table(
    columns: (11%, 28%, 12%, 13%, 13%, 23%),
    align: (center, left, right, right, right, left),
    [*Tháng*], [*Sự kiện lịch sử*], [*Đỉnh ngày (USD)*], [*Biến động ngày max*], [*Thay đổi EOM tháng*], [*Động lực chính*],
    [02/2003], [Rét đậm Bắc Cực vùng Đông Bắc], [18,48], [+96,4%], [+65,0%], [Lạnh cực đoan + tồn kho thấp],
    [09/2005], [Siêu bão Katrina & Rita], [14,84], [+18,9%], [+49,0%], [Đóng cửa khai thác Vịnh Mexico],
    [06/2008], [Đỉnh siêu chu kỳ hàng hóa 2008], [13,19], [+4,0%], [+15,4%], [Dầu WTI đạt 145 USD/thùng],
    [02/2014], [Xoáy cực mùa đông 2014], [8,15], [+40,5%], [-4,8%], [Rút kiệt kho ngầm Hoa Kỳ],
    [04/2020], [Sụp đổ dầu thô COVID-19], [1,92], [+11,6%], [-4,7%], [WTI âm -36,98 USD/thùng],
    [02/2021], [Bão băng Winter Storm Uri (Texas)], [23,86], [+110,8%], [-0,7%], [Đóng băng giếng + sập lưới điện],
    [08/2022], [Khủng hoảng năng lượng Nga–Ukraina], [9,85], [+8,5%], [+7,2%], [Khí EU đạt 70 USD; cầu LNG],
    [01/2024], [Đợt rét đậm Bắc Cực 01/2024], [13,20], [+319,0%], [-15,1%], [Tăng +319% rồi giảm -75%],
    [01/2026], [Cú sốc băng giá cực đoan 01/2026], [30,72], [+264,8%], [+79,5%], [Đỉnh lịch sử Henry Hub],
  ),
) <tbl-events>

=== Chênh lệch giao ngay–tương lai, đuôi siêu dày và nghịch lý mùa vụ

@fig-eda-basis và @fig-eda-dist làm sáng tỏ hai cơ chế toán học quan trọng định hình thiết kế mô hình:
+ *Phân phối đuôi siêu dày và lợi ích của biến đổi logarit:* lợi suất phần trăm ngày có độ lệch $+14,44$ và độ nhọn dư cực đoan $454,67$ (biên độ từ $-75,4\%$ đến $+319,0\%$). Chuyển sang lợi suất logarit giảm độ lệch xuống $+1,01$ và độ nhọn dư xuống $90,33$; ở tần suất tháng, độ lệch chuẩn lợi suất logarit EOM là $18,60\%$ so với $16,10\%$ của chuỗi trung bình tháng, nhưng cả hai đều có cụm biến động rất mạnh (ARCH-LM $p = 1,95 times 10^(-267)$ ở tần suất ngày và $p = 2,7 times 10^(-6)$ ở tần suất tháng). Đây là căn cứ trực tiếp giải thích vì sao cần dùng hàm mất mát Huber, mô hình GARCH(1,1)-t và hiệu chuẩn phi tham số CQR.
+ *Nghịch lý mùa vụ (@fig-eda-seas và @fig-eda-vol):* kiểm định phi tham số Kruskal–Wallis trên 12 tháng lịch cho thấy *mùa vụ lợi suất trung bình chỉ ở mức cận biên* ($H = 17,90, p = 0,0839$; kiểm định Mann–Whitney giữa mùa rút kho và bơm kho $p = 0,0719$). Trái lại, *mùa vụ độ biến động lại cực kỳ có ý nghĩa thống kê* (Kruskal–Wallis $H = 44,52, p = 5,89 times 10^(-6)$): độ biến động trung vị mùa rút kho (11–03) đạt $4,74\%$/ngày, cao hơn $+23,1\%$ so với mùa bơm kho ($3,85\%$/ngày, Mann–Whitney $p = 1,05 times 10^(-6)$). Nói cách khác, thời điểm trong năm không đủ sức dự báo *hướng* giá một cách đơn giản, nhưng dự báo cực tốt *biên độ rủi ro*.

#figure(
  image("figures/03_gas_spot_vs_futures.svg", width: 92%),
  caption: [Diễn biến giá giao ngay Henry Hub so với hợp đồng tương lai NYMEX (`NG=F`) và chênh lệch logarit `futures_basis`.],
) <fig-eda-basis>

#figure(
  image("figures/04_distributions.svg", width: 94%),
  caption: [Phân phối thực nghiệm, biểu đồ QQ-plot và đặc tính đuôi dày của lợi suất khí đốt theo ngày và theo tháng.],
) <fig-eda-dist>

#figure(
  image("figures/05_seasonality.svg", width: 94%),
  caption: [Phân tích mùa vụ theo 12 tháng lịch: lợi suất trung bình (mùa vụ yếu) so với độ biến động (mùa vụ rất mạnh).],
) <fig-eda-seas>

#figure(
  image("figures/06_volatility.svg", width: 94%),
  caption: [Hiện tượng cụm biến động thực hiện 90 ngày và phân tách chế độ bình ổn so với chế độ khủng hoảng.],
) <fig-eda-vol>

=== Tính dừng, tương quan trễ, đa cộng tuyến và kiểm định nhân quả Granger

Để bảo đảm tính hợp lệ kinh tế lượng của toàn bộ các mô hình hồi quy và SARIMAX, nhóm thực hiện đồng bộ ba bộ kiểm định trên `reports/tables/stationarity_tests.csv`, `granger_causality.csv` và `vif_table.csv` (@tbl-econ và @fig-eda-corr, @fig-eda-lags, @fig-eda-roll):

- *Kiểm định tính dừng kép (ADF và KPSS):* mức giá EOM gốc không dừng (ADF $p = 0,087$ không bác bỏ nghiệm đơn vị; KPSS $p = 0,035$ bác bỏ tính dừng). Ngược lại, lợi suất logarit EOM, lợi suất logarit trung bình tháng, `futures_basis`, lợi suất dầu WTI và dị thường `hdd_anomaly` đều dừng rõ rệt trên cả hai kiểm định (ADF $p < 0,001$ và KPSS $p = 0,100$).
- *Kiểm định nhân quả Granger @granger1969 sau hiệu chỉnh Holm–Bonferroni:* trên mục tiêu EOM, `futures_basis` là biến dẫn trước vượt trội duy nhất có ý nghĩa áp đảo ($r = +0,43$ tại độ trễ 1 tháng, $p_("Holm") = 4,75 times 10^(-13)$). Trên mục tiêu trung bình tháng, cả lợi suất hợp đồng tương lai `gas_fut_logret_1m` ($p_("Holm") = 2,87 times 10^(-28)$) lẫn tỷ số dầu/khí `oil_gas_log_ratio` ($p_("Holm") = 3,00 times 10^(-8)$) đều mang quan hệ nhân quả Granger rất mạnh.
- *Đa cộng tuyến (VIF) và tương quan trượt:* cặp dầu thô WTI (`VIF = 6,12`), Brent (`VIF = 5,78`) và chứng khoán S&P 500 (`VIF = 4,77`) có mức cộng tuyến trung bình – cao, trong khi `futures_basis` (`VIF = 1,13`) và `hdd_anomaly` (`VIF = 1,05`) gần như trực giao. Hơn nữa, tương quan trượt 36 tháng giữa khí đốt và dầu WTI (@fig-eda-roll) dao động mạnh từ $+0,5$ giai đoạn trước 2009 xuống gần $0$ thời kỳ đá phiến và tăng trở lại trong khủng hoảng LNG 2022 — giải thích vì sao các mô hình điều chuẩn (`ElasticNet`, `Huber`) vượt trội hơn hồi quy tuyến tính không điều chuẩn.

#figure(
  caption: [Tổng hợp kiểm định kinh tế lượng: tính dừng (ADF/KPSS), nhân quả Granger (Holm) và đa cộng tuyến (VIF).],
  acad-table(
    columns: (28%, 14%, 14%, 22%, 22%),
    align: (left, center, center, center, left),
    [*Biến / Chuỗi kiểm định*], [*ADF $p$*], [*KPSS $p$*], [*Granger $p_("Holm")$ / VIF*], [*Kết luận kinh tế lượng*],
    [Mức giá Henry Hub (EOM)], [0,087], [0,035], [—], [Không dừng (cần sai phân log)],
    [Lợi suất log EOM (`target`)], [$< 0,001$], [0,100], [—], [Dừng rõ rệt (phù hợp mô hình)],
    [Lợi suất log Trung bình tháng], [$< 0,001$], [0,100], [—], [Dừng rõ rệt],
    [`futures_basis` $arrow.r$ EOM], [$< 0,001$], [0,100], [$p = 4,75 times 10^(-13)$; VIF = 1,13], [Nhân quả áp đảo, gần trực giao],
    [`gas_fut_logret_1m` $arrow.r$ Mean], [$< 0,001$], [0,100], [$p = 2,87 times 10^(-28)$], [Tín hiệu dẫn trước cực mạnh],
    [`oil_gas_log_ratio` $arrow.r$ Mean], [0,012], [0,100], [$p = 3,00 times 10^(-8)$], [Cân bằng dài hạn dầu – khí],
    [Dầu WTI / Brent / S&P 500], [$< 0,001$], [0,100], [VIF = 6,12 / 5,78 / 4,77], [Cộng tuyến cao (cần phạt $L_1$/$L_2$)],
    [`hdd_anomaly` (PIT +1m)], [$< 0,001$], [0,100], [VIF = 1,05], [Dừng, độc lập tuyến tính],
  ),
) <tbl-econ>

#figure(
  image("figures/07_correlations.svg", width: 92%),
  caption: [Ma trận tương quan phân kỳ giữa lợi suất khí đốt và các nhóm biến thị trường, thời tiết, vĩ mô.],
) <fig-eda-corr>

#figure(
  image("figures/08_lags.svg", width: 92%),
  caption: [Phân tích tương quan chéo theo độ trễ (lag 1–6 tháng) chứng minh vị thế dẫn trước của `futures_basis`.],
) <fig-eda-lags>

#figure(
  image("figures/09_rolling_correlation.svg", width: 92%),
  caption: [Tương quan trượt 36 tháng giữa khí đốt Henry Hub với dầu thô WTI và chỉ số chứng khoán S&P 500 (đã xử lý đứt quãng).],
) <fig-eda-roll>

== Mô hình

Dự báo lợi suất logarit tháng kế tiếp $y_(t+1) = ln(P_(t+1) / P_t)$ rồi quy đổi thành giá:

$ hat(P)_(t+1) = P_t dot exp("clip"(hat(y)_(t+1), -0,75, 0,75)) $

Ngưỡng cắt $[-0,75; 0,75]$ tương ứng biên độ từ $-52,8\%$ đến $+111,7\%$, ngăn ngoại suy nổ hàm mũ mà không làm sai lệch các tháng bình thường. Hai biến mục tiêu song song được đánh giá: giá giao ngay cuối tháng (EOM) và giá trung bình tháng (Monthly Mean).

- *Mốc cơ sở:* `no_change` (giá tháng sau bằng giá hiện tại) và hợp đồng tương lai NYMEX `NG=F`.
- *Thống kê:* `SARIMAX(1,0,0)` với biến ngoại sinh kèm lọc Kalman, và `GARCH(1,1)-t` cho độ biến động.
- *Tuyến tính điều chuẩn:* `ElasticNet`, `Huber` và `Ridge`; `Huber` chống ngoại lai bằng hàm mất mát tăng tuyến tính ở đuôi.
- *Cây quyết định:* `Random Forest`, `LightGBM` và `XGBoost` với độ sâu nông, phạt $L_2$ và hàm mục tiêu Pseudo-Huber.
- *Học sâu:* mạng `GRU` tự cài đặt thuần `NumPy` với lan truyền ngược theo thời gian (BPTT).
- *Kết hợp:* `ensemble_top3` lấy trung bình ba họ mô hình bổ trợ nhau.

Mô hình ElasticNet chuẩn hóa đầu vào trên từng cửa sổ huấn luyện rồi giải:

$ min_(w, b) 1 / (2n) sum_(i=1)^n (y_i - b - w^top x_i)^2 + alpha [ rho norm(w)_1 + (1 - rho) / 2 norm(w)_2^2 ] $

với $alpha$ và $rho$ được khảo sát theo độ nhạy trong phần khảo sát cửa sổ huấn luyện, siêu tham số và sai số theo 12 tháng lịch. Hệ thống cũng hiệu chuẩn khoảng dự báo bằng hồi quy phân vị bảo giác trực tuyến (Online CQR) và kiểm định độ chính xác bằng DM/PT/Holm.

== Kiểm định cuốn chiếu

Với mỗi tháng, mô hình chỉ học từ các tháng trước đó và dự báo tháng tiếp theo. Kiểm định trên 179 tháng ngoài mẫu từ tháng 01/2012 đến tháng 11/2026, bắt đầu bằng cửa sổ huấn luyện tối thiểu 70 tháng (2006–2011) và mở rộng dần từng tháng. Kết quả báo cáo gồm:

- *RMSE và MAE:* độ lớn sai số giá (USD/MMBtu). Càng thấp càng tốt. RMSE phạt các sai số lớn nặng hơn.
- *sMAPE và Hướng:* sai số phần trăm tuyệt đối đối xứng và tỷ lệ đoán đúng tăng hay giảm.
- *Cải thiện:* MAE thấp hơn mốc "không đổi" bao nhiêu, kèm khoảng 95% từ tự lấy mẫu theo khối 6 tháng.
- *Suy luận:* kiểm định Diebold–Mariano hiệu chỉnh Newey–West HAC và mẫu nhỏ HLN, kiểm định định hướng Pesaran–Timmermann, hiệu chỉnh Holm–Bonferroni.

Quy trình cho mỗi mô hình và nhóm đầu vào:

+ Lấy tháng kiểm định tiếp theo $t$.
+ Huấn luyện mô hình, kể cả bước chuẩn hóa, chỉ trên các tháng trước $t$. Kết quả của các tháng này đều đã biết tại thời điểm đó.
+ Dự báo $hat(r)_(t+1)$ và quy đổi thành giá.
+ Lưu sai số và chuyển sang tháng sau.

Với $e_t = hat(P)_t - P_t$ trên $T$ tháng kiểm định, sai số và mức cải thiện là

$ "RMSE" = sqrt(1 / T sum_t e_t^2), quad "MAE" = 1 / T sum_t |e_t|, quad g_t = |e_t^"base"| - |e_t^"model"| $

Sai số các tháng liền kề có liên quan với nhau, nên không lấy mẫu lại từng tháng riêng lẻ. Mỗi trong 10.000 mẫu bootstrap rút có hoàn lại các khối 6 tháng liên tiếp, rồi lấy trung bình $g_t$. Bách phân vị 2,5 và 97,5 của các trung bình này tạo thành khoảng 95%.

== So sánh toàn diện 11 cấu hình trên kiểm định cuốn chiếu 179 tháng

@tbl-main-bt và @fig-forest trình bày kết quả đối sánh đầy đủ hai mốc cơ sở và chín mô hình đại diện cho bốn trường phái trên toàn bộ 179 tháng kiểm thử ngoài mẫu (01/2012–11/2026) cho biến mục tiêu giá giao ngay cuối tháng (EOM).

#figure(
  caption: [Bảng xếp hạng toàn diện 11 cấu hình trên 179 tháng kiểm định cuốn chiếu (mục tiêu EOM Spot, sắp xếp theo MAE tăng dần).],
  compact-table(
    columns: (17%, 12%, 8%, 8%, 8%, 8%, 16%, 9%, 7%, 7%),
    align: (left, left, right, right, right, right, center, right, right, right),
    [*Mô hình*], [*Trường phái*], [*MAE (USD)*], [*RMSE (USD)*], [*sMAPE (%)*], [*Hướng (%)*], [*Cải thiện MAE & CI 95%*], [*DM $p$ (gốc)*], [*DM $p_("Holm")$*], [*PT $p$*],
    [`market_futures`], [Mốc `NG=F`], [*0,4233*], [0,6980], [*11,81*], [57,95], [+0,0371 [0,004; 0,077]], [0,0473], [0,473], [0,0139],
    [`elastic_net`], [Tuyến tính], [0,4351], [0,7047], [12,20], [59,09], [+0,0253 [-0,004; 0,062]], [0,1309], [1,000], [0,0074],
    [`ensemble_top3`], [Kết hợp], [0,4372], [0,6966], [12,29], [57,95], [+0,0231 [-0,003; 0,056]], [0,1278], [1,000], [0,0161],
    [`huber_linear`], [Tuyến tính], [0,4431], [*0,6925*], [12,50], [55,11], [+0,0173 [-0,020; 0,063]], [0,4110], [1,000], [0,0881],
    [`ridge_l2`], [Tuyến tính], [0,4445], [0,6949], [12,52], [55,11], [+0,0158 [-0,017; 0,054]], [0,3791], [1,000], [0,0876],
    [`sarimax_100`], [Thống kê], [0,4468], [0,7047], [12,68], [56,25], [+0,0135 [-0,021; 0,059]], [0,5116], [1,000], [0,0432],
    [`random_forest`], [Cây/GBDT], [0,4471], [0,7160], [12,68], [57,95], [+0,0132 [-0,007; 0,033]], [0,1955], [1,000], [0,0164],
    [`xgboost_huber`], [Cây/GBDT], [0,4483], [0,7393], [12,59], [*60,23*], [+0,0120 [-0,001; 0,024]], [0,0536], [0,482], [*0,0029*],
    [`lightgbm_huber`], [Cây/GBDT], [0,4534], [0,7414], [12,75], [57,95], [+0,0070 [-0,008; 0,020]], [0,3348], [1,000], [0,0167],
    [`no_change`], [Mốc cơ sở], [0,4603], [0,7591], [13,00], [—], [0,0000 (mốc chuẩn)], [1,0000], [—], [—],
    [`numpy_gru`], [Học sâu], [0,4654], [0,7294], [13,17], [53,41], [-0,0051 [-0,037; 0,023]], [0,7367], [1,000], [0,1834],
  ),
) <tbl-main-bt>

#figure(
  image("figures/10_model_forest_plot.svg", width: 92%),
  caption: [Biểu đồ rừng (forest plot) thể hiện mức cải thiện MAE so với `no_change` kèm khoảng tin cậy 95% (Block Bootstrap 6 tháng).],
) <fig-forest>

Phân tích sâu theo từng họ mô hình mang lại bốn nhận định quan trọng:

+ *Nhóm tuyến tính điều chuẩn và kết hợp (`ElasticNet`, `Huber`, `Ridge`, `Ensemble-3`):* chiếm ưu thế tuyệt đối trong nhóm học máy. `ElasticNet` đạt MAE tốt nhất nhóm học máy (0,4351 USD/MMBtu, cải thiện +5,5% so với `no_change`) cùng tỷ lệ đoán đúng hướng 59,09% ($p = 0,0074$). Đặc biệt, `Huber` đạt *RMSE thấp nhất trong toàn bộ 11 cấu hình* (0,6925 USD/MMBtu, giảm 8,8% so với `no_change` và thấp hơn cả hợp đồng tương lai `NG=F` ở mức 0,6980 USD/MMBtu), trong khi `ensemble_top3` (0,6966 USD/MMBtu) cũng vượt `NG=F` về RMSE nhờ triệt tiêu phương sai sai số ở các tháng cú sốc cực đoan.
+ *Trường phái kinh tế lượng (`SARIMAX(1,0,0)`):* dù chỉ sử dụng 6 biến gọn nhẹ, `SARIMAX(1,0,0)` đạt MAE 0,4468 USD và RMSE 0,7047 USD. Ước lượng toàn mẫu xác nhận hai tham số có ý nghĩa thống kê rất cao: hệ số chênh lệch `futures_basis` đạt $hat(beta) = +0,0677$ ($z = 7,11, p = 1,16 times 10^(-12)$) và thành phần tự hồi quy bậc một đạt $hat(phi)_1 = -0,2071$ ($z = -2,62, p = 0,0089$), chứng minh bằng phương trình đóng sự tồn tại đồng thời của cơ chế hội tụ kỳ hạn và đảo chiều ngắn hạn.
+ *Trường phái cây quyết định (`XGBoost`, `Random Forest`, `LightGBM`):* có ưu thế vượt trội về *dự báo định hướng* (`XGBoost` đạt 60,23%, $"PT" = 2,75, p = 0,0029$, DM $p = 0,0536$; `LightGBM` trên toàn bộ 41 đặc trưng thậm chí đạt 61,36%, $p = 0,0011$), nhưng kém hơn nhóm tuyến tính ở RMSE (0,739–0,741 USD) do hàm bậc thang của cây quyết định không thể ngoại suy tuyến tính ra ngoài miền giá trị lịch sử khi xảy ra các đỉnh cực đoan mới như năm 2022 và 2026.
+ *Trường phái học sâu (`NumPy GRU`):* với cấu hình mặc định `seq_len = 6`, `GRU` giảm RMSE xuống 0,7294 USD (-3,9% so với `no_change`) nhưng kém hơn nhẹ về MAE (0,4654 USD, -0,0051 USD). Đây là *kết quả âm tính trung thực* phản ánh giới hạn mẫu nhỏ ($N = 249$ tháng, số tham số lớn hơn nhiều so với mô hình tuyến tính thưa); tuy nhiên khảo sát siêu tham số trong phần dưới đây chỉ ra rằng khi mở rộng độ dài chuỗi lên `seq_len = 9` (bao phủ trọn chu kỳ mùa vụ), `GRU` đảo chiều sang cải thiện dương MAE đạt 0,4497 USD/MMBtu.

== Phân tích loại trừ đặc trưng theo 7 tổ hợp nghiệp vụ

@fig-ablation kiểm tra giả thuyết liệu việc bổ sung ngày càng nhiều biến vĩ mô và tài chính có giúp cải thiện dự báo EOM hay không. Kết quả phơi bày một quy luật nhất quán ở cả ba đại diện (`ElasticNet`, `Huber`, `LightGBM`):

+ *Không có đường cong kỳ hạn (`gas_only`, `gas_oil`, `gas_fundamentals`, `gas_macro_fin`):* gần như toàn bộ mô hình đều suy giảm hiệu năng (MAE tăng lên 0,461–0,506 USD/MMBtu). Chẳng hạn, `Huber` dùng `gas_fundamentals` tăng MAE lên 0,5056 USD (kém `no_change` có ý nghĩa thống kê với DM $p_("Holm") = 0,0315$).
+ *Bước nhảy hiệu năng duy nhất đến từ nhóm `futures`:* ngay khi bổ sung 4 đặc trưng đường cong kỳ hạn (`gas_futures`), MAE của `ElasticNet` giảm mạnh từ 0,4663 xuống 0,4354 USD (-6,6%), của `Huber` giảm từ 0,4826 xuống 0,4431 USD (-8,2%) và RMSE giảm từ 0,7535 xuống 0,6925 USD.
+ *Tác dụng chọn lọc đặc trưng của phạt $L_1$:* khi nạp toàn bộ 41 đặc trưng (`all_features`), `Huber` (chỉ có phạt $L_2$) bị suy thoái nặng về MAE (0,4936 USD) do nhiễu chiều cao, trong khi `ElasticNet` nhờ thành phần phạt $L_1$ tự động nén về 0 gần 30 biến nhiễu nên vẫn duy trì MAE tốt nhất ở mức 0,4351 USD.

#figure(
  image("figures/11_feature_ablation.svg", width: 92%),
  caption: [Kết quả phân tích loại trừ đặc trưng trên 7 tổ hợp nghiệp vụ cho `ElasticNet`, `Huber` và `LightGBM-Huber`.],
) <fig-ablation>

== Dự báo xác suất P10–P90 (CQR) và dự báo độ biến động

Trong quản trị rủi ro năng lượng, biết biên độ dao động bất lợi P90 quan trọng ngang bằng dự báo điểm P50. @tbl-prob-vol và @fig-fc-intervals, @fig-regime-vol minh họa hiệu quả nổi trội của hồi quy phân vị bảo giác trực tuyến và mô hình biến động. Gọi $s_j = max (hat(q)_(0,10)(bold(x)_j) - y_j, y_j - hat(q)_(0,90)(bold(x)_j))$ là điểm không tương thích quá khứ; ngưỡng bổ chính $Q_t$ được lấy từ phân vị $(1 - alpha_c)(1 + 1/W)$ của các điểm này, tạo nên dải dự báo hiệu chuẩn $cal(C)_t = [hat(q)_(0,10)(bold(x)_t) - Q_t, space hat(q)_(0,90)(bold(x)_t) + Q_t]$ <eq-cqr-band>.

#figure(
  caption: [Hiệu năng dự báo xác suất P10–P90 (CQR) và dự báo độ biến động tháng kế tiếp trên 179 tháng kiểm thử.],
  acad-table(
    columns: (35%, 13%, 13%, 13%, 13%, 13%),
    align: (left, right, right, right, right, right),
    [*Phương pháp xác suất / Độ biến động*], [*Pinball P10*], [*Pinball P50*], [*Pinball P90*], [*Pinball TB / MAE Vol*], [*Độ phủ 80% / DM $p$*],
    [Gaussian Random Walk (dải 80%)], [0,1111], [0,2302], [0,1257], [0,1557], [74,30%],
    [Quantile LightGBM (thô, chưa hiệu chuẩn)], [0,1141], [0,2276], [0,1208], [0,1542], [66,48%],
    [*Conformalized Quantile LGBM (CQR 80%)*], [*0,1005*], [*0,2276*], [*0,1203*], [*0,1494*], [*78,77%*],
    [Naive Vol Persistence (độ biến động)], [—], [—], [—], [14,99%], [$p = 1,000$],
    [*EWMA Volatility ($lambda = 0,94$)*], [—], [—], [—], [*12,23%*], [$p = 0,0695$],
    [GARCH(1,1)-t (phân phối Student-$t$)], [—], [—], [—], [12,81%], [$p = 0,1279$],
  ),
) <tbl-prob-vol>

- *Hiệu chuẩn bất định CQR:* mô hình `Quantile LightGBM` thô chỉ đạt độ phủ thực nghiệm 66,48% (quá tự tin 13,5 điểm phần trăm do quá khớp mẫu nhỏ, độ rộng dải trung bình chỉ 1,02 USD/MMBtu). Khi áp dụng bổ chính bảo giác trực tuyến $Q_t$ theo @eq-cqr-band, độ phủ thực nghiệm nhảy vọt lên *78,77%* (chỉ lệch 1,2 điểm phần trăm so với mục tiêu lý thuyết 80%, độ rộng trung bình 1,39 USD/MMBtu) đồng thời giảm tổn thất Pinball trung bình xuống mức thấp nhất 0,1494 (đặc biệt cải thiện mạnh ở đuôi dưới P10 từ 0,1141 xuống 0,1005).
- *Dự báo độ biến động:* cả `EWMA` (MAE 12,23%, giảm 18,5% so với mốc giữ nguyên 14,99%, tương quan thực tế $r = 0,268$, DM $p = 0,0695$) và `GARCH(1,1)-t` (MAE 12,81%, giảm 14,6%) đều vượt trội rõ rệt so với dự báo biến động quán tính, xác nhận khả năng dự báo rủi ro mạnh mẽ hơn dự báo mức giá trung bình.

#figure(
  image("figures/12_forecast_and_intervals.svg", width: 96%),
  caption: [Chuỗi dự báo thực tế so với quan sát, dải bất định bảo giác P10–P90 và chênh lệch sai số tuyệt đối tích lũy (2012–2026).],
) <fig-fc-intervals>

== Phân tích đa chế độ, phân rã 15 năm và giải phẫu 10 tháng sai số lớn nhất

Các bảng tổng hợp trung bình trên toàn chu kỳ 15 năm có thể che khuất sự khác biệt lớn giữa giai đoạn bình ổn và thời kỳ khủng hoảng. Đồ án thực hiện phân rã đa tầng theo chế độ thị trường (@fig-regime-vol), theo từng năm riêng lẻ 2012–2026 (@fig-yearly-heat) và giải phẫu chi tiết 10 tháng sai số lớn nhất (@tbl-worst10).

#figure(
  image("figures/13_regime_and_volatility.svg", width: 94%),
  caption: [Phân rã hiệu năng theo chế độ thị trường (bình ổn vs. khủng hoảng, mùa rút vs. bơm kho, tháng cú sốc) và dự báo độ biến động.],
) <fig-regime-vol>

Phân tích chế độ (`regime_breakdown.csv`) tiết lộ một phát hiện giàu giá trị vận hành:
- *Giai đoạn bình ổn (2012–2019, 96 tháng) vs. khủng hoảng (2020–2026, 83 tháng):* sai số `no_change` tăng gấp 2,42 lần từ 0,277 USD lên 0,672 USD/MMBtu. Chính trong giai đoạn khủng hoảng, lợi thế của các mô hình bền vững mở rộng mạnh nhất: `Huber` giảm MAE xuống 0,626 USD và RMSE xuống 0,927 USD (vượt cả `NG=F` 0,949 USD).
- *Nhóm 5% tháng cú sốc cực đoan nhất (9 tháng):* sai số `no_change` vọt lên 2,042 USD/MMBtu (RMSE 2,360 USD). Ở nhóm tháng nguy hiểm nhất này, *`Huber` đạt MAE 1,532 USD/MMBtu (-25,0% so với `no_change`) và RMSE 1,856 USD — vượt trội cả hợp đồng tương lai `NG=F` (MAE 1,603 USD, RMSE 1,923 USD)*! Nguyên nhân là sau mỗi đỉnh cực đoan, độ lệch `futures_basis` âm sâu cho phép `Huber` dự báo chính xác nhịp điều chỉnh mạnh của tháng kế tiếp.

#figure(
  image("figures/17_yearly_mae_heatmap.svg", width: 96%),
  caption: [Bản đồ nhiệt MAE theo từng năm (2012–2026) chuẩn hóa màu theo tỷ số so với `no_change` (xanh lam $< 1,0$ = tốt hơn).],
) <fig-yearly-heat>

Bản đồ nhiệt 15 năm (@fig-yearly-heat) chứng minh sức bền nhất quán theo thời gian: mô hình học máy tốt nhất thắng mốc `no_change` ở *10 trên 15 năm riêng lẻ*, nổi bật là năm khủng hoảng Châu Âu *2022* (`Huber` đạt 1,577 USD vs. `NG=F` 1,621 USD và `no_change` 1,710 USD) và năm *2026* (`Huber` đạt 0,685 USD vs. `no_change` 0,989 USD, giảm 30,7%). Trái lại, năm *2023* là ngoại lệ duy nhất mà cả `NG=F` (0,423 USD) lẫn các mô hình tuyến tính đều kém `no_change` (0,317 USD), do sau khủng hoảng 2022 đường cong kỳ hạn liên tục ở trạng thái bù hoãn mua sâu (+24% vào 01/2023) kỳ vọng giá phục hồi nhưng mùa đông ấm kỷ lục tiếp tục đẩy giá giao ngay đi xuống.

#figure(
  caption: [Giải phẫu 10 tháng có sai số dự báo lớn nhất trên kiểm định cuốn chiếu 2012–2026 (`worst_errors_top10.csv`).],
  compact-table(
    columns: (11%, 9%, 9%, 10%, 10%, 10%, 11%, 30%),
    align: (center, right, right, right, right, right, right, left),
    [*Tháng mục tiêu*], [*Giá $P_t$*], [*Thực tế $P_(t+1)$*], [*`basis` $t$*], [*Sai số NC*], [*Sai số ENet*], [*Tiết kiệm*], [*Bối cảnh thị trường & nguyên nhân*],
    [2026-01], [4,00], [7,18], [-0,082], [3,18], [3,58], [-0,40], [Cú sốc rét đậm 01/2026 bất ngờ trong tháng],
    [2022-12], [7,00], [3,52], [-0,010], [3,48], [3,39], [+0,09], [Mùa đông ấm kỷ lục tại Hoa Kỳ & Châu Âu],
    [2022-07], [6,54], [8,33], [-0,187], [1,79], [2,76], [-0,97], [Sóng nhiệt + gián đoạn xuất khẩu LNG],
    [2022-09], [8,93], [6,40], [+0,022], [2,53], [2,67], [-0,14], [Tồn kho Châu Âu đầy sớm, đảo chiều cầu],
    [2022-01], [3,82], [5,56], [-0,024], [1,74], [1,84], [-0,10], [Căng thẳng trước xung đột Nga–Ukraina],
    [*2026-02*], [*7,18*], [*2,99*], [*-0,500*], [*4,19*], [*1,66*], [*+2,53*], [*Đảo chiều sau đỉnh: `basis` -50% cứu 2,53 USD!*],
    [2023-01], [3,52], [2,65], [+0,240], [0,87], [1,62], [-0,75], [Kỳ hạn dự báo tăng nhưng mùa đông rất ấm],
    [2022-10], [6,40], [5,02], [+0,056], [1,38], [1,56], [-0,18], [Giảm áp lực khủng hoảng nguồn cung EU],
    [2022-06], [8,46], [6,54], [-0,038], [1,92], [1,54], [+0,38], [Cháy cảng xuất khẩu Freeport LNG],
    [2018-11], [3,31], [4,61], [-0,015], [1,30], [1,45], [-0,15], [Ép bán khống tồn kho thấp cuối thu 2018],
  ),
) <tbl-worst10>

@tbl-worst10 khắc họa rõ giới hạn thông tin bất khả kháng lẫn sức mạnh cơ chế đảo chiều: các tháng *2026-01* và *2022-07* xuất hiện cú sốc thời tiết *nội tháng* hoàn toàn không có mặt trong tập thông tin $cal(F)_t$, đại diện cho sàn nhiễu không thể triệt tiêu (*irreducible error*). Trái lại, ngay tháng kế tiếp *2026-02*, khi giá đang ở đỉnh 7,18 USD/MMBtu nhưng `futures_basis` âm tới $-0,500$, `ElasticNet` giảm sai số từ 4,19 USD xuống còn 1,66 USD — *tiết kiệm tới +2,531 USD/MMBtu chỉ trong một tháng duy nhất*!

== Khảo sát cửa sổ huấn luyện, siêu tham số và sai số theo 12 tháng lịch

Để đảm bảo các kết luận không phụ thuộc vào lựa chọn siêu tham số tùy tiện, nhóm thực hiện bốn khảo sát độ nhạy có hệ thống (`src/deep_analysis.py`, @fig-hyperparam và @fig-cal-rel):

#figure(
  image("figures/18_hyperparam_and_gru.svg", width: 98%),
  caption: [Khảo sát độ nhạy: (a) đường cong điều chuẩn $alpha$ và độ thưa ElasticNet; (b) cửa sổ mở rộng vs. trượt; (c) hội tụ mất mát Huber của NumPy GRU.],
) <fig-hyperparam>

+ *Đường cong đánh đổi thiên lệch – phương sai của `ElasticNet` (@fig-hyperparam(a)):* khi giảm mạnh điều chuẩn xuống $alpha = 0,001$ (trung bình 37,4 đặc trưng hoạt động), MAE tăng vọt lên 0,4923 USD (-0,032 USD tệ hơn `no_change`) do quá khớp rõ rệt. Khi tăng $alpha$, sai số giảm đều và chạm đáy toàn cục tại *$alpha = 0,025$ (chỉ giữ trung bình 7,4 đặc trưng hoạt động)* với *MAE 0,4298 USD và RMSE 0,6977 USD* (cải thiện +0,0305 USD so với `no_change`, vượt `NG=F` về RMSE). Tăng tiếp lên $alpha = 0,100$ nén mô hình về duy nhất 1 đặc trưng (`futures_basis`, MAE 0,4548 USD), xác nhận mô hình cần một tập nhỏ 4–12 đặc trưng có chọn lọc thay vì chỉ 1 biến hoặc toàn bộ 41 biến.
+ *Cửa sổ mở rộng (*expanding*) áp đảo cửa sổ trượt (*rolling*) (@fig-hyperparam(b)):* trên cả `ElasticNet` và `Huber`, cửa sổ mở rộng (`0,4351` / `0,4431` USD) vượt trội hoàn toàn cửa sổ trượt 10 năm (`0,4450` / `0,4627`), 7 năm (`0,4624` / `0,4713`) và 5 năm (`0,5172` / `0,5018`, tệ hơn có ý nghĩa với DM $p = 0,0115$). Lý do kinh tế lượng rất sáng tỏ: việc cắt bỏ quá khứ xa làm mô hình mất đi ký ức về các chu kỳ cú sốc hiếm gặp giai đoạn 2006–2011 dùng để hiệu chỉnh hệ số đảo chiều.
+ *Độ dài chuỗi và hội tụ của `NumPy GRU` (@fig-hyperparam(c)):* hàm mất mát Huber trên tập thẩm định giảm mượt và dừng sớm ổn định tại epoch 11, chứng minh không xảy ra bùng nổ đạo hàm. Đặc biệt, quét tham số `seq_len` cho thấy `seq_len = 3` (MAE 0,4719) và `seq_len = 6` (0,4665) chưa đủ nắm bắt chu kỳ năm, trong khi *`seq_len = 9` đạt MAE 0,4497 USD và RMSE 0,7199 USD* (+0,0107 USD vượt `no_change`) và `seq_len = 12` đạt 0,4562 USD.
+ *Phân rã theo 12 tháng lịch và độ phủ CQR theo mùa (@fig-cal-rel):* lợi thế dự báo tập trung cực mạnh vào *tháng 2* — khi `Huber` giảm MAE từ 0,633 USD xuống còn 0,352 USD (-44,4%, vượt cả `NG=F` 0,368 USD) nhờ đón trọn nhịp hồi quy sau các đỉnh rét tháng 1 — và *tháng 11* (`NG=F` 0,489, `ElasticNet` 0,550 vs. `no_change` 0,677 USD). Đáng chú ý, kiểm tra độ phủ CQR theo từng tháng lịch phát hiện sự bất đối xứng theo mùa: các tháng bơm kho (04–08) đạt độ phủ 86,7%–93,3% (an toàn dư), trong khi đỉnh mùa rút kho (tháng 1: 66,7%; tháng 2: 60,0%; tháng 10: 66,7%) bị thiếu phủ cục bộ do một ngưỡng hiệu chuẩn vô điều kiện $Q_t$ duy nhất chưa kịp mở rộng trước các cú sốc mùa đông.

#figure(
  image("figures/19_calendar_and_relative_ratios.svg", width: 96%),
  caption: [(a) MAE theo 12 tháng lịch cho thấy ưu thế vượt trội vào tháng 2 và tháng 11; (b) tỷ số RMSE và MAE tương đối so với `no_change`.],
) <fig-cal-rel>

== Giải thích mô hình bằng TreeSHAP, độ nhạy rò rỉ tương lai và chuẩn hiệu năng

@fig-shap xác nhận bằng lý thuyết trò chơi Shapley @lundberg2017 thứ tự đóng góp ngoài mẫu của các đặc trưng: *`futures_basis` dẫn đầu tuyệt đối* với giá trị trung bình $|"SHAP"| = 0,0275$ (cao gấp 2,25 lần biến đứng thứ hai), tiếp theo là tỷ số dầu/khí `oil_gas_log_ratio` ($0,0122$), lợi suất khí Châu Âu `eu_gas_logret_1m` ($0,0070$), độ biến động thực hiện `gas_volatility` ($0,0059$), dị thường sưởi ấm `hdd_anomaly` ($0,0054$) và làm mát `cdd_anomaly` ($0,0043$). Đồ thị phân bố phần dư và biểu đồ Q-Q (@fig-shap(b–c)) đồng thời cho thấy sai số dự báo của `ElasticNet` tập trung sát 0 (trung bình -0,030 USD, trung vị -0,018 USD) nhưng vẫn còn đuôi dày ở hai biên do các cú sốc thời tiết nội tháng không thể dự đoán trước.

#figure(
  image("figures/14_shap_explainability.svg", width: 94%),
  caption: [Giải thích mô hình bằng TreeSHAP (Top 12 đặc trưng), phân bố phần dư và biểu đồ Q-Q của `ElasticNet`.],
) <fig-shap>

@tbl-sens và @fig-sens-bench tổng hợp hai kiểm định độ nhạy quyết định giá trị thực tiễn và khoa học của đồ án:
+ *Đột phá trên mục tiêu giá trung bình tháng (hợp đồng công nghiệp):* khi chuyển từ mục tiêu giao ngay điểm cuối tháng (`EOM`) sang giá bình quân tháng (`Monthly Mean`) — chuẩn thanh toán thực của nhà máy điện và doanh nghiệp mua khí — nhiễu tức thời của ngày giao dịch cuối cùng bị triệt tiêu, còn vị thế đóng cửa cuối tháng $t$ lại chứa thông tin khởi điểm cực mạnh cho mặt bằng bình quân tháng $t+1$. Kết quả, *`Huber` giảm 27,3% MAE (từ 0,4033 xuống 0,2932 USD/MMBtu, DM $p = 7,89 times 10^(-5)$), giảm 25,8% RMSE (0,7095 xuống 0,5263 USD), đạt tỷ lệ dự báo đúng hướng tới 75,42% ($"PT" = 6,82, p = 4,54 times 10^(-12)$) và vượt cả hợp đồng tương lai `NG=F` (+0,0221 USD/MMBtu)*!
+ *Định lượng trực tiếp tác hại của rò rỉ tương lai (Look-Ahead Leakage):* trên cùng cấu hình `Huber (all_features)`, việc bỏ dịch trễ công bố PIT (`monthly_leaky.csv`) làm MAE giảm ảo từ 0,4936 xuống 0,4756 USD và RMSE giảm ảo từ 0,7633 xuống 0,7249 USD — tạo ra *mức cải thiện giả mạo +0,0180 USD/MMBtu* hoàn toàn không tồn tại khi vận hành thật.
+ *Chuẩn hiệu năng hệ thống:* toàn bộ các mô hình tuyến tính (`ElasticNet`, `Huber`) và `LightGBM` đều có thời gian huấn luyện dưới 35 ms, độ trễ suy luận dưới 1,5 ms và dung lượng mô hình dưới 55 KB (riêng `NumPy GRU` huấn luyện 0,44 giây, suy luận 0,67 ms, 12,1 KB), hoàn toàn đáp ứng yêu cầu độ trễ suy luận dưới 50 ms.

#figure(
  caption: [Kiểm định độ nhạy mục tiêu (EOM vs. trung bình tháng), tác hại rò rỉ PIT và chuẩn hiệu năng hệ thống.],
  compact-table(
    columns: (33%, 10%, 10%, 10%, 11%, 13%, 13%),
    align: (left, right, right, right, right, right, right),
    [*Thử nghiệm độ nhạy / Hiệu năng*], [*MAE (USD)*], [*RMSE (USD)*], [*Hướng (%)*], [*DM $p$*], [*Huấn luyện*], [*Suy luận / KB*],
    [EOM Spot (`Huber`, PIT chuẩn)], [0,4431], [0,6925], [55,11], [0,4110], [33,3 ms], [0,92 ms / 1,6 KB],
    [*Monthly Mean (`Huber`, PIT chuẩn)*], [*0,2932*], [*0,5263*], [*75,42*], [*$7,89 times 10^(-5)$*], [33,3 ms], [0,92 ms / 1,6 KB],
    [Monthly Mean (`LGBM-Huber`, PIT)], [0,3500], [0,6462], [69,83], [$1,87 times 10^(-5)$], [31,0 ms], [1,44 ms / 54,5 KB],
    [All features (`Huber`, PIT nghiêm ngặt)], [0,4936], [0,7633], [54,55], [0,2442], [33,3 ms], [0,92 ms / 1,6 KB],
    [All features (`Huber`, *chưa dịch PIT / rò rỉ*)], [0,4756], [0,7249], [52,00], [0,5299], [—], [Ảo +0,018 USD],
    [`ElasticNet` / `XGBoost` / `NumPy GRU`], [0,435 / 0,448 / 0,465], [0,705 / 0,739 / 0,729], [59,1 / 60,2 / 53,4], [—], [5 / 263 / 443 ms], [0,93 / 1,41 / 0,67 ms],
  ),
) <tbl-sens>

#figure(
  image("figures/15_sensitivity_and_benchmark.svg", width: 94%),
  caption: [Đối chứng độ nhạy (EOM vs. trung bình tháng; PIT vs. rò rỉ tương lai) và đo kiểm hiệu năng thời gian – bộ nhớ của 7 mô hình.],
) <fig-sens-bench>

== Mô phỏng kinh tế mua sắm năng lượng và nghiên cứu tình huống tháng 12/2026

Để quy đổi sai số dự báo thống kê sang thước đo tài chính trực quan, nhóm thực hiện *mô phỏng ngân sách mua sắm* (`src/extra_figures.py`, `economic_simulation.csv`) cho một đơn vị phát điện hoặc công ty phân phối khí quy mô khu vực tiêu thụ đều đặn *1.000.000 MMBtu mỗi tháng* (12 tỷ bộ khối/năm) xuyên suốt 179 tháng ngoài mẫu (2012–2026). Như minh họa tại @fig-econ-qa(a) và @tbl-econ-sim:
- Đối với hợp đồng thanh toán theo *giá trung bình tháng*, sử dụng dự báo `Huber` giúp tổng sai lệch dự toán tích lũy giảm từ *72,20 triệu USD* xuống còn *52,48 triệu USD* — tức *cắt giảm 19,71 triệu USD sai số dự toán* (bình quân *1,32 triệu USD/năm*, tương đương -27,30%) với tỷ lệ xác định đúng chiều tăng/giảm chi phí đạt 75,42%.
- Ngay cả trên hợp đồng giao ngay cuối tháng EOM khắc nghiệt hơn, `ElasticNet` vẫn giảm tích lũy *4,53 triệu USD* sai số dự toán (0,30 triệu USD/năm, -5,49%) và `Huber` giảm *3,09 triệu USD*.

#figure(
  caption: [Kết quả mô phỏng tiết giảm sai số dự toán mua sắm cho doanh nghiệp tiêu thụ 1.000.000 MMBtu/tháng (179 tháng).],
  acad-table(
    columns: (30%, 14%, 14%, 14%, 14%, 14%),
    align: (left, right, right, right, right, right),
    [*Loại hợp đồng & Mô hình*], [*Sai số NC (triệu USD)*], [*Sai số mô hình (triệu USD)*], [*Tiết giảm tích lũy*], [*Bình quân/năm*], [*Giảm (%) / Đúng hướng*],
    [*Trung bình tháng (`Huber`)*], [72,20], [*52,48*], [*19,71 triệu*], [*1,32 triệu*], [*27,30% / 75,4%*],
    [Giao ngay EOM (`ElasticNet`)], [82,40], [77,87], [4,53 triệu], [0,30 triệu], [5,49% / 58,1%],
    [Giao ngay EOM (`Huber`)], [82,40], [79,31], [3,09 triệu], [0,21 triệu], [3,75% / 54,2%],
  ),
) <tbl-econ-sim>

#figure(
  image("figures/22_economic_and_qa.svg", width: 96%),
  caption: [(a) Lũy kế sai số dự toán tiết giảm (triệu USD, quy mô 1 triệu MMBtu/tháng); (b) tổng hợp 44/44 ca kiểm thử `Pytest` và kiểm chứng BPTT.],
) <fig-econ-qa>

Cuối cùng, nhóm áp dụng hệ thống vào *nghiên cứu tình huống dự báo trực tiếp cho tháng 12/2026* dựa trên bản ghi mới nhất tại ngày 30/11/2026 (`live_forecast.json`): giá giao ngay Henry Hub chốt tháng ở mức *3,10 USD/MMBtu*, trong khi hợp đồng tương lai `NG=F` giao dịch ở *3,38 USD/MMBtu* (trạng thái bù hoãn mua $+8,74\%$ phản ánh nhu cầu sưởi ấm đầu đông). Hệ thống đưa ra dự báo điểm `Huber` là *3,20 USD/MMBtu* (3,23 USD khi tái khớp toàn mẫu trên Thẻ 4), trung vị phân vị `P50 = 3,24 USD`, dải bất định bảo giác 80% là *[2,13; 4,23] USD/MMBtu* và độ biến động `GARCH(1,1)-t` dự báo ở mức *20,6%*.

Nhằm kiểm nghiệm phản ứng nhân quả của mô hình trong các cú sốc bất ngờ, @tbl-whatif và @fig-whatif trình bày ba kịch bản kiểm tra sức chịu đựng (*What-If stress test*) trên Thẻ 4 của ứng dụng `Streamlit`: mọi kịch bản đều cho phản ứng kinh tế học hợp lý và nhất quán tuyệt đối (bù hoãn bán sâu -20% sau đỉnh lạnh kéo giá về 2,47 USD, tương ứng -20,3%; bù hoãn mua căng thẳng +15% kết hợp dầu/khí tăng +20% đẩy giá lên 3,77 USD, tương ứng +21,5%; biến động tăng 1,8 lần trong mùa đông ấm hạ dự báo về 2,96 USD nhưng mở rộng dải rủi ro).

#figure(
  caption: [Nghiên cứu tình huống dự báo trực tiếp tháng 12/2026 và ba kịch bản kiểm tra sức chịu đựng *What-If* (`whatif_scenarios.csv`).],
  acad-table(
    columns: (38%, 12%, 12%, 12%, 12%, 14%),
    align: (left, right, right, right, right, right),
    [*Kịch bản giả định (mốc cơ sở giao ngay = 3,10 USD)*], [*Huber (USD)*], [*P10 (USD)*], [*P50 (USD)*], [*P90 (USD)*], [*So với giao ngay*],
    [Cơ sở thực tế (dữ liệu chốt 30/11/2026)], [3,23], [2,50], [3,21], [3,63], [+4,06%],
    [Kịch bản A: Đảo chiều sau rét (`basis` -20%, lợi suất +30%)], [2,47], [2,07], [2,92], [3,55], [-20,30%],
    [Kịch bản B: Căng thẳng nguồn cung (`basis` +15%, dầu/khí +20%)], [3,77], [2,49], [3,55], [4,14], [+21,55%],
    [Kịch bản C: Biến động cao mùa đông ấm (vol $times 1,8$, `basis` -10%)], [2,96], [2,53], [3,09], [3,54], [-4,60%],
  ),
) <tbl-whatif>

#figure(
  image("figures/16_whatif_case_study.svg", width: 92%),
  caption: [Trực quan hóa dự báo điểm Huber và dải phân vị P10–P90 dưới bốn kịch bản *What-If* cho tháng 12/2026.],
) <fig-whatif>

== Phát hiện chính

- *Trên giá giao ngay cuối tháng (EOM):* không mô hình nào vượt đồng thời `no_change` và hợp đồng tương lai `NG=F` sau hiệu chỉnh Holm–Bonferroni. `ElasticNet` đạt MAE tốt nhất trong nhóm học máy (0,4351 so với 0,4603 USD/MMBtu), `Huber` đạt RMSE thấp nhất toàn bộ 11 cấu hình (0,6925 USD/MMBtu, giảm 8,8%) và `XGBoost` đạt độ chính xác định hướng 60,23% ($p = 0,0029$).
- *Tín hiệu chi phối:* `futures_basis` dẫn đầu tuyệt đối cả về Granger ($p_("Holm") = 4,75 times 10^(-13)$) lẫn TreeSHAP (0,0275, gấp 2,25 lần biến kế tiếp). Các tổ hợp đặc trưng không có nhóm đường cong kỳ hạn đều suy giảm hiệu năng; `ElasticNet` nhờ phạt $L_1$ nén gần 30 biến nhiễu khi dùng toàn bộ 41 đặc trưng.
- *Trên hợp đồng trung bình tháng:* `Huber` giảm 27,3% MAE (0,2932 so với 0,4033 USD/MMBtu), đạt định hướng 75,42% và vượt cả `NG=F`. Mô phỏng mua sắm quy mô 1.000.000 MMBtu/tháng cho thấy tiết giảm 19,71 triệu USD sai số dự toán tích lũy (bình quân 1,32 triệu USD/năm) so với mốc giữ nguyên.
- *Hiệu chuẩn bất định và độ biến động:* Online CQR nâng độ phủ từ 66,48% lên 78,77% (mục tiêu 80%) với tổn thất Pinball thấp nhất 0,1494; EWMA và GARCH(1,1)-t giảm MAE dự báo biến động lần lượt 18,5% và 14,6% so với mốc quán tính.
- *Tính minh bạch:* bỏ dịch trễ PIT tạo cải thiện ảo $+0,0180$ USD/MMBtu; đạo hàm giải tích BPTT của GRU khớp sai phân trung tâm trên 9/9 tensor với sai số tương đối tối đa $1,401 times 10^(-9)$.

== Mô hình có thắng được mốc không đổi?

Trên mục tiêu giao ngay EOM, câu trả lời là *chưa thắng một cách đáng tin cậy* so với hợp đồng tương lai `NG=F` và mốc `no_change` sau hiệu chỉnh đa kiểm định. Giá khí ngắn hạn chịu tác động mạnh của thời tiết, sự cố và cú sốc nguồn cung nội tháng mà tập thông tin cuối tháng không nắm bắt được; ngoài ra, chuỗi FRED là dữ liệu đã điều chỉnh cuối cùng nên đầu vào vĩ mô có phần lạc quan so với dự báo thời gian thực.

Tuy nhiên, câu trả lời thay đổi theo bài toán thanh toán: trên hợp đồng trung bình tháng của doanh nghiệp phân phối và phát điện, `Huber` thắng cả `no_change` lẫn `NG=F` với ý nghĩa thống kê rất cao ($p = 7,89 times 10^(-5)$), và ngay trong nhóm 5% tháng cú sốc cực đoan nhất trên EOM, `Huber` cũng đạt MAE 1,532 USD so với 1,603 USD của `NG=F`. Vì vậy hệ thống nên dùng `NG=F` làm chuẩn trên giao ngay EOM, còn mô hình học máy phát huy giá trị kinh tế rõ rệt nhất trên mục tiêu trung bình tháng và quản trị rủi ro biến động.
= Kết luận

Chúng em đã xây dựng một quy trình thu thập, làm sạch, khám phá dữ liệu và kiểm định dự báo theo tháng cho giá khí đốt tự nhiên Henry Hub trên dữ liệu đa nguồn 1997–2026. Giá khí có những đỉnh đột biến rất lớn, chịu chi phối rõ rệt của chênh lệch giao ngay–tương lai (`futures_basis`) và có mùa vụ biến động mạnh, trong khi mối liên hệ cùng tháng với dầu, chứng khoán hay biến vĩ mô thường yếu và không ổn định theo thời gian.

Kết quả thực nghiệm cho thấy câu trả lời phụ thuộc vào bài toán thanh toán. Trên giá giao ngay cuối tháng (EOM), các mô hình tuyến tính điều chuẩn (`ElasticNet`, `Huber`) vượt mốc giữ nguyên về MAE/RMSE và các mô hình cây dự báo đúng hướng tới 60,23%, nhưng sau hiệu chỉnh đa kiểm định chưa mô hình nào vượt đồng thời cả `no_change` lẫn hợp đồng tương lai `NG=F`. Trên giá trung bình tháng của hợp đồng doanh nghiệp, `Huber` giảm 27,3% MAE và vượt cả `NG=F`, còn hiệu chuẩn CQR nâng độ phủ khoảng dự báo từ 66,48% lên 78,77%. Điều này khẳng định giá trị thực tiễn của hệ thống nằm ở dự báo giá trung bình tháng, quản trị độ biến động và cảnh báo rủi ro, hơn là dự báo điểm giao ngay cuối tháng.

*Hướng phát triển:*
- Bổ sung dữ liệu sát cung cầu hơn, gồm thời tiết phân vùng, tồn kho khí tự nhiên và công suất xuất khẩu LNG.
- Sử dụng số liệu kinh tế công bố lần đầu theo thời gian thực (ALFRED) thay cho chuỗi đã điều chỉnh cuối cùng.
- Hiệu chuẩn CQR theo mùa/chế độ thị trường, đồng thời thử nghiệm mô hình chuyển đổi chế độ Markow-Switching cho giai đoạn khủng hoảng.

#appendix[
  = Cấu trúc kho mã
  - `src/`: mã thu thập, làm sạch, khám phá dữ liệu, đặc trưng, mô hình, kiểm định thống kê và phân tích sâu.
  - `reports/`: bảng kết quả và các hình vector `SVG`/`PNG`.
  - `data/`: dữ liệu thô và đã làm sạch, được tạo khi chạy mã.
  - `tests/`: 44 ca kiểm thử tự động `Pytest` cho pipeline, đánh giá, mô hình và giao diện.
  - `app.py`: bảng điều khiển tương tác bốn thẻ bằng `Streamlit` và `Plotly`.

  Mã nguồn có trên #link("https://github.com/macehex/Gas-Prediction")[GitHub].

  == Cài đặt và sử dụng
  ```bash
  uv venv .venv
  uv pip install -r requirements.txt
  source .venv/bin/activate
  python -m src.collect
  python -m src.clean
  python -m src.eda
  python -m src.model
  python -m src.deep_analysis
  python -m src.make_diagrams
  python -m src.extra_figures
  python -m pytest -q
  streamlit run app.py
  ```
]

#list-of-tables()
#bibliography("refs.bib")
