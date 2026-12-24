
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

// Cover page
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

Giá khí đốt tự nhiên có thể tăng đột ngột, ảnh hưởng đến hóa đơn năng lượng, lạm phát và đầu tư. Chúng tôi nghiên cứu giá giao ngay Henry Hub, giá chuẩn của Mỹ. Câu hỏi đặt ra là yếu tố nào tác động đến giá này, và liệu có thể dự báo tháng tiếp theo tốt hơn giả định giá không đổi hay không.

== Mục tiêu

- Thu thập dữ liệu khí đốt, dầu, kinh tế và chứng khoán.
- Làm sạch dữ liệu và ghi lại những gì đã loại bỏ.
- Khám phá các quy luật và mối liên hệ giữa các chuỗi.
- Kiểm tra dự báo so với mốc "giá không đổi".
- Trình bày kết quả trên bảng điều khiển.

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
    [Làm sạch dữ liệu, đối chiếu nguồn, bảng theo tháng, báo cáo],
    [Lê Hoàng Phương Linh],
    [Khám phá dữ liệu và slide],
    [Lê Hoàng Ánh Nguyệt],
    [Thu thập dữ liệu và báo cáo],
    [Hoàng Khánh Trình],
    [Đặc trưng, mô hình và kiểm định cuốn chiếu],
  ),
)


#outline()

= Giới thiệu
Giá khí đốt tự nhiên có thể tăng đột ngột, ảnh hưởng đến hóa đơn năng lượng, lạm phát và đầu tư. Chúng tôi nghiên cứu giá giao ngay Henry Hub, giá chuẩn của Mỹ. Câu hỏi đặt ra là yếu tố nào tác động đến giá này, và liệu có thể dự báo tháng tiếp theo tốt hơn giả định giá không đổi hay không.

== Mục tiêu
- Thu thập dữ liệu khí đốt, dầu, kinh tế và chứng khoán.
- Làm sạch dữ liệu và ghi lại những gì đã loại bỏ.
- Khám phá các quy luật và mối liên hệ giữa các chuỗi.
- Kiểm tra dự báo so với mốc "giá không đổi".
- Trình bày kết quả trên bảng điều khiển.

== Phân công công việc
#figure(
  caption: [Phân công công việc],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Thành viên*][*Công việc*],
    [Lê Ngọc Mai], [Làm sạch dữ liệu, đối chiếu nguồn, bảng theo tháng, báo cáo],
    [Lê Hoàng Phương Linh], [Khám phá dữ liệu và slide],
    [Lê Hoàng Ánh Nguyệt], [Thu thập dữ liệu và báo cáo],
    [Hoàng Khánh Trình], [Đặc trưng, mô hình và kiểm định cuốn chiếu],
  ),
)

= Kiến trúc hệ thống
// chèn sơ đồ tại đây
#figure(
  align(center)[
    #image("data_system.svg", width: 80%)
  ]
)
- Lưu trữ theo tầng: `data/raw/` là bản chụp không chỉnh sửa; `data/processed/` chứa bảng theo ngày và theo tháng đã làm sạch; `reports/` chứa hình và bảng kết quả.
- Lớp đặc trưng dùng chung: cả EDA và mô hình đều dùng `src/features.py`, nên các phép biến đổi giống nhau.
- Làm sạch theo luật: mỗi dòng thô đều được gán trạng thái, nên có thể kiểm tra lại thay vì xóa ngầm.
- Dữ liệu tháng đúng thời điểm: CPI và thất nghiệp lùi một tháng, GDP lùi ba tháng theo độ trễ công bố.
- Đánh giá: kiểm định cuốn chiếu so với mốc giá không đổi, kèm khoảng tin cậy bootstrap.

Quy trình là một chuỗi script một chiều. Mỗi bước chỉ đọc những gì bước trước đã lưu, nên có thể chạy lại riêng từng bước:

$ "collect" arrow.r "clean" arrow.r {"explore", "model"} $

= Thu thập dữ liệu
== Dữ liệu đầu vào thô
Chúng tôi dùng hai nguồn. Mỗi chuỗi giữ nguyên tần suất riêng.

#figure(
  caption: [Các chuỗi từ FRED],
  table(
    columns: (auto, 1fr, auto),
    align: left,
    table.header[*Nhóm*][*Chuỗi (mã FRED)*][*Tần suất*],
    [Năng lượng], [Khí Henry Hub (`DHHNGSP`), dầu WTI (`DCOILWTICO`), dầu Brent (`DCOILBRENTEU`)], [Ngày],
    [Năng lượng], [Giá xăng tại Mỹ (`GASREGW`)], [Tuần],
    [Lãi suất], [Lãi suất quỹ liên bang (`DFF`), lãi suất cơ bản (`DPRIME`), lợi suất trái phiếu 1 và 10 năm (`DGS1`, `DGS10`)], [Ngày],
    [Lạm phát], [Lạm phát kỳ vọng 5 và 10 năm (`T5YIE`, `T10YIE`)], [Ngày],
    [Kinh tế], [Giá tiêu dùng (`CPIAUCSL`), thất nghiệp (`UNRATE`)], [Tháng],
    [Kinh tế], [GDP danh nghĩa (`GDP`)], [Quý],
  ),
)

#figure(
  caption: [Các chuỗi từ Yahoo Finance, đều theo ngày],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Nhóm*][*Chuỗi (mã)*],
    [Chứng khoán Mỹ], [Dow Jones (`^DJI`), Nasdaq (`^IXIC`), S&P 500 (`^GSPC`)],
    [Chứng khoán khác], [FTSE 100 (`^FTSE`), DAX (`^GDAXI`), Nikkei 225 (`^N225`)],
    [Hợp đồng tương lai], [Dầu WTI (`CL=F`), khí tự nhiên (`NG=F`)],
  ),
)

== Cách thu thập
`src/collect.py` tải 13 chuỗi FRED và 8 mã Yahoo Finance vào `data/raw/`. Giá trị được lưu đúng như khi tải về, kèm thời điểm tải. Việc làm sạch thực hiện sau. Dữ liệu EIA là nguồn đối chiếu tùy chọn mà chúng tôi không sử dụng.

Các chuỗi FRED được yêu cầu lần lượt dưới dạng CSV và đọc dưới dạng văn bản, nên tệp thô giữ đúng nội dung nguồn gửi về. Tám mã Yahoo được tải cùng lúc và chuyển về cùng năm cột: `source`, `series_id`, `series`, `date` và `value`. Nếu một mã không trả về dữ liệu, chương trình dừng lại thay vì để lại lỗ hổng âm thầm. Trình tải EIA tùy chọn lấy kết quả theo từng trang 5.000 dòng và không bao giờ in URL yêu cầu, vì URL chứa khóa API.

= Làm sạch và xử lý dữ liệu
#figure(
  caption: [Ví dụ quy trình dữ liệu với 5 dòng],
  image("pipeline_example.png")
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

Khi hai nguồn cung cấp giá tương tự, chúng tôi so sánh trên những ngày cả hai cùng có.

Gọi $r_t = P_t / P_(t-1) - 1$ là thay đổi trong ngày và $m_(t-1)$ là trung vị của $|r|$ trên 250 quan sát trước đó (tối thiểu 60). Một biến động bị gắn cờ khi thỏa mãn cả hai điều kiện:

$ |r_t| > 0.08 quad "và" quad |r_t| / m_(t-1) > 10 $

Trung vị được lùi một ngày, nên một đỉnh đột biến không thể tự nâng ngưỡng của chính nó, và trung vị cũng ít bị các đỉnh trước đó ảnh hưởng hơn độ lệch chuẩn.

Với mỗi cặp đối chiếu, chúng tôi tính chênh lệch tương đối $d_t = 100 |a_t - b_t| \/ |b_t|$ trên các ngày chung, rồi báo cáo trung vị, bách phân vị 99, số ngày chênh trên 10% và hệ số tương quan Pearson.

== Tổng hợp theo ngày và theo tháng
Bảng theo ngày có mỗi chuỗi một cột. Bảng theo tháng lấy giá trị cuối cùng của mỗi tháng, thêm giá khí trung bình và độ biến động của thay đổi giá khí hằng ngày. Tháng chưa kết thúc bị loại.

== Độ trễ công bố và dữ liệu đúng thời điểm
Dữ liệu kinh tế được công bố muộn. Chúng tôi lùi CPI và thất nghiệp một tháng, GDP ba tháng, để dự báo chỉ dùng những con số đã được công bố. Các khoảng trống ngắn được điền bằng giá trị gần nhất.

== Tạo đặc trưng và đánh giá nhóm đặc trưng
Giá được đổi thành phần trăm thay đổi, lãi suất được đổi thành hiệu số. 22 đặc trưng chia thành bốn nhóm: khí đốt (8), dầu (4), kinh tế (6) và chứng khoán (4). Chúng tôi thử riêng nhóm khí đốt, khí đốt cộng từng nhóm khác, và tất cả cùng nhau, để xem mỗi nhóm đóng góp gì.

#figure(
  caption: [22 đặc trưng của mô hình],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Nhóm*][*Đặc trưng tại cuối tháng $t$*],
    [Khí đốt (8)], [Thay đổi 1, 3 và 12 tháng; giá so với trung bình 12 tháng; giá so với trung bình trong tháng; độ biến động hằng ngày trong tháng; sin và cos của tháng],
    [Dầu (4)], [Thay đổi 1 và 3 tháng của WTI và Brent],
    [Kinh tế (6)], [Hiệu số theo tháng của lãi suất quỹ liên bang, lợi suất 10 năm, lạm phát kỳ vọng 10 năm và thất nghiệp; tăng trưởng theo năm của CPI và GDP],
    [Chứng khoán (4)], [Thay đổi 1 tháng của S&P 500, Nasdaq, DAX và Nikkei 225],
  ),
)

Tháng được mã hóa thành một điểm trên đường tròn, nên tháng 12 và tháng 1 nằm cạnh nhau:

$ s_t = sin((2 pi m_t) / 12), quad c_t = cos((2 pi m_t) / 12) $

Độ biến động là độ lệch chuẩn của thay đổi giá khí hằng ngày trong tháng $t$. Độ trễ công bố được áp dụng trước khi tính bất kỳ thay đổi nào. Khoảng trống ngắn được điền tối đa một tháng với CPI và thất nghiệp, hai tháng với GDP. Các dòng thiếu đặc trưng bị loại, còn lại 270 tháng sử dụng được từ tháng 2/2003 đến tháng 10/2026.

= Kết quả
== Kết quả làm sạch và chất lượng dữ liệu
Các dòng duy nhất bị loại là giá trị trống và dòng nằm ngoài khoảng ngày của chuỗi. Không phát hiện dòng trùng, ngày lỗi hay giá không hợp lệ. Với khí đốt, 5.751 giá hằng ngày được giữ lại và 2.059 dòng trống bị loại (tháng 1/1997 đến tháng 12/2026).

#figure(
  caption: [Đối chiếu giữa các nguồn],
  table(
    columns: 5,
    table.header[*Cặp*][*Số ngày chung*][*Chênh lệch trung vị*][*Số ngày chênh trên 10%*][*Tương quan*],
    [Khí giao ngay và tương lai], [5.364], [2,6%], [587], [0,945],
    [WTI giao ngay và tương lai], [6.230], [0,1%], [10], [0,9995],
  ),
)

Giá dầu khớp nhau rất sát. Giá khí giao ngay và tương lai chênh nhau thường xuyên hơn nhiều.

== Phân tích khám phá dữ liệu
=== Lịch sử giá, phân phối và mùa vụ
#figure(caption: [Giá khí và dầu hằng ngày], image("figures/02_prices.png", width: 90%))

Giá khí dao động từ \$1,21 đến \$30,72, với các đỉnh ngắn và dốc. Phần lớn thay đổi trong ngày là nhỏ, nhưng một số rất lớn (từ -75% đến +319%).

#figure(caption: [Thay đổi giá khí hằng tháng theo tháng trong năm], image("figures/05_seasonality.png", width: 90%))

Hình trên là biểu đồ hộp cho từng tháng trong năm. Mỗi biểu đồ gồm một hộp ở giữa, hai râu ở hai đầu và một số điểm ngoại lai. Hộp trải từ tứ phân vị dưới đến tứ phân vị trên, chứa một nửa số điểm dữ liệu. Đường màu cam trong hộp là trung vị. Hai râu cho biết giá trị nhỏ nhất và lớn nhất nằm trong phạm vi 1,5 lần khoảng tứ phân vị. Các giá trị ngoài phạm vi đó được đánh dấu bằng chấm rỗng.

Biểu đồ cho thấy thay đổi hằng tháng dao động mạnh nhất từ tháng 10 đến tháng 2, và êm nhất vào tháng 4. Dao động trong cùng một tháng lớn hơn nhiều so với khác biệt giữa các tháng.

=== Độ biến động, tương quan và độ trễ
#figure(caption: [Tương quan giữa các thay đổi hằng tháng], image("figures/07_correlations.png", width: 75%))

Trong cùng một tháng, giá khí gần như không liên hệ với dầu, chứng khoán hay kinh tế (tất cả cách 0 không quá 0,1). Xét lùi đến sáu tháng, các mối liên hệ vẫn yếu. Lớn nhất là 0,22, ứng với thay đổi thất nghiệp năm tháng trước, và có thể chỉ là ngẫu nhiên.

=== Biến động giá lớn nhất
Chúng tôi gắn cờ 219 biến động ngày cực đoan trên tất cả các chuỗi giá, trong đó 62 thuộc khí đốt. Giá khí cao nhất là \$30,72 vào ngày 23/01/2026. Ba mức tăng theo tháng lớn nhất là 86% (11/2024), 83% (10/2020) và 79% (01/2026).

== Mô hình
Chúng tôi dự báo phần trăm thay đổi từ giá cuối tháng này sang giá cuối tháng sau, rồi quy đổi thành giá:
$ hat(P)_(t+1) = P_t (1 + hat(r)_(t+1)) $

- *Không đổi:* giá tháng sau bằng giá hiện tại. Đây là mốc cần vượt qua.
- *Tuyến tính (ElasticNet):* tổng có trọng số đơn giản, thu nhỏ các đầu vào yếu.
- *Random forest:* trung bình của 100 cây quyết định nông.
- *Gradient boosting:* 60 cây nhỏ, mỗi cây sửa lỗi của các cây trước.

Mô hình tuyến tính chuẩn hóa đầu vào trên từng cửa sổ huấn luyện, rồi giải bài toán

$ min_(w, b) 1 / (2n) sum_(i=1)^n (y_i - b - w^top x_i)^2 + alpha rho norm(w)_1 + (alpha (1 - rho)) / 2 norm(w)_2^2 $

với $alpha = 0.02$ và $rho = 0.5$. Thành phần phạt thứ nhất có thể đưa các đầu vào yếu về đúng bằng 0, thành phần thứ hai giữ ổn định các đầu vào tương quan cao như WTI và Brent.

#figure(
  caption: [Cấu hình mô hình, cố định cho mọi nhóm đầu vào],
  table(
    columns: (auto, 1fr),
    align: left,
    table.header[*Mô hình*][*Cấu hình*],
    [ElasticNet], [$alpha = 0.02$, tỷ lệ L1 0,5, đầu vào chuẩn hóa],
    [Random forest], [100 cây, độ sâu tối đa 4, seed 42],
    [Gradient boosting], [60 cây, độ sâu tối đa 3, tốc độ học 0,05, seed 42],
  ),
)

== Kiểm định cuốn chiếu
Với mỗi tháng, mô hình chỉ học từ các tháng trước đó và dự báo tháng tiếp theo. Chúng tôi kiểm định trên 179 tháng, bắt đầu từ tháng 1/2012, và báo cáo:
- *RMSE và MAE:* độ lớn sai số giá. Càng thấp càng tốt. RMSE phạt các sai số lớn nặng hơn.
- *Hướng:* tỷ lệ đoán đúng tăng hay giảm.
- *Cải thiện:* MAE thấp hơn mốc "không đổi" bao nhiêu, kèm khoảng 95% từ việc lấy mẫu lại theo khối 6 tháng.

Quy trình cho mỗi mô hình và nhóm đầu vào:

+ Lấy tháng kiểm định tiếp theo $t$.
+ Huấn luyện mô hình, kể cả bước chuẩn hóa, chỉ trên các tháng trước $t$. Kết quả của các tháng này đều đã biết tại thời điểm đó.
+ Dự báo $hat(r)_(t+1)$ và quy đổi thành giá.
+ Lưu sai số và chuyển sang tháng sau.

Lần huấn luyện đầu dùng 91 tháng, cửa sổ tăng thêm một tháng sau mỗi bước. Năm nhóm đầu vào và ba mô hình cho $5 times 3 times 179 = 2685$ lần huấn luyện riêng biệt.

Với $e_t = hat(P)_t - P_t$ trên $T$ tháng kiểm định, sai số và mức cải thiện là

$ "RMSE" = sqrt(1 / T sum_t e_t^2), quad "MAE" = 1 / T sum_t |e_t|, quad g_t = |e_t^"base"| - |e_t^"model"| $

Sai số các tháng liền kề có liên quan với nhau, nên không lấy mẫu lại từng tháng riêng lẻ. Mỗi trong 5.000 mẫu bootstrap rút có hoàn lại 29 khối, mỗi khối 6 tháng liên tiếp, rồi lấy trung bình $g_t$. Bách phân vị 2,5 và 97,5 của các trung bình này tạo thành khoảng 95%.

== So sánh mô hình
#figure(
  text(size: 8pt)[
    #table(
      columns: (1.25fr, 1.1fr, 0.7fr, 0.7fr, 0.8fr, 0.7fr, 1.4fr),
      align: (left, left, right, right, right, right, center),
      stroke: 0.5pt + luma(200),
      table.header[*Đầu vào*][*Mô hình*][*RMSE*][*MAE*][*Hướng*][*Cải thiện*][*Khoảng 95%*],
      [-], [không đổi], [0,759], [0,460], [-], [0,000], [(0,000; 0,000)],
      [khí], [tuyến tính], [0,740], [0,465], [0,520], [-0,005], [(-0,019; 0,010)],
      [khí], [RF], [0,759], [0,475], [0,503], [-0,014], [(-0,048; 0,015)],
      [khí], [GBR], [0,741], [0,476], [0,469], [-0,016], [(-0,047; 0,025)],
      [khí + dầu], [tuyến tính], [0,727], [*0,460*], [*0,553*], [*0,001*], [(-0,015; 0,016)],
      [khí + dầu], [RF], [0,730], [0,466], [0,547], [-0,005], [(-0,033; 0,022)],
      [khí + dầu], [GBR], [*0,721*], [0,475], [0,486], [-0,014], [(-0,042; 0,019)],
      [khí + kinh tế], [tuyến tính], [0,743], [0,467], [0,531], [-0,007], [(-0,023; 0,009)],
      [khí + kinh tế], [RF], [0,752], [0,469], [0,520], [-0,009], [(-0,030; 0,013)],
      [khí + kinh tế], [GBR], [0,762], [0,484], [0,469], [-0,023], [(-0,054; 0,011)],
      [khí + CK], [tuyến tính], [0,742], [0,466], [0,486], [-0,006], [(-0,021; 0,009)],
      [khí + CK], [RF], [0,762], [0,479], [0,525], [-0,019], [(-0,054; 0,007)],
      [khí + CK], [GBR], [0,751], [0,489], [0,514], [-0,028], [(-0,063; 0,005)],
      [tất cả], [tuyến tính], [0,733], [0,463], [0,536], [-0,003], [(-0,018; 0,014)],
      [tất cả], [RF], [0,755], [0,471], [0,525], [-0,011], [(-0,030; 0,009)],
      [tất cả], [GBR], [0,743], [0,470], [0,486], [-0,010], [(-0,040; 0,026)],
    )
  ],
  caption: [Kiểm định trên 179 tháng. RF là random forest, GBR là gradient boosting, CK là chứng khoán. Giá trị tốt nhất in đậm.],
)

== Phát hiện chính
- Chỉ mô hình tuyến tính với khí và dầu thắng mốc "không đổi" về MAE, và chỉ hơn 0,001. Mô hình này cũng đoán đúng hướng nhiều nhất (55,3%).
- Mọi khoảng 95% đều chứa số 0, nên không có cải thiện nào đáng tin cậy.
- Gradient boosting với khí và dầu có RMSE thấp nhất (0,721), nhưng MAE kém hơn mốc "không đổi".
- Mô hình tuyến tính có MAE thấp nhất trong mọi nhóm đầu vào.
- Dùng tất cả đầu vào không tốt hơn khí và dầu, ngoại trừ MAE của gradient boosting nhỉnh hơn (0,470 so với 0,475).
- Gradient boosting với đầu vào chứng khoán có MAE kém nhất (0,489).

== Mô hình có thắng được mốc không đổi?
Không thắng một cách đáng tin cậy. Giá khí thường chịu tác động của thời tiết, sự cố và cú sốc nguồn cung, những yếu tố mà đầu vào của chúng tôi có lẽ không nắm bắt được. Ngoài ra, FRED cung cấp giá trị đã điều chỉnh đến hiện tại, nên đầu vào kinh tế trông tốt hơn đôi chút so với khi dự báo trong thời gian thực.

Vì vậy hiện tại, dùng mô hình phức tạp hơn mốc "không đổi" chưa đáng.

= Kết luận
Chúng tôi đã xây dựng một quy trình thu thập, làm sạch và khám phá dữ liệu, sau đó kiểm định dự báo theo tháng. Giá khí có những đỉnh đột biến lớn và chỉ liên hệ yếu với các chuỗi khác. Không mô hình nào thắng rõ ràng mốc giá không đổi.

*Hướng phát triển:*
- Bổ sung dữ liệu gần với cung cầu khí đốt hơn, như thời tiết và tồn kho.
- Dùng số liệu kinh tế công bố lần đầu thay cho số đã điều chỉnh.
- Thử mục tiêu dễ hơn, như độ biến động.

#appendix[
  = Cấu trúc kho mã
  - `src/`: mã thu thập, làm sạch, khám phá và mô hình
  - `reports/`: bảng kết quả và hình
  - `data/`: dữ liệu thô và đã làm sạch, được tạo khi chạy mã

  Mã nguồn có trên #link("https://github.com/macehex/Gas-Prediction")[GitHub].

  == Cài đặt và sử dụng
  ```
  uv venv .venv
  uv pip install -r requirements.txt
  source .venv/bin/activate
  python -m src.collect
  python -m src.clean
  python -m src.eda
  python -m src.model
  ```
]

#list-of-tables()
// #bibliography("refs.bib")
