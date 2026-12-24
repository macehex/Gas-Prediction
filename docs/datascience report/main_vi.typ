#import "hust_template.typ": *

// ============================================================================
// TRANG BÌA CHUẨN ĐẠI HỌC BÁCH KHOA HÀ NỘI
// ============================================================================
#hust-cover(
  university: "ĐẠI HỌC BÁCH KHOA HÀ NỘI",
  school: "TRƯỜNG CÔNG NGHỆ THÔNG TIN VÀ TRUYỀN THÔNG",
  report-type: "ĐỒ ÁN MÔN HỌC",
  course: "Nhập môn Khoa học dữ liệu (IT4930)",
  title-lines: (
    "Dự báo giá khí đốt tự nhiên Henry Hub",
    "theo chu kỳ tháng bằng học máy đa phương pháp",
  ),
  advisor-label: "Giảng viên hướng dẫn:",
  advisor: "TS. Đàm Quang Tuấn",
  group-label: "Nhóm:",
  group: "12",
  students-label: "Sinh viên thực hiện:",
  students: (
    "Lê Ngọc Mai – 20236043",
    "Lê Hoàng Phương Linh – 2023xxxx",
    "Lê Hoàng Ánh Nguyệt – 2023xxxx",
    "Hoàng Khánh Trình – 2023xxxx",
  ),
  location-date: "HÀ NỘI, 12/2026",
)

#show: hust-report.with(
  lang: "vi",
  chapter-word: "Chương",
  appendix-word: "Phụ lục",
  fig-supplement: "Hình",
  tbl-supplement: "Bảng",
  eq-supplement: "Công thức",
)

// ============================================================================
// PHẦN TIỀN ĐỀ (ĐÁNH SỐ LA MÃ i, ii, ...)
// ============================================================================

#front-heading("Lời cảm ơn")

Trong quá trình thực hiện đồ án môn học *Nhập môn Khoa học dữ liệu (IT4930)* tại Trường Công nghệ Thông tin và Truyền thông, Đại học Bách khoa Hà Nội, nhóm 12 đã nhận được nhiều sự hướng dẫn tận tình và hỗ trợ quý báu.

Trước hết, nhóm xin gửi lời cảm ơn chân thành và sâu sắc nhất tới *TS. Đàm Quang Tuấn*, giảng viên hướng dẫn môn học, người đã trực tiếp định hướng đề tài, góp ý về tính chặt chẽ của phương pháp kiểm định thống kê cũng như các tiêu chuẩn đánh giá mô hình dự báo chuỗi thời gian tài chính và năng lượng. Những nhận xét nghiêm khắc của thầy về vấn đề rò rỉ dữ liệu, tính tái lập và sự trung thực khoa học đối với cả kết quả dương tính lẫn âm tính là nền tảng định hình nên chất lượng của đồ án này.

Nhóm cũng xin cảm ơn các cơ quan lưu trữ dữ liệu mở gồm Ngân hàng Dự trữ Liên bang St. Louis (FRED), Cơ quan Quản lý Khí quyển và Đại dương Quốc gia Hoa Kỳ (NOAA NCEI) và nền tảng dữ liệu thị trường Yahoo Finance đã duy trì các giao diện dữ liệu công khai, giúp toàn bộ quy trình thu thập và kiểm chứng của đồ án đạt khả năng tái lập hoàn toàn mà không phụ thuộc vào khóa truy cập trả phí.

Cuối cùng, nhóm trân trọng sự phối hợp nghiêm túc, tinh thần phản biện lẫn nhau của cả bốn thành viên trong suốt học kỳ. Dù đã hết sức cố gắng hoàn thiện từ mã nguồn, kiểm thử tự động đến báo cáo phân tích, đồ án chắc chắn khó tránh khỏi những hạn chế nhất định. Nhóm rất mong nhận được các ý kiến đóng góp từ thầy và hội đồng đánh giá để tiếp tục hoàn thiện hơn trong các nghiên cứu tiếp theo.

#v(0.8cm)
#align(right)[
  *Hà Nội, tháng 12 năm 2026* \
  *Nhóm sinh viên thực hiện (Nhóm 12)*
]

#front-heading("Tóm tắt nội dung đồ án")

#[
#set text(size: 10.4pt)
#set par(leading: 0.66em, spacing: 0.78em)

Giá giao ngay khí đốt tự nhiên chuẩn Hoa Kỳ tại trung tâm giao nhận Henry Hub (Louisiana) giữ vai trò tham chiếu cốt lõi cho thị trường điện năng, sản xuất công nghiệp, xuất khẩu khí tự nhiên hóa lỏng (LNG) và lạm phát năng lượng toàn cầu. Tuy nhiên, chuỗi giá này đặc biệt khó dự báo do sở hữu đuôi phân phối cực dày (độ nhọn dư của lợi suất phần trăm ngày đạt 454,67), hiện tượng cụm biến động mạnh (kiểm định ARCH-LM đạt $p = 1,95 times 10^(-267)$), cấu trúc mùa vụ theo chu kỳ bơm – rút kho và sự xuất hiện lặp lại của các cú sốc thời tiết cực đoan hay địa chính trị.

Đồ án xây dựng một hệ thống khoa học dữ liệu hoàn chỉnh, tự động và có khả năng tái lập 100%, tích hợp *370.660 bản ghi thô* thuộc *30 chuỗi dữ liệu* từ ba nguồn giao diện lập trình ứng dụng (API) công khai không yêu cầu khóa truy cập (FRED, Yahoo Finance và NOAA NCEI; giai đoạn 1928–2026) trên bốn tần suất thời gian (ngày, tuần, tháng và quý). Ở tầng làm sạch, mọi dòng dữ liệu đều được gán nhãn kiểm toán tường minh mà không xóa ngầm; các biến cố thực tế như giá dầu thô WTI âm (-36,98 USD/thùng ngày 20/04/2020) và đỉnh lịch sử Henry Hub tháng 01/2026 (30,72 USD/MMBtu) được bảo toàn nguyên vẹn; lỗ hổng dữ liệu 41 ngày trên FRED vào tháng 03/2004 được phát hiện và khắc phục minh bạch. Đặc biệt, hệ thống áp dụng cơ chế căn chỉnh thời điểm công bố (PIT) nghiêm ngặt bằng cách dịch trễ +1 tháng cho các biến vĩ mô, thời tiết và khí Châu Âu, cùng +3 tháng cho tổng sản phẩm quốc nội (GDP) nhằm triệt tiêu hoàn toàn rò rỉ tương lai.

Trên khung kiểm định cuốn chiếu mở rộng gồm *179 tháng ngoài mẫu* (01/2012–11/2026), nhóm đánh giá bốn họ phương pháp khác nhau — kinh tế lượng thống kê (`SARIMAX(1,0,0)`, `GARCH(1,1)-t`), tuyến tính bền vững điều chuẩn (`ElasticNet`, `Huber`, `Ridge`), học máy cây quyết định (`Random Forest`, `LightGBM`, `XGBoost`) và học sâu chuỗi thời gian (`GRU` cài đặt thuần trên `NumPy` với bộ kiểm chứng đạo hàm số BPTT đạt sai số tương đối tối đa $1,40 times 10^(-9)$) — kết hợp hiệu chuẩn bất định bằng hồi quy phân vị bảo giác trực tuyến (CQR). Toàn bộ mô hình được đối chứng bằng kiểm định Diebold–Mariano hiệu chỉnh phương sai tự tương quan Newey–West và mẫu nhỏ Harvey–Leybourne–Newbold, khoảng tin cậy tự lấy mẫu theo khối 6 tháng ($B = 10.000$), kiểm định định hướng Pesaran–Timmermann và hiệu chỉnh đa kiểm định Holm–Bonferroni trước hai mốc cơ sở: mô hình giữ nguyên (`no_change`) và hợp đồng tương lai NYMEX (`NG=F`).

Kết quả thực nghiệm khẳng định năm phát hiện khoa học trọng tâm: (1) chênh lệch giao ngay–tương lai (`futures_basis`) là tín hiệu nhân quả chi phối mạnh nhất ($r = +0,43$, kiểm định nhân quả Granger $p_("Holm") = 4,75 times 10^(-13)$); (2) trên giá giao ngay cuối tháng (EOM), các mô hình tuyến tính điều chuẩn vượt mốc giữ nguyên trên cả sai số tuyệt đối và sai số toàn phương (`ElasticNet` đạt MAE 0,435 USD/MMBtu so với 0,460 USD/MMBtu; `Huber` đạt RMSE thấp nhất 0,692 USD/MMBtu, giảm 8,8%; `XGBoost` đạt độ chính xác định hướng 60,23% với $p = 0,0029$), trong khi `NG=F` (MAE 0,423 USD/MMBtu) xác nhận tính hiệu quả bán mạnh của thị trường hàng hóa kỳ hạn; (3) trên biến mục tiêu giá trung bình tháng phục vụ hợp đồng mua sắm doanh nghiệp, `Huber` giảm 27,3% MAE (0,293 so với 0,403 USD/MMBtu, DM $p = 7,89 times 10^(-5)$, định hướng 75,42%), vượt cả hợp đồng tương lai và giảm tích lũy 19,71 triệu USD sai số dự toán cho một đơn vị tiêu thụ 1 triệu MMBtu/tháng; (4) hồi quy phân vị bảo giác CQR đạt độ phủ thực nghiệm 78,8% (so với mục tiêu 80% và 66,5% của mô hình chưa hiệu chuẩn) cùng tổn thất Pinball thấp nhất 0,1494; và (5) thử nghiệm đối chứng chứng minh việc bỏ dịch trễ công bố PIT tạo ra cải thiện ảo +0,018 USD/MMBtu. Toàn bộ hệ thống được đóng gói kèm bảng điều khiển tương tác 4 thẻ bằng `Streamlit` và vượt qua 44/44 ca kiểm thử tự động `Pytest`.

#v(0.35cm)
#grid(
  columns: (1fr, 1fr, 1fr, 1fr),
  column-gutter: 7pt,
  kpi-box("370.660 dòng", "30 chuỗi từ 3 API không khóa"),
  kpi-box("179 tháng", "Kiểm định cuốn chiếu (2012–2026)"),
  kpi-box("-27,3% MAE", "Huber trên giá trung bình tháng"),
  kpi-box("44/44 đạt", "Kiểm thử Pytest & BPTT 1,4e-9"),
)
]

#front-heading("Mục lục")
#outline(title: none, depth: 3, indent: 1.4em)

#front-heading("Danh mục hình vẽ")
#outline(title: none, target: figure.where(kind: image))

#front-heading("Danh mục bảng biểu")
#outline(title: none, target: figure.where(kind: table))

#front-heading("Danh mục thuật ngữ và từ viết tắt")

#acad-table(
  columns: (20%, 38%, 42%),
  align: (left, left, left),
  [*Thuật ngữ / Viết tắt*], [*Tên đầy đủ (tiếng Anh)*], [*Giải nghĩa trong phạm vi đồ án*],
  [ADF / KPSS], [Augmented Dickey–Fuller / Kwiatkowski–Phillips–Schmidt–Shin], [Cặp kiểm định nghiệm đơn vị và tính dừng của chuỗi thời gian],
  [API], [Application Programming Interface], [Giao diện lập trình ứng dụng thu thập dữ liệu tự động],
  [ARCH-LM], [Autoregressive Conditional Heteroskedasticity – Lagrange Multiplier], [Kiểm định sự tồn tại của phương sai sai số có điều kiện thay đổi theo thời gian],
  [BPTT], [Backpropagation Through Time], [Thuật toán lan truyền ngược theo thời gian cho mạng nơ-ron hồi quy],
  [CDD / HDD], [Cooling / Heating Degree Days], [Chỉ số ngày độ làm mát / sưởi ấm phản ánh nhu cầu năng lượng theo nhiệt độ],
  [CI], [Confidence Interval], [Khoảng tin cậy thống kê (sử dụng tự lấy mẫu theo khối 6 tháng)],
  [CPI / GDP], [Consumer Price Index / Gross Domestic Product], [Chỉ số giá tiêu dùng / Tổng sản phẩm quốc nội của Hoa Kỳ],
  [CQR], [Conformalized Quantile Regression], [Hồi quy phân vị bảo giác nhằm hiệu chuẩn khoảng dự báo phi tham số],
  [DM / HLN], [Diebold–Mariano / Harvey–Leybourne–Newbold], [Kiểm định thống kê so sánh độ chính xác dự báo có hiệu chỉnh mẫu nhỏ],
  [EDA], [Exploratory Data Analysis], [Phân tích khám phá dữ liệu và chẩn đoán kinh tế lượng],
  [EOM], [End of Month], [Giá giao dịch cuối tháng dương lịch (mục tiêu giao ngay điểm thời gian)],
  [EWMA], [Exponentially Weighted Moving Average], [Trung bình trượt trọng số hàm mũ dự báo độ biến động],
  [FRED], [Federal Reserve Economic Data], [Kho dữ liệu kinh tế mở của Ngân hàng Dự trữ Liên bang St. Louis],
  [GARCH], [Generalized Autoregressive Conditional Heteroskedasticity], [Mô hình phương sai có điều kiện tổng quát (biến thể phân phối Student-$t$)],
  [GBDT], [Gradient Boosted Decision Trees], [Họ mô hình tăng cường độ dốc cây quyết định (`LightGBM`, `XGBoost`)],
  [GRU], [Gated Recurrent Unit], [Mạng nơ-ron hồi quy có cổng cho dữ liệu tuần tự],
  [LNG], [Liquefied Natural Gas], [Khí tự nhiên hóa lỏng phục vụ vận chuyển thương mại xuyên lục địa],
  [MAE / RMSE], [Mean Absolute Error / Root Mean Squared Error], [Sai số tuyệt đối trung bình / Căn bậc hai sai số toàn phương trung bình],
  [MMBtu], [Million British Thermal Units], [Đơn vị đo lường nhiệt lượng chuẩn của hợp đồng khí đốt Bắc Mỹ],
  [NG=F], [NYMEX Henry Hub Natural Gas Futures], [Hợp đồng tương lai khí đốt tháng kế tiếp niêm yết trên sàn NYMEX],
  [NOAA NCEI], [National Centers for Environmental Information], [Trung tâm Dữ liệu Môi trường Quốc gia thuộc NOAA Hoa Kỳ],
  [PIT], [Point-in-Time], [Nguyên tắc căn chỉnh dữ liệu đúng theo thời điểm thông tin được công bố],
  [PT], [Pesaran–Timmermann], [Kiểm định phi tham số về độ chính xác dự báo hướng biến động giá],
  [SARIMAX], [Seasonal AutoRegressive Integrated Moving Average with eXogenous regressors], [Mô hình tự hồi quy trung bình trượt tích hợp có biến ngoại sinh],
  [SHAP], [SHapley Additive exPlanations], [Phương pháp giải thích mức đóng góp từng đặc trưng dựa trên lý thuyết trò chơi],
  [sMAPE], [Symmetric Mean Absolute Percentage Error], [Sai số phần trăm tuyệt đối trung bình đối xứng],
  [VIF], [Variance Inflation Factor], [Hệ số phóng đại phương sai đo lường đa cộng tuyến giữa các đặc trưng],
  [WTI / Brent], [West Texas Intermediate / Brent Crude], [Hai loại dầu thô chuẩn định giá toàn cầu],
)

// ============================================================================
// CHUYỂN SANG NỘI DUNG CHÍNH (ĐÁNH SỐ Ả RẬP BẮT ĐẦU TỪ TRANG 1)
// ============================================================================
#pagebreak()
#body-started.update(true)
#set page(numbering: "1")
#counter(page).update(1)

// ============================================================================
// CHƯƠNG 1. GIỚI THIỆU ĐỀ TÀI
// ============================================================================
= Giới thiệu đề tài

== Đặt vấn đề

Khí đốt tự nhiên là một trong ba nguồn năng lượng sơ cấp quan trọng nhất của kinh tế toàn cầu, đóng góp trực tiếp vào sản xuất điện chạy nền, sưởi ấm dân dụng mùa đông, nguyên liệu hóa dầu và sản xuất phân bón. Tại khu vực Bắc Mỹ và ngày càng lan rộng sang thị trường khí tự nhiên hóa lỏng (LNG) quốc tế, giá giao ngay tại trung tâm đường ống Henry Hub (bang Louisiana, Hoa Kỳ) đóng vai trò là chỉ số chuẩn cho hàng nghìn tỷ USD hợp đồng mua bán vật chất và phái sinh năng lượng @mu2007.

Tuy nhiên, khác với nhiều chuỗi vĩ mô diễn biến mượt theo chu kỳ kinh tế, giá khí đốt Henry Hub nổi tiếng là một trong những chuỗi hàng hóa khó dự báo nhất trên thế giới do đồng thời hội tụ bốn đặc tính khắc nghiệt:

+ *Đuôi phân phối cực dày và các cú sốc phi tuyến:* khi thời tiết cực đoan như bão băng Winter Storm Uri (02/2021) hay đợt rét đậm Bắc Cực (01/2024 và 01/2026) gây đóng băng giếng khai thác đồng thời làm nhu cầu sưởi ấm tăng vọt, giá giao ngay có thể tăng hơn +250% đến +319% chỉ trong một phiên giao dịch trước khi lao dốc mạnh ngay khi nhiệt độ hồi phục.
+ *Cụm biến động và tính bất đối xứng theo mùa:* thị trường vận hành theo hai mùa rõ rệt — mùa rút kho (*withdrawal*, từ tháng 11 đến tháng 3) và mùa bơm kho (*injection*, từ tháng 4 đến tháng 10) — khiến rủi ro biến động mùa đông cao hơn rõ rệt so với mùa hè dù mức lợi suất kỳ vọng trung bình thay đổi không quá lớn.
+ *Cấu trúc thông tin đa nguồn và độ trễ công bố:* yếu tố chi phối giá khí nằm rải rác trên nhiều hệ thống dữ liệu khác tần suất (giá năng lượng và tài chính theo ngày, sản lượng/tồn kho theo tuần, lạm phát CPI và chỉ số thời tiết theo tháng, GDP theo quý). Nếu tổng hợp trực tiếp mà bỏ qua ngày công bố thực tế, mô hình sẽ mắc lỗi rò rỉ tương lai (*look-ahead bias*), tạo ra ảo giác độ chính xác cao khi kiểm thử hồi cứu nhưng thất bại trong vận hành thực tế @kaufman2012.
+ *Tính hiệu quả của thị trường kỳ hạn:* sự tồn tại của sàn hợp đồng tương lai NYMEX (`NG=F`) có thanh khoản cao hàm ý rằng phần lớn thông tin công khai về tồn kho và dự báo thời tiết ngắn hạn đã được phản ánh tức thì vào giá kỳ hạn @baumeister2015. Do đó, bất kỳ hệ thống học máy nào muốn chứng minh giá trị thực tế đều phải vượt qua bài kiểm tra kép: vừa thắng mốc giữ nguyên (*random walk / no-change*), vừa được đối sánh trung thực với chính giá hợp đồng tương lai thị trường.

Trong nhiều đồ án và công bố học máy ứng dụng cho hàng hóa năng lượng @su2019, tác giả thường chỉ đánh giá bằng cách chia ngẫu nhiên tập huấn luyện – kiểm thử, thiếu kiểm định thống kê cho chuỗi thời gian có tự tương quan, bỏ qua sai khác giữa giá giao ngay điểm thời gian với giá bình quân tháng của hợp đồng công nghiệp, và không hiệu chuẩn độ bất định dự báo. Đồ án này được thiết kế nhằm khắc phục toàn diện các lỗ hổng đó bằng một quy trình khoa học dữ liệu chuẩn mực, minh bạch và kiểm chứng được ở mọi khâu.

== Câu hỏi nghiên cứu và tiêu chí nghiệm thu

Để tránh hiện tượng tối ưu hóa kết quả theo kiểu lựa chọn có lợi (*cherry-picking*), nhóm xác lập trước bốn câu hỏi nghiên cứu cốt lõi cùng bộ tiêu chí nghiệm thu định lượng ngay từ đầu dự án:

- *RQ1 (kiểm toán dữ liệu và rò rỉ thời điểm công bố):* dữ liệu đa nguồn về khí đốt, dầu thô, tài chính và thời tiết tồn tại những bất thường thực tế nào, và việc tuân thủ hay vi phạm nguyên tắc căn chỉnh thời điểm công bố (PIT) làm sai lệch sai số dự báo ngoài mẫu bao nhiêu USD/MMBtu?
- *RQ2 (cấu trúc kinh tế lượng và yếu tố chi phối nhân quả):* chuỗi giá Henry Hub có tính dừng, mùa vụ lợi suất hay mùa vụ biến động hay không, và biến ngoại sinh nào thực sự có quan hệ nhân quả Granger đối với biến động giá tháng kế tiếp sau hiệu chỉnh đa kiểm định?
- *RQ3 (so sánh đa trường phái và hiệu quả thị trường):* trên kiểm định cuốn chiếu mở rộng 15 năm (2012–2026), giữa kinh tế lượng thống kê, tuyến tính điều chuẩn, tăng cường độ dốc cây quyết định và học sâu chuỗi thời gian, phương pháp nào hiệu quả nhất trên hai dạng hợp đồng thực tế (giá cuối tháng EOM và giá trung bình tháng), và mô hình nào vượt qua được mốc `no_change` cũng như hợp đồng tương lai `NG=F`?
- *RQ4 (lượng hóa bất định và giá trị quyết định):* liệu hồi quy phân vị bảo giác trực tuyến (CQR) và mô hình biến động GARCH/EWMA có khôi phục được độ phủ thực nghiệm 80% đáng tin cậy và tạo ra giá trị tiết giảm sai số ngân sách mua sắm định lượng cho doanh nghiệp năng lượng hay không?

#figure(
  caption: [Bộ tiêu chí nghiệm thu định lượng chốt trước cho các câu hỏi nghiên cứu.],
  acad-table(
    columns: (10%, 30%, 38%, 22%),
    align: (center, left, left, left),
    [*Mã*], [*Hạng mục đánh giá*], [*Tiêu chí nghiệm thu chốt trước*], [*Phương pháp xác minh*],
    [C1], [Toàn vẹn và chống rò rỉ dữ liệu], [100% dòng thô được kiểm toán có nhãn; không phát sinh rò rỉ tương lai trên toàn bộ 41 đặc trưng], [Kiểm thử tự động `Pytest` và đối chứng PIT vs. chưa dịch trễ],
    [C2], [Cải thiện dự báo điểm EOM], [Mô hình tốt nhất giảm MAE và RMSE so với mốc `no_change` trên 179 tháng, kiểm định DM & CI 95%], [Kiểm định DM-HAC-HLN và tự lấy mẫu theo khối 6 tháng],
    [C3], [Dự báo định hướng biến động], [Độ chính xác dự báo hướng vượt 55% và có ý nghĩa thống kê ($p < 0,05$)], [Kiểm định phi tham số Pesaran–Timmermann],
    [C4], [Giá trị trên hợp đồng trung bình tháng], [Giảm mạnh MAE so với `no_change` ($p < 0,01$) và đánh giá đối chiếu với `NG=F`], [Kiểm định cuốn chiếu trên biến mục tiêu `Monthly Mean`],
    [C5], [Hiệu chuẩn bất định xác suất], [Độ phủ thực nghiệm dải P10–P90 tiệm cận 80% ($75\%$–$85\%$) và giảm tổn thất Pinball so với Gaussian RW], [Đánh giá CQR trực tuyến trên 179 tháng],
    [C6], [Kiểm chứng toán học học sâu], [Mạng GRU tự cài đặt trên `NumPy` khớp đạo hàm số sai phân trung tâm trên 100% tensor ($< 10^(-6)$)], [Kiểm tra đạo hàm số trên 9/9 tensor tham số],
  ),
) <tbl-criteria>

== Tổng quan nghiên cứu liên quan

Nghiên cứu dự báo giá khí đốt tự nhiên phát triển qua ba giai đoạn rõ rệt. Ở giai đoạn đầu, các nhà kinh tế lượng tập trung vào mối quan hệ cấu trúc giữa tồn kho ngầm, chênh lệch nhiệt độ HDD/CDD và cụm biến động giá, tiêu biểu là công trình của Mu @mu2007 sử dụng mô hình GARCH cho thấy cú sốc thời tiết và thông báo tồn kho hàng tuần giải thích phần lớn phương sai có điều kiện của Henry Hub. Ở giai đoạn thứ hai, Baumeister và Kilian @baumeister2015 khẳng định nguyên lý nền tảng trong dự báo giá năng lượng: không một mô hình đơn lẻ nào thống trị mọi chế độ thị trường; sự kết hợp mô hình (*forecast combination*) cùng việc đặt đường cong hợp đồng tương lai làm chuẩn đối sánh là bắt buộc để tránh kết luận lạc quan thái quá.

Trong những năm gần đây, nhiều nghiên cứu áp dụng học máy phi tuyến như rừng ngẫu nhiên, tăng cường độ dốc cây quyết định và mạng hồi quy sâu @su2019 @chen2016 @ke2017 @cho2014. Tuy nhiên, phần lớn các nghiên cứu học máy thuần túy đối diện ba hạn chế kinh điển trên dữ liệu chuỗi thời gian vĩ mô tần suất tháng (số lượng mẫu $N approx 200$–$300$): dễ quá khớp do số chiều đặc trưng cao, bỏ qua độ trễ công bố dữ liệu vĩ mô @kaufman2012, và thiếu kiểm định suy luận đa giả thuyết @diebold1995 @holm1979. @tbl-related tóm tắt vị trí khác biệt của đồ án nhóm 12 so với các hướng tiếp cận tiêu biểu.

#figure(
  caption: [So sánh định vị phương pháp của đồ án với các nghiên cứu tiêu biểu về dự báo giá khí đốt.],
  acad-table(
    columns: (21%, 22%, 22%, 35%),
    align: (left, left, left, left),
    [*Công trình / Nhóm*], [*Phạm vi dữ liệu*], [*Họ mô hình chính*], [*Điểm khác biệt cốt lõi của đồ án nhóm 12*],
    [Mu (2007) @mu2007], [Henry Hub, thời tiết, tồn kho (1997–2005)], [Kinh tế lượng GARCH], [Mở rộng thêm 20 năm dữ liệu (đến 2026) gồm kỷ nguyên LNG và khủng hoảng 2022/2026; so sánh đa họ ML/DL],
    [Baumeister & Kilian (2015) @baumeister2015], [Dầu thô và biến vĩ mô hàng tháng], [VAR, Futures, kết hợp mô hình], [Kế thừa chuẩn so sánh `NG=F` và DM-test, bổ sung cây GBDT, GRU và hồi quy phân vị bảo giác CQR],
    [Su et al. (2019) @su2019], [Giá giao ngay Henry Hub hàng tháng], [SVM, GBM, Gaussian Process], [Khắc phục triệt để rò rỉ PIT (+1m/+3m), đánh giá song song EOM & trung bình tháng, kiểm định Holm–Bonferroni],
    [Đồ án nhóm 12 (2026)], [30 chuỗi từ 3 API công khai (370.660 dòng, 1928–2026)], [4 họ (SARIMAX/GARCH, Linear, GBDT, NumPy GRU) + CQR], [Tái lập 100% không khóa API, 44 ca kiểm thử `Pytest`, giải thích SHAP, mô phỏng kinh tế và bảng điều khiển `Streamlit`],
  ),
) <tbl-related>

== Đóng góp chính và phân công thực hiện

Đồ án đóng góp một quy trình khoa học dữ liệu đầu–cuối hội tụ cả chiều sâu nghiên cứu lẫn tính hoàn thiện kỹ thuật phần mềm:

+ *Hệ sinh thái thu thập và kiểm toán dữ liệu minh bạch:* thu thập tự động 30 chuỗi từ FRED, Yahoo Finance và NOAA NCEI kèm chữ ký kiểm tra toàn vẹn `SHA-256`, kiểm toán từng dòng thô, đối chiếu chéo 4 cặp nguồn độc lập và dịch trễ công bố PIT nghiêm ngặt.
+ *Khung thực nghiệm bốn trường phái có kiểm định thống kê chặt chẽ:* đối sánh công bằng 11 cấu hình trên 179 tháng cuốn chiếu, kết hợp tự cài đặt mạng GRU bằng thuần `NumPy` có kiểm chứng đạo hàm số BPTT và hiệu chuẩn khoảng dự báo phi tham số CQR.
+ *Phát hiện thực nghiệm giàu tính ứng dụng và trung thực khoa học:* phân tách rõ ràng tính hiệu quả thị trường trên giá giao ngay EOM so với lợi thế vượt trội (-27,3% MAE) trên giá trung bình tháng của hợp đồng công nghiệp, đồng thời định lượng trực tiếp sai lệch ảo do rò rỉ tương lai.
+ *Hệ thống hỗ trợ ra quyết định và đảm bảo chất lượng phần mềm:* xây dựng ứng dụng tương tác 4 thẻ bằng `Streamlit` (tích hợp mô phỏng kịch bản *What-If*) cùng bộ 44 ca kiểm thử tự động `Pytest` kiểm soát mọi quy tắc toán học và chống rò rỉ.

@tbl-work phân công trách nhiệm cụ thể giữa bốn thành viên của nhóm 12.

#figure(
  caption: [Phân công công việc chi tiết giữa các thành viên nhóm 12.],
  acad-table(
    columns: (24%, 13%, 43%, 20%),
    align: (left, center, left, left),
    [*Thành viên*], [*MSSV*], [*Hạng mục phụ trách chính*], [*Sản phẩm đầu ra*],
    [Lê Hoàng Ánh Nguyệt], [2023xxxx], [Tích hợp API FRED, Yahoo Finance, NOAA NCEI; sinh `manifest.json` và đối chiếu chéo đa nguồn; viết Chương 1–2], [`src/collect.py`, `data/raw/manifest.json`],
    [Lê Ngọc Mai], [20236043], [Thiết kế bộ luật kiểm toán dữ liệu, dịch trễ PIT, xử lý lỗ hổng 2004; phân tích EDA kinh tế lượng; viết bộ kiểm thử `Pytest`; viết Chương 4 & 6], [`src/clean.py`, `src/eda.py`, `tests/`],
    [Hoàng Khánh Trình], [2023xxxx], [Kỹ nghệ 41 đặc trưng nhân quả; cài đặt 4 họ mô hình, `NumPy GRU` (BPTT), CQR, SHAP, kiểm định DM/PT/Holm và phân tích sâu; viết Chương 3 & 5], [`src/features.py`, `src/gru_numpy.py`, `src/model.py`, `src/deep_analysis.py`],
    [Lê Hoàng Phương Linh], [2023xxxx], [Thiết kế chuẩn biểu đồ vector `SVG`, xây dựng bảng điều khiển `Streamlit` 4 thẻ + kịch bản *What-If*, mô phỏng kinh tế và biên tập báo cáo song ngữ `Typst`], [`src/plot_style.py`, `app.py`, `src/extra_figures.py`, `main_vi.typ`, `main.typ`],
  ),
) <tbl-work>

// ============================================================================
// CHƯƠNG 2. PHÂN TÍCH YÊU CẦU HỆ THỐNG
// ============================================================================
= Phân tích yêu cầu hệ thống

== Tác nhân và mô hình ca sử dụng

Hệ thống dự báo và hỗ trợ quyết định giá khí đốt tự nhiên Henry Hub không chỉ phục vụ mục tiêu nghiên cứu hàn lâm mà còn hướng đến quy trình vận hành thực tế của các bộ phận quản trị rủi ro và mua sắm năng lượng. Dựa trên nhu cầu sử dụng, hệ thống xác định ba nhóm tác nhân (*actors*) tương tác với năm ca sử dụng chính (*use cases*, `UC1`–`UC5`) như minh họa tại @fig-usecase:

- *Nhà khoa học dữ liệu / Nghiên cứu viên:* vận hành toàn bộ chuỗi thu thập – kiểm toán (`UC1`), chẩn đoán kinh tế lượng (`UC2`), chạy kiểm định cuốn chiếu đa phương pháp (`UC3`) và kiểm tra giải thích đặc trưng SHAP (`UC4`).
- *Chuyên viên quản trị rủi ro và mua sắm năng lượng:* theo dõi biến động thị trường (`UC2`), tra cứu dự báo tháng kế tiếp kèm dải bất định P10–P90 và độ biến động GARCH (`UC4`), đồng thời chạy các kịch bản giả định *What-If* để đánh giá mức độ chịu đựng của ngân sách mua khí (`UC5`).
- *Bộ lập lịch tự động / Hệ thống kiểm thử liên tục (Cron / CI):* kích hoạt định kỳ việc đồng bộ dữ liệu cuối tháng (`UC1`) và tái huấn luyện cuốn chiếu (`UC3`) kèm chạy tự động bộ kiểm thử hồi quy chất lượng.

#figure(
  image("figures/21_use_case_diagram.svg", width: 96%),
  caption: [Sơ đồ ca sử dụng (UML Use Case) của hệ thống dự báo và hỗ trợ quyết định giá khí đốt Henry Hub.],
) <fig-usecase>

@tbl-uc tóm tắt đặc tả điều kiện tiền đề, luồng xử lý và kết quả đầu ra của từng ca sử dụng.

#figure(
  caption: [Đặc tả tóm tắt năm ca sử dụng cốt lõi của hệ thống (`UC1`–`UC5`).],
  acad-table(
    columns: (7%, 20%, 20%, 27%, 26%),
    align: (center, left, left, left, left),
    [*Mã*], [*Tên ca sử dụng*], [*Tác nhân chính*], [*Luồng xử lý cốt lõi*], [*Đầu ra xác minh*],
    [UC1], [Thu thập API và kiểm toán PIT], [Nhà KHDL, Bộ lập lịch], [Tải 30 chuỗi từ FRED, Yahoo, NOAA; kiểm tra SHA-256; gán nhãn từng dòng; dịch trễ PIT], [`manifest.json`, `monthly.csv`, `audit.csv`],
    [UC2], [Chẩn đoán kinh tế lượng và EDA], [Nhà KHDL, Chuyên viên rủi ro], [Chạy kiểm định ADF/KPSS, ARCH-LM, Kruskal–Wallis, Granger, VIF; xuất 9 biểu đồ vector], [9 bảng thống kê, Hình `01`–`09`],
    [UC3], [Kiểm định cuốn chiếu và hiệu chuẩn CQR], [Nhà KHDL, Bộ lập lịch], [Tạo 41 đặc trưng nhân quả; chạy 179 bước cuốn chiếu cho 4 họ mô hình + CQR trực tuyến + DM/PT/Holm], [`backtest.csv`, `probabilistic_results.csv`, Hình `10`–`19`],
    [UC4], [Dự báo trực tiếp và giải thích SHAP], [Chuyên viên rủi ro, Nhà KHDL], [Tải bản ghi cuối tháng mới nhất; sinh dự báo điểm, P10–P90, GARCH vol và đóng góp TreeSHAP], [`live_forecast.json`, Thẻ 3–4 trên `Streamlit`],
    [UC5], [Mô phỏng cú sốc giả định *What-If*], [Chuyên viên rủi ro], [Điều chỉnh trực tiếp thanh trượt `futures_basis`, lợi suất tháng trước, tỷ số dầu/khí và độ biến động], [Bảng `whatif_scenarios.csv`, Hình `16`, đồ thị tương tác],
  ),
) <tbl-uc>

== Yêu cầu chức năng và phi chức năng

Để đảm bảo khả năng truy xuất ngược từ yêu cầu đến mã nguồn và kết quả kiểm chứng ở Chương 7, hệ thống chuẩn hóa sáu yêu cầu chức năng (`FR-01` đến `FR-06`) và năm yêu cầu phi chức năng (`NFR-01` đến `NFR-05`) tại @tbl-reqs.

#figure(
  caption: [Ma trận yêu cầu chức năng (FR) và yêu cầu phi chức năng (NFR) của hệ thống.],
  acad-table(
    columns: (11%, 24%, 43%, 22%),
    align: (center, left, left, left),
    [*Mã*], [*Nhóm yêu cầu*], [*Mô tả chi tiết yêu cầu*], [*Tiêu chuẩn nghiệm thu*],
    [FR-01], [Thu thập tự động không khóa API], [Tự động tải đầy đủ 30 chuỗi từ FRED, Yahoo Finance và NOAA NCEI chỉ bằng một lệnh duy nhất], [Chạy thành công không cần biến môi trường khóa bí mật],
    [FR-02], [Kiểm toán dữ liệu không xóa ngầm], [Mọi bản ghi thô phải được phân loại lý do giữ/loại; bảo toàn các cú sốc thực tế như WTI âm], [Tổng các nhóm nhãn bằng đúng 370.660 dòng thô],
    [FR-03], [Căn chỉnh PIT chống rò rỉ], [Tự động dịch trễ +1 tháng (vĩ mô/thời tiết/khí EU) và +3 tháng (GDP); loại bỏ tháng dở dang], [Vượt qua các kiểm thử chống rò rỉ trong `test_pipeline.py`],
    [FR-04], [Mô hình hóa đa trường phái], [Hỗ trợ đồng thời thống kê, tuyến tính điều chuẩn, cây GBDT, học sâu GRU thuần `NumPy` và CQR], [Xuất đầy đủ dự báo 179 tháng và kiểm định DM/PT/Holm],
    [FR-05], [Giải thích mô hình và mô phỏng kịch bản], [Cung cấp mức đóng góp đặc trưng SHAP và bộ mô phỏng *What-If* cập nhật dự báo tức thời], [Cập nhật dự báo $< 100$ ms khi kéo thanh trượt],
    [FR-06], [Giao diện trực quan tương tác], [Cung cấp ứng dụng web `Streamlit` gồm 4 thẻ: thị trường/kiểm toán, EDA, kiểm định, dự báo & *What-If*], [Vượt qua kiểm thử giao diện tự động `AppTest` không ngoại lệ],
    [NFR-01], [Tính tái lập tuyệt đối], [Cố định hạt giống ngẫu nhiên (`SEED = 42`), ghi nhận `SHA-256` dữ liệu thô và khóa phiên bản thư viện], [Tái lập giống hệt kết quả giữa các lần chạy độc lập],
    [NFR-02], [Hiệu năng suy luận], [Độ trễ suy luận 1 tháng của các mô hình sản xuất dưới 50 ms; toàn bộ kiểm định cuốn chiếu dưới 5 phút], [Đo kiểm thực tế bằng `system_benchmarks.csv`],
    [NFR-03], [Độ chính xác số học], [Đạo hàm giải tích BPTT của mạng GRU tự cài đặt phải khớp sai phân trung tâm dưới ngưỡng $10^(-6)$], [Sai số tối đa đạt $1,40 times 10^(-9)$ trên 9/9 tensor],
    [NFR-04], [Tính mô-đun và khả năng bảo trì], [Tách biệt rõ tầng thu thập, làm sạch, đặc trưng, đánh giá, mô hình và giao diện (kiến trúc DAG 3 tầng)], [Không có vòng lặp nhập khẩu giữa các mô-đun `src/`],
    [NFR-05], [Chất lượng đồ họa khoa học], [Mọi biểu đồ xuất song song định dạng vector `SVG` và `PNG` sắc nét, thống nhất bảng màu tương phản cao], [Đủ 22 biểu đồ vector `SVG` vượt ngưỡng dung lượng],
  ),
) <tbl-reqs>

== Đặc tả dữ liệu đa nguồn và luồng biến đổi

Khác với nhiều hệ thống chỉ dựa vào một chuỗi giá lịch sử đơn biến, đồ án xây dựng kho dữ liệu đa chiều gồm *30 chuỗi thời gian* (tổng cộng *370.660 dòng thô*) từ ba nguồn công khai chính thống, trải dài từ năm 1928 đến tháng 12/2026 trên bốn tần suất gốc khác nhau. @tbl-sources tổng hợp chi tiết phạm vi, số lượng bản ghi và độ trễ công bố thực tế của từng nhóm nguồn.

#figure(
  caption: [Tổng hợp 30 chuỗi dữ liệu thô từ ba nguồn API công khai và quy tắc dịch trễ thời điểm công bố (PIT).],
  compact-table(
    columns: (14%, 10%, 11%, 33%, 14%, 18%),
    align: (left, center, right, left, center, center),
    [*Nguồn API*], [*Số chuỗi*], [*Số dòng thô*], [*Các nhóm biến tiêu biểu*], [*Tần suất gốc*], [*Độ trễ PIT áp dụng*],
    [FRED (St. Louis Fed)], [18], [140.992], [Henry Hub ngày (`DHHNGSP`) & tháng (`MHHNGSP`), dầu WTI/Brent, khí EU (`PNGASEUUSDM`), sản lượng khí, CPI, thất nghiệp, GDP, lãi suất Fed/10Y, VIX, chỉ số USD, tồn kho/phân phối], [Ngày, tuần, tháng, quý], [0 tháng (thị trường); +1 tháng (vĩ mô/EU); +3 tháng (GDP)],
    [Yahoo Finance], [9], [228.339], [Hợp đồng tương lai khí (`NG=F`), WTI (`CL=F`), Brent (`BZ=F`), S&P 500 (`^GSPC`), VIX (`^VIX`), cổ phiếu/ETF năng lượng (`UNG`, `XLE`, `EQT`, `LNG`)], [Ngày giao dịch], [0 tháng (đóng cửa cuối tháng)],
    [NOAA NCEI], [3], [1.329], [Chỉ số ngày độ sưởi ấm (`us_hdd`), ngày độ làm mát (`us_cdd`) và nhiệt độ trung bình toàn Hoa Kỳ (`us_tavg`)], [Tháng (từ 1990)], [+1 tháng (công bố đầu tháng sau)],
    [*Tổng cộng*], [*30*], [*370.660*], [*Đa biến: giá năng lượng, đường cong kỳ hạn, thời tiết, tài chính và vĩ mô*], [*4 tần suất*], [*Chuẩn PIT không rò rỉ*],
  ),
) <tbl-sources>

Quá trình thu hẹp và chắt lọc dữ liệu từ tầng thô đến tập kiểm định cuốn chiếu diễn ra qua sáu cột mốc xác định hoàn toàn, được tóm tắt tại @tbl-dataflow nhằm đảm bảo tính minh bạch tuyệt đối về kích thước mẫu ở từng bước.

#figure(
  caption: [Luồng biến đổi kích thước tập dữ liệu qua các giai đoạn của pipeline (từ 370.660 dòng thô đến 179 tháng kiểm thử).],
  acad-table(
    columns: (10%, 24%, 22%, 44%),
    align: (center, left, right, left),
    [*Giai đoạn*], [*Tệp / Bảng trung gian*], [*Kích thước*], [*Quy tắc chuyển đổi chính*],
    [Bước 1], [`data/raw/*.csv` + `manifest.json`], [370.660 dòng (30 tệp)], [Tải nguyên trạng từ 3 API công khai, lưu dấu vết `SHA-256`],
    [Bước 2], [`reports/tables/cleaning_log.csv`], [241.288 giữ lại (65,1%)], [Loại 118.573 dòng ngoài phạm vi hiệu lực và 10.799 ngày lễ/trống],
    [Bước 3], [`data/processed/daily.csv`], [33.117 ngày $times$ 28 cột], [Hợp nhất trục ngày làm việc chung (1928–2026); giữ nguyên WTI âm],
    [Bước 4], [`data/processed/monthly.csv`], [1.187 tháng $times$ 36 cột], [Tổng hợp cuối tháng + trung bình tháng; nối 1 tháng 03/2004; dịch trễ PIT; bỏ tháng dở dang],
    [Bước 5], [Tập đặc trưng nhân quả], [249 tháng $times$ 41 đặc trưng], [Giai đoạn đầy đủ mọi nguồn (02/2006–10/2026); giữ riêng dòng cuối 11/2026 cho dự báo trực tiếp],
    [Bước 6], [Tập kiểm định cuốn chiếu], [179 tháng (01/2012–11/2026)], [Huấn luyện khởi tạo tối thiểu 70 tháng (2006–2011), mở rộng dần từng tháng],
  ),
) <tbl-dataflow>

// ============================================================================
// CHƯƠNG 3. CƠ SỞ LÝ THUYẾT VÀ PHƯƠNG PHÁP LUẬN
// ============================================================================
= Cơ sở lý thuyết và phương pháp luận

== Định nghĩa bài toán và biến mục tiêu kép

Chuỗi mức giá giao ngay Henry Hub $P_t$ không dừng về trung bình và sở hữu phương sai thay đổi mạnh theo mức giá (khi giá ở mức 8 USD/MMBtu, dao động tuyệt đối lớn hơn nhiều lần so với khi giá ở mức 2 USD/MMBtu). Để ổn định phương sai, đảm bảo tính dừng và tính đối xứng giữa các cú tăng – giảm giá, bài toán được mô hình hóa theo *lợi suất logarit một tháng kế tiếp*:

$ y_(t+1) = ln ( P_(t+1) / P_t ) $ <eq-logret>

Sau khi mô hình tạo ra dự báo lợi suất logarit $hat(y)_(t+1)$, mức giá dự báo được quy đổi ngược về đơn vị tiền tệ USD/MMBtu nhằm đánh giá trực quan và tính toán giá trị kinh tế:

$ hat(P)_(t+1) = P_t dot exp ( "clip"(hat(y)_(t+1), -0,75, 0,75) ) $ <eq-invprice>

Ngưỡng cắt bảo vệ $[-0,75; 0,75]$ tương ứng biên độ dao động một tháng từ $-52,8\%$ đến $+111,7\%$, giúp ngăn hiện tượng ngoại suy nổ hàm mũ của các mô hình tuyến tính khi gặp biến ngoại sinh cực đoan mà không làm sai lệch bất kỳ tháng bình thường nào.

Điểm thiết kế quan trọng của đồ án là xây dựng *hai biến mục tiêu song song* tương ứng hai chuẩn thanh toán thực tế trên thị trường năng lượng:
+ *Giá giao ngay cuối tháng (EOM Spot):* $P_t^("EOM")$ là giá giao ngay ngày giao dịch cuối cùng của tháng $t$. Chuỗi này nhạy cảm tối đa với nhiễu thời tiết tức thời vào những ngày cuối tháng và phản ánh bài toán định giá giao dịch ngắn hạn.
+ *Giá trung bình tháng (Monthly Mean):* $P_t^("Mean") = 1/n_t sum_(d in t) P_d$ là bình quân số học mọi phiên giao dịch trong tháng $t$, tương ứng trực tiếp với cơ chế thanh toán hợp đồng mua sắm khí đốt của các nhà máy điện và doanh nghiệp phân phối công nghiệp.

== Kỹ nghệ 41 đặc trưng nhân quả theo 5 nhóm nghiệp vụ

Toàn bộ *41 đặc trưng* tại cuối tháng $t$ được tính toán nghiêm ngặt chỉ từ thông tin đã công bố đến hết ngày cuối tháng $t$ (tức thuộc tập thông tin $cal(F)_t$). Không có bất kỳ phép chuẩn hóa, tính trung bình mùa vụ hay nội suy nào sử dụng dữ liệu tương lai.

Đặc biệt, hai tín hiệu miền năng lượng có sức mạnh giải thích lớn nhất được định nghĩa như sau:
- *Chênh lệch giao ngay–tương lai (`futures_basis`):* đo lường trạng thái bù hoãn mua (*contango*, dương) hoặc bù hoãn bán (*backwardation*, âm) của đường cong kỳ hạn NYMEX tại cuối tháng $t$:
$ "basis"_t = ln ( F_t^("NG=F") / P_t^("EOM") ) $ <eq-basis>
Khi thời tiết lạnh đột ngột đẩy giá giao ngay $P_t^("EOM")$ tăng vọt vượt xa giá kỳ hạn tháng kế tiếp $F_t^("NG=F")$, chỉ số $"basis"_t$ mang giá trị âm sâu, tạo tín hiệu đảo chiều về trung bình (*mean reversion*) cực kỳ rõ nét cho tháng $t+1$.
- *Bất thường mùa vụ nhân quả (HDD/CDD anomaly):* tại tháng lịch $m(t) in {1, ..., 12}$, dị thường nhiệt độ được tính bằng độ lệch so với trung bình trượt chỉ của các năm quá khứ cùng tháng lịch $m$ (tối thiểu 3 năm quá khứ):
$ "HDD_anom"_t = "HDD"_(t-1)^("PIT") - 1/(|cal(H)_t|) sum_(s in cal(H)_t) "HDD"_(s-1)^("PIT"), quad cal(H)_t = {s < t : m(s) = m(t)} $ <eq-hdd>

@tbl-features tổng hợp đầy đủ 5 nhóm đặc trưng và 7 tổ hợp thử nghiệm loại trừ (*ablation subsets*) được đánh giá xuyên suốt Chương 5.

#figure(
  caption: [Cấu trúc 41 đặc trưng nhân quả chia theo 5 nhóm nghiệp vụ miền năng lượng và vĩ mô.],
  acad-table(
    columns: (17%, 9%, 44%, 30%),
    align: (left, center, left, left),
    [*Nhóm đặc trưng*], [*Số biến*], [*Thành phần đặc trưng chính*], [*Cơ sở kinh tế lượng*],
    [G1: Động lượng & mùa vụ khí (`gas`)], [11], [Lợi suất logarit 1/2/3/6/12 tháng, độ lệch so với MA6/MA12, độ biến động thực hiện 1/3 tháng, mã hóa chu kỳ tháng `sin`/`cos`], [Phản ánh quán tính, đảo chiều ngắn hạn, cụm biến động và chu kỳ bơm–rút kho],
    [G2: Đường cong kỳ hạn (`futures`)], [4], [`futures_basis`, thay đổi `basis` 1 tháng, lợi suất hợp đồng tương lai `NG=F` 1 tháng và 3 tháng], [Tổng hợp kỳ vọng thị trường về cung–cầu và thời tiết tương lai],
    [G3: Cơ bản & thời tiết (`fundamentals`)], [6], [Bất thường HDD/CDD nhân quả (PIT +1m), nhiệt độ trung bình, lợi suất giá khí Châu Âu TTF/EU (PIT +1m), phân phối/tiêu thụ khí], [Động lực cầu sưởi ấm/làm mát và kéo giá từ thị trường LNG Châu Âu],
    [G4: Liên thị trường dầu thô (`oil`)], [6], [Tỷ số logarit dầu/khí (`oil_gas_log_ratio`), lợi suất WTI 1/3 tháng, lợi suất Brent 1 tháng, chênh lệch WTI–Brent, độ biến động dầu], [Cân bằng thay thế nhiên liệu công nghiệp và sản lượng khí đồng hành],
    [G5: Vĩ mô & tài chính (`macro_fin`)], [14], [Chỉ số sợ hãi VIX, lợi suất S&P 500, cổ phiếu/ETF năng lượng (`XLE`, `UNG`, `EQT`, `LNG`), chỉ số USD, lãi suất Fed/10Y, độ dốc đường cong lợi suất, CPI (+1m), thất nghiệp (+1m), GDP (+3m)], [Điều kiện thanh khoản vĩ mô, chu kỳ sản xuất công nghiệp và tâm lý rủi ro],
  ),
) <tbl-features>

== Cơ sở toán học bốn trường phái mô hình và hiệu chuẩn bất định

Hệ thống đối sánh có kiểm soát bốn họ phương pháp đại diện cho bốn giả định cấu trúc hoàn toàn khác nhau về cơ chế sinh dữ liệu, cùng hai mốc cơ sở tiêu chuẩn (`no_change` dự báo $hat(y)_(t+1) = 0$ và `market_futures` đặt $hat(P)_(t+1) = F_t^("NG=F")$).

=== Trường phái thống kê kinh tế lượng: SARIMAX và GARCH(1,1)-t

*Mô hình SARIMAX(1,0,0) có biến ngoại sinh:* mô tả lợi suất logarit tháng kế tiếp như tổ hợp tuyến tính của sáu biến ngoại sinh cốt lõi $bold(x)_t$ (đã chuẩn hóa nhân quả trong từng cửa sổ) cộng thành phần sai số tự hồi quy bậc một:

$ y_(t+1) = c + bold(beta)^top bold(x)_t + u_(t+1), quad u_(t+1) = phi_1 u_t + epsilon_(t+1), quad epsilon_(t+1) ~ cal(N)(0, sigma^2) $ <eq-sarimax>

Tham số $(c, bold(beta), phi_1, sigma^2)$ được ước lượng bằng phương pháp hợp lý cực đại (MLE) có cập nhật định kỳ mỗi 6 tháng và lọc Kalman trực tuyến giữa các kỳ tái ước lượng.

*Mô hình độ biến động GARCH(1,1)-t và EWMA:* nhằm dự báo độ biến động thực hiện tháng kế tiếp và nắm bắt hiện tượng đuôi dày @bollerslev1986, đồ án ước lượng mô hình GARCH(1,1) với nhiễu tuân theo phân phối Student-$t$ ($nu$ bậc tự do):

$ sigma_t^2 = omega + alpha_1 epsilon_(t-1)^2 + beta_1 sigma_(t-1)^2, quad epsilon_t = sigma_t z_t, quad z_t ~ t_nu(0, 1) $ <eq-garch>

Mô hình GARCH(1,1)-t được đối sánh song song với bộ lọc trung bình trượt hàm mũ chuẩn quản trị rủi ro RiskMetrics EWMA ($lambda = 0,94$): $hat(sigma)_t^2 = lambda hat(sigma)_(t-1)^2 + (1 - lambda) r_(t-1)^2$.

=== Trường phái tuyến tính bền vững và điều chuẩn: ElasticNet, Huber và Ridge

Trên tập mẫu tháng quy mô nhỏ ($N approx 70$–$248$) nhưng có nhiều ngoại lai cực đoan, hồi quy bình phương tối thiểu thông thường (OLS) chịu rủi ro quá khớp và bị kéo lệch bởi vài cú sốc lớn. Đồ án kết hợp hai cơ chế phòng vệ:

- *Điều chuẩn hỗn hợp ElasticNet* @zou2005 kết hợp phạt $L_1$ (chọn lọc đặc trưng thưa) và $L_2$ (ổn định đa cộng tuyến giữa các biến tương quan cao như WTI và Brent):
$ min_(bold(w), b) frac(1, 2n) sum_(i=1)^n (y_i - bold(w)^top bold(x)_i - b)^2 + alpha [ rho norm(bold(w))_1 + frac(1 - rho, 2) norm(bold(w))_2^2 ] $ <eq-enet>
- *Hồi quy bền vững Huber* @huber1964 thay hàm mất mát bình phương bằng hàm mất mát bậc hai trong vùng sai số nhỏ $|r| <= delta$ và tuyến tính ở vùng đuôi $|r| > delta$ (mặc định $delta = 1,35$, phạt $L_2$ với $alpha = 10,0$):
$ L_delta (r) = cases(frac(1, 2) r^2 & "nếu" |r| <= delta, delta (|r| - frac(1, 2) delta) & "nếu" |r| > delta) $ <eq-huber>

Hàm mất mát Huber đóng vai trò như bộ giảm chấn tự nhiên: một cú sốc cực đoan như bão băng Uri 2021 chỉ tạo ra đạo hàm bị chặn bởi $plus.minus delta$, không thể phá vỡ hệ số hồi quy học được từ hàng trăm tháng bình thường.

=== Trường phái cây quyết định phi tuyến: Random Forest, LightGBM và XGBoost

Để nắm bắt các tương tác phi tuyến bậc cao (chẳng hạn tác động của độ lệch `futures_basis` khuếch đại mạnh hơn khi độ biến động `gas_volatility` đang cao trong mùa đông), đồ án triển khai ba mô hình tập hợp cây gồm `Random Forest` (tiêu chuẩn sai số tuyệt đối $L_1$, @breiman2001), `LightGBM` @ke2017 và `XGBoost` @chen2016. Khác với cấu hình mặc định dễ quá khớp trên dữ liệu nhỏ, toàn bộ cây GBDT được điều chuẩn chặt theo nguyên tắc độ sâu nông (`max_depth = 3`, `num_leaves = 7`, `min_child_samples = 15`, `reg_lambda = 5,0`) và huấn luyện trực tiếp với hàm mục tiêu bền vững Pseudo-Huber. Ngoài ra, mô hình kết hợp `ensemble_top3` lấy trung bình đều ba đại diện có cơ chế sai số bổ trợ (`ElasticNet`, `Huber` và `LightGBM-Huber`) theo khuyến nghị của Baumeister và Kilian @baumeister2015.

=== Trường phái học sâu chuỗi thời gian: mạng GRU thuần NumPy với BPTT

Nhằm đánh giá khách quan năng lực của học sâu trên bài toán chuỗi thời gian cỡ nhỏ mà vẫn làm chủ hoàn toàn cơ sở toán học bên dưới, nhóm tự cài đặt hoàn chỉnh bộ hồi quy chuỗi *Gated Recurrent Unit (GRU)* @cho2014 bằng thuần thư viện `NumPy` (`src/gru_numpy.py`), không phụ thuộc vào khung tính toán tự động đạo hàm bên ngoài.

Với cửa sổ đầu vào gồm $L$ tháng liên tiếp $bold(X) = (bold(x)_1, ..., bold(x)_L)$, tại mỗi bước thời gian $tau = 1, ..., L$, trạng thái ẩn $bold(h)_tau in RR^H$ được cập nhật thông qua cổng cập nhật $bold(z)_tau$ và cổng đặt lại $bold(r)_tau$:

$ bold(z)_tau = sigma(bold(W)_z bold(x)_tau + bold(U)_z bold(h)_(tau-1) + bold(b)_z), quad bold(r)_tau = sigma(bold(W)_r bold(x)_tau + bold(U)_r bold(h)_(tau-1) + bold(b)_r) $ <eq-gru-gates>

$ tilde(bold(h))_tau = tanh(bold(W)_h bold(x)_tau + bold(U)_h (bold(r)_tau circle.tiny bold(h)_(tau-1)) + bold(b)_h), quad bold(h)_tau = (1 - bold(z)_tau) circle.tiny bold(h)_(tau-1) + bold(z)_tau circle.tiny tilde(bold(h))_tau $ <eq-gru-state>

Đầu ra dự báo lợi suất logarit $hat(y) = bold(w)_o^top bold(h)_L + b_o$ được tối ưu hóa bằng hàm mất mát Huber kết hợp suy giảm trọng số $L_2$, cắt chuẩn đạo hàm (*gradient clipping*) và thuật toán tối ưu `Adam` với cơ chế dừng sớm trên tập thẩm định theo đúng thứ tự thời gian (15% cuối của cửa sổ huấn luyện). Thuật toán 1 mô tả chính xác quá trình lan truyền thuận và lan truyền ngược theo thời gian (BPTT) được cài đặt và kiểm chứng đạo hàm số.

#algo-box(
  label-prefix: "Thuật toán",
  number: 1,
  title: "Lan truyền thuận và lan truyền ngược theo thời gian (BPTT) cho mạng GRU trên NumPy",
)[
  *Đầu vào:* chuỗi đầu vào $bold(X) in RR^(N times L times D)$, nhãn $bold(y) in RR^N$, tập 9 tham số $Theta = {bold(W)_z, bold(U)_z, bold(b)_z, bold(W)_r, bold(U)_r, bold(b)_r, bold(W)_h, bold(U)_h, bold(b)_h, bold(w)_o, b_o}$, ngưỡng Huber $delta$, hệ số phạt $lambda$. \
  *Đầu ra:* giá trị mất mát $cal(L)$ và đạo hàm giải tích $nabla_Theta cal(L)$. \
  1. Khởi tạo $bold(h)_0 arrow.l bold(0)$; lưu bộ đệm trung gian cho từng bước $tau = 1, ..., L$. \
  2. *Với* $tau = 1$ *đến* $L$ *thực hiện:* tính $bold(z)_tau, bold(r)_tau, tilde(bold(h))_tau, bold(h)_tau$ theo @eq-gru-gates và @eq-gru-state. \
  3. Tính dự báo $hat(y) = bold(h)_L bold(w)_o + b_o$, sai số $e = hat(y) - bold(y)$ và đạo hàm tầng ra $g_y = 1/N dot "clip"(e, -delta, delta)$. \
  4. Tính $nabla_(bold(w)_o) cal(L) = bold(h)_L^top g_y + lambda bold(w)_o$, $nabla_(b_o) cal(L) = sum g_y$, khởi tạo $bold(d)_h arrow.l g_y bold(w)_o^top$. \
  5. *Với* $tau = L$ *giảm về* $1$ *thực hiện:* \
  #h(1.4em) a. $bold(d)_(tilde(h)) = bold(d)_h circle.tiny bold(z)_tau circle.tiny (1 - tilde(bold(h))_tau^2)$ \
  #h(1.4em) b. $bold(d)_z = bold(d)_h circle.tiny (tilde(bold(h))_tau - bold(h)_(tau-1)) circle.tiny bold(z)_tau circle.tiny (1 - bold(z)_tau)$ \
  #h(1.4em) c. $bold(d)_r = (bold(d)_(tilde(h)) bold(U)_h^top) circle.tiny bold(h)_(tau-1) circle.tiny bold(r)_tau circle.tiny (1 - bold(r)_tau)$ \
  #h(1.4em) d. Cộng dồn đạo hàm cho $(bold(W)_z, bold(U)_z, bold(b)_z)$, $(bold(W)_r, bold(U)_r, bold(b)_r)$ và $(bold(W)_h, bold(U)_h, bold(b)_h)$. \
  #h(1.4em) e. Lan truyền trạng thái ngược: $bold(d)_h arrow.l bold(d)_h circle.tiny (1 - bold(z)_tau) + bold(d)_z bold(U)_z^top + bold(d)_r bold(U)_r^top + (bold(d)_(tilde(h)) bold(U)_h^top) circle.tiny bold(r)_tau$. \
  6. Cộng thành phần đạo hàm suy giảm trọng số $lambda bold(W)$ và cắt chuẩn toàn cục tại ngưỡng $5,0$. \
  7. *Trả về* $(cal(L), nabla_Theta cal(L))$.
]

=== Hồi quy phân vị bảo giác trực tuyến (Online CQR)

Các mô hình hồi quy phân vị cây quyết định (`LightGBM` tối ưu hàm mất mát Pinball cho các mức phân vị $q in {0,10; 0,50; 0,90}$) thường tạo ra khoảng dự báo quá hẹp ngoài mẫu do hiện tượng quá khớp mẫu nhỏ. Đồ án áp dụng phương pháp *hồi quy phân vị bảo giác trực tuyến (Online CQR)* @romano2019: tại mỗi tháng kiểm thử $t$, tính điểm không tương thích quá khứ của cửa sổ hiệu chuẩn gần nhất $W = 48$ tháng:

$ s_j = max ( hat(q)_(0,10)(bold(x)_j) - y_j, space y_j - hat(q)_(0,90)(bold(x)_j) ) $ <eq-cqr-score>

Bổ chính hiệu chuẩn $Q_t$ được lấy tại phân vị bậc $(1 - alpha_c)(1 + 1/W)$ (với mức phủ mục tiêu $1 - alpha_c = 0,80$) của tập ${s_j}$ hoàn toàn thuộc quá khứ $j < t$, tạo nên dải dự báo đã hiệu chuẩn:

$ cal(C)_t = [ hat(q)_(0,10)(bold(x)_t) - Q_t, space hat(q)_(0,90)(bold(x)_t) + Q_t ] $ <eq-cqr-band>

Cơ chế này đảm bảo hoàn toàn phi tham số (không giả định sai số tuân theo phân phối chuẩn) và tự động mở rộng khoảng bất định khi thị trường bước vào giai đoạn khủng hoảng.

== Giao thức kiểm định cuốn chiếu và suy luận thống kê

Tuyệt đối không sử dụng chia ngẫu nhiên (*random K-fold*) cho chuỗi thời gian vì sẽ gây rò rỉ cấu trúc tương lai vào tập huấn luyện @hyndman2021. Đồ án áp dụng giao thức *kiểm định cuốn chiếu cửa sổ mở rộng (expanding-window walk-forward)* gồm 179 bước độc lập từ tháng 01/2012 đến tháng 11/2026 như mô tả tại Thuật toán 2.

#algo-box(
  label-prefix: "Thuật toán",
  number: 2,
  title: "Kiểm định cuốn chiếu cửa sổ mở rộng và hiệu chuẩn CQR trực tuyến (179 tháng)",
)[
  *Đầu vào:* tập dữ liệu nhân quả $cal(D) = {(bold(x)_t, y_(t+1), P_t, P_(t+1))}_(t=1)^249$; mốc kiểm thử `TEST_START = 2012-01-31` ($t_0 = 71$); cửa sổ hiệu chuẩn CQR $W = 48$. \
  *Đầu ra:* chuỗi dự báo điểm $hat(P)_(t+1)$, dải xác suất $[L_(t+1), U_(t+1)]$ và bảng kiểm định thống kê. \
  1. Khởi tạo bộ đệm điểm không tương thích quá khứ $cal(S) arrow.l emptyset$. \
  2. *Với* mỗi chỉ số thời gian $t = t_0, t_0 + 1, ..., 249$ *thực hiện:* \
  #h(1.4em) a. Tách tập huấn luyện strictly-past $cal(D)_"tr" = {(bold(x)_k, y_(k+1)) : k < t}$. \
  #h(1.4em) b. Khớp bộ chuẩn hóa `StandardScaler` chỉ trên $cal(D)_"tr"$ (tuyệt đối không dùng $bold(x)_t$). \
  #h(1.4em) c. Huấn luyện các mô hình (Linear, GBDT, SARIMAX, GRU, Quantile LGBM) trên $cal(D)_"tr"$. \
  #h(1.4em) d. Sinh dự báo điểm $hat(y)_(t+1)$ và phân vị thô $(hat(q)_(0,10), hat(q)_(0,50), hat(q)_(0,90))$ tại $bold(x)_t$. \
  #h(1.4em) e. *Nếu* $|cal(S)| >= 12$: tính $Q_t arrow.l "Quantile"_(0,80(1 + 1/m))(cal(S)_(-W:))$, cập nhật dải $cal(C)_t$ theo @eq-cqr-band. \
  #h(1.4em) f. Quy đổi sang đơn vị USD/MMBtu theo @eq-invprice; sau khi quan sát $y_(t+1)$ thực tế, bổ sung điểm $s_t$ vào $cal(S)$. \
  3. Tính các chỉ số sai số (MAE, RMSE, sMAPE, Pinball, độ phủ) và chạy kiểm định DM-HAC-HLN, Block Bootstrap 6 tháng ($B = 10.000$), Pesaran–Timmermann và hiệu chỉnh Holm–Bonferroni.
]

Để phân biệt cải thiện thực chất với nhiễu ngẫu nhiên trên chuỗi 179 tháng có tự tương quan, hệ thống cài đặt bốn công cụ suy luận thống kê chuẩn kinh tế lượng trong `src/evaluate.py`:

+ *Thước đo sai số điểm và xác suất:* MAE $= 1/T sum |P_t - hat(P)_t|$, RMSE $= sqrt(1/T sum (P_t - hat(P)_t)^2)$, sMAPE $= 100/T sum (2|P_t - hat(P)_t|)/(|P_t| + |hat(P)_t|)$ và hàm tổn thất Pinball cho phân vị $tau$:
$ rho_tau(P_t, hat(q)_tau) = max ( tau (P_t - hat(q)_tau), space (tau - 1)(P_t - hat(q)_tau) ) $ <eq-pinball>
+ *Kiểm định Diebold–Mariano (DM) hiệu chỉnh Newey–West HAC và mẫu nhỏ HLN* @diebold1995 @harvey1997: với hiệu sai số $d_t = L(e_t^("base")) - L(e_t^("model"))$, thống kê DM được tính theo phương sai dài hạn Bartlett $hat(V)_"HAC"$ và nhân hệ số điều chỉnh mẫu nhỏ Harvey–Leybourne–Newbold cho bước dự báo $h = 1$:
$ "DM"_"HLN" = sqrt(frac(T + 1 - 2h + h(h-1)/T, T)) dot frac(overline(d), sqrt(hat(V)_"HAC" / T)) $ <eq-dm>
+ *Khoảng tin cậy 95% bằng tự lấy mẫu theo khối 6 tháng (Moving Block Bootstrap)* @politis1994: thực hiện $B = 10.000$ lần lấy mẫu lại các khối liên tiếp dài 6 tháng (hạt giống `SEED = 42`) nhằm bảo toàn cấu trúc tự tương quan và mùa vụ khi ước lượng khoảng tin cậy cho mức cải thiện MAE.
+ *Kiểm định định hướng Pesaran–Timmermann (PT) và hiệu chỉnh đa kiểm định Holm–Bonferroni* @pesaran1992 @holm1979: kiểm định PT đánh giá xác suất dự báo đúng dấu biến động giá so với xác suất ngẫu nhiên khi phân phối biên có thể lệch; thủ tục Holm–Bonferroni hiệu chỉnh giá trị $p$ theo thứ tự tăng dần $p_("Holm",(k)) = min(1, max_(j <= k) (M - j + 1) p_((j)))$ để kiểm soát tỷ lệ sai lầm loại I toàn cục khi so sánh đồng thời $M$ mô hình.

// ============================================================================
// CHƯƠNG 4. THIẾT KẾ VÀ CÀI ĐẶT HỆ THỐNG
// ============================================================================
= Thiết kế và cài đặt hệ thống

== Kiến trúc tổng thể và cấu trúc mô-đun phần mềm

Hệ thống được thiết kế theo kiến trúc *bốn tầng xử lý dữ liệu bất biến* (@fig-arch) kết hợp cấu trúc *ba lớp phụ thuộc một chiều* (@fig-moddep) nhằm đảm bảo nguyên tắc tái lập: dữ liệu thô chỉ ghi một lần không chỉnh sửa tại chỗ, mọi biến đổi làm sạch và tạo đặc trưng đều là hàm thuần xác định, và lớp giao diện trực quan chỉ đọc kết quả đã kiểm chứng mà không chứa logic huấn luyện trùng lặp.

#figure(
  image("system_architecture.svg", width: 98%),
  caption: [Kiến trúc hệ thống bốn tầng từ thu thập dữ liệu đa nguồn đến mô hình hóa và ứng dụng trực quan.],
) <fig-arch>

Như minh họa tại @fig-moddep, mã nguồn trong thư mục `src/` tuân thủ đồ thị có hướng không chu trình (DAG) ba tầng:
- *Tầng 1 (luồng thực thi chính tuần tự):* `src/collect.py` $arrow.r$ `src/clean.py` $arrow.r$ `src/eda.py` $arrow.r$ `src/model.py` $arrow.r$ `app.py`.
- *Tầng 2 (phân tích chuyên sâu, sinh sơ đồ và kiểm thử tự động):* `src/deep_analysis.py`, `src/extra_figures.py`, `src/make_diagrams.py` và bộ kiểm thử `tests/` (44 ca kiểm thử).
- *Tầng 3 (thư viện lõi dùng chung không phụ thuộc ngược):* `src/features.py` (41 đặc trưng nhân quả), `src/evaluate.py` (DM/PT/Bootstrap/Holm/CQR), `src/gru_numpy.py` (mạng GRU thuần `NumPy` + BPTT) và `src/plot_style.py` (bộ giao diện đồ họa vector).

#figure(
  image("figures/20_module_dependency.svg", width: 98%),
  caption: [Sơ đồ phụ thuộc mô-đun ba tầng của kho mã nguồn `Gas-Prediction` (không vòng lặp phụ thuộc).],
) <fig-moddep>

== Quy trình làm sạch, kiểm toán dữ liệu và căn chỉnh PIT

Nguyên tắc thiết kế cốt lõi của `src/clean.py` là *kiểm toán tường minh, không xóa ngầm*. Mọi dòng thô trong 370.660 bản ghi đều đi qua bộ phân loại trạng thái xác định và ghi kết quả vào `reports/tables/cleaning_log.csv` (@tbl-cleanlog):

- *241.288 bản ghi được giữ lại (65,10%):* hợp lệ về định dạng ngày, nằm trong phạm vi ngày hiệu lực của từng chuỗi và có giá trị số hợp lệ theo miền vật lý (cho phép giá dầu WTI âm ngày 20/04/2020 ở mức -36,98 USD/thùng nhưng bác bỏ giá khí đốt giao ngay âm hoặc bằng không; cho phép CDD/HDD bằng không nhưng bác bỏ giá trị âm).
- *118.573 bản ghi ngoài phạm vi hiệu lực chuỗi (31,99%):* chủ yếu xuất phát từ việc đồng bộ trục lịch sử dài (1928–2026) trước thời điểm niêm yết thực tế của các hợp đồng phái sinh hoặc ETF hiện đại (như `UNG` từ 2007, `LNG` từ 1994).
- *10.799 bản ghi trống hoặc ngày nghỉ lễ (2,91%):* các ngày lễ thị trường Hoa Kỳ mang giá trị dấu chấm `"."` từ FRED hoặc rỗng từ Yahoo Finance. Không phát hiện bản ghi lỗi cú pháp ngày hay trùng khóa sau chuẩn hóa.

#figure(
  caption: [Kết quả kiểm toán từng dòng dữ liệu trên toàn bộ 370.660 bản ghi thô và đối chiếu chéo 4 cặp nguồn độc lập.],
  acad-table(
    columns: (32%, 14%, 14%, 40%),
    align: (left, right, right, left),
    [*Hạng mục kiểm toán / Đối chiếu chéo*], [*Giá trị*], [*Tỷ lệ / Chênh lệch*], [*Ý nghĩa kỹ thuật*],
    [Bản ghi giữ lại (`kept`)], [241.288], [65,10%], [Hợp lệ đầy đủ về ngày, phạm vi và miền giá trị vật lý],
    [Ngoài phạm vi hiệu lực (`outside_series_range`)], [118.573], [31,99%], [Khoảng thời gian trước khi tài sản/chuỗi chính thức khởi tạo],
    [Ngày lễ / Trống (`empty_holiday_or_missing`)], [10.799], [2,91%], [Ngày nghỉ lễ sàn giao dịch hoặc ký tự khuyết `"."` từ FRED],
    [Đối chiếu FRED `gas` vs. Yahoo `NG=F`], [$r = 0,9451$], [Trung vị 2,58%], [587 phiên lệch $> 10\%$ (bách phân vị 99% là 35,03%) do *basis* mùa đông],
    [Đối chiếu FRED `wti` vs. Yahoo `CL=F`], [$r = 0,9995$], [Trung vị 0,16%], [Khớp gần như tuyệt đối; xác nhận tính nhất quán hai nguồn dầu],
    [Đối chiếu FRED `vix` vs. Yahoo `^VIX`], [$r = 0,99999$], [Trung vị 0,00%], [Sai khác gần bằng không trên toàn bộ lịch sử giao dịch],
    [Đối chiếu `daily_mean` vs. FRED `MHHNGSP`], [$r = 0,9977$], [Trung vị 0,11%], [Khẳng định độ chính xác phép tổng hợp ngày sang trung bình tháng],
  ),
) <tbl-cleanlog>

Một phát hiện kiểm toán quan trọng từ `reports/tables/gas_gaps.csv` là chuỗi giá giao ngay Henry Hub trên FRED (`DHHNGSP`) bị *đứt quãng hoàn toàn 41 ngày liên tiếp* từ ngày 25/02/2004 đến ngày 06/04/2004, khiến toàn bộ tháng 03/2004 bị khuyết. Thay vì nội suy tuyến tính sử dụng giá tháng 04/2004 (gây rò rỉ tương lai), hệ thống chỉ sử dụng giá hợp đồng tương lai tháng kế tiếp `NG=F` tại ngày cuối tháng 03/2004 để nối duy nhất một điểm dữ liệu tiền mẫu đó (nằm trước hoàn toàn khung mô hình hóa 2006–2026) và ghi vết tường minh trong nhật ký kiểm toán. Đồng thời, `src/clean.py` chủ động gắn cờ 219 ngày biến động cực đoan trong `extreme_moves.csv` để phân tích thay vì xóa bỏ, và tạo song song hai tệp `monthly.csv` (chuẩn PIT có dịch trễ) cùng `monthly_leaky.csv` (chưa dịch trễ) để định lượng tác hại của rò rỉ ở Chương 5.

== Phân tích khám phá dữ liệu và chẩn đoán kinh tế lượng

Giai đoạn EDA (`src/eda.py`) kết hợp 9 biểu đồ vector định chuẩn (`01`–`09`) cùng hệ thống kiểm định giả thuyết nghiêm ngặt nhằm trả lời trực tiếp câu hỏi nghiên cứu `RQ2`.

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

== Giao diện ứng dụng trực quan và đảm bảo chất lượng phần mềm

=== Thiết kế bảng điều khiển tương tác bốn thẻ (`app.py`)

Nhằm chuyển hóa kết quả nghiên cứu thành công cụ hỗ trợ ra quyết định thực dụng, nhóm xây dựng bảng điều khiển tương tác bằng `Streamlit` và `Plotly` gồm bốn thẻ chức năng:
+ *Thẻ 1 — Tổng quan thị trường và kiểm toán dữ liệu:* hiển thị 4 chỉ số KPI thời gian thực (giá giao ngay mới nhất, giá `NG=F`, `futures_basis`, số bản ghi kiểm toán), đồ thị tương tác giá lịch sử có bộ lọc khoảng thời gian và bảng kiểm toán từng dòng.
+ *Thẻ 2 — Phân tích khám phá và động lực giá:* trình bày trực quan mùa vụ lợi suất so với độ biến động, phân phối đuôi dày, kết quả kiểm định ADF/KPSS/Granger và tương quan trượt đa chế độ.
+ *Thẻ 3 — Kiểm định cuốn chiếu, chế độ và giải thích SHAP:* bảng xếp hạng toàn bộ mô hình kèm khoảng tin cậy 95%, đường dự báo thực tế kèm dải bất định P10–P90, phân tách chế độ bình ổn vs. khủng hoảng và đồ thị tầm quan trọng TreeSHAP.
+ *Thẻ 4 — Dự báo trực tiếp và mô phỏng *What-If*:* hiển thị dự báo tháng kế tiếp (tháng 12/2026) cùng 4 thanh trượt cho phép chuyên viên thay đổi tức thời `futures_basis`, lợi suất tháng trước, tỷ số dầu/khí và độ biến động để quan sát phản ứng của mô hình Huber và dải phân vị P10–P90.

=== Kiểm thử tự động và kiểm chứng đạo hàm số (44/44 ca kiểm thử đạt)

Khác với cách tiếp cận kịch bản rời rạc dễ phát sinh lỗi ngầm khi tái cấu trúc, toàn bộ kho mã được bảo vệ bởi bộ kiểm thử tự động `Pytest` gồm *44 ca kiểm thử* chia thành bốn tệp chuyên biệt (@tbl-qa). Khi thực thi lệnh `.venv\Scripts\python.exe -m pytest -q`, toàn bộ *44/44 ca kiểm thử đều vượt qua trong 14,69 giây* (xem thêm @fig-econ-qa(b)).

#figure(
  caption: [Tổng hợp bốn nhóm kiểm thử tự động `Pytest` xác nhận tính đúng đắn toán học, chống rò rỉ và giao diện.],
  acad-table(
    columns: (24%, 10%, 48%, 18%),
    align: (left, center, left, center),
    [*Tệp kiểm thử*], [*Số ca*], [*Phạm vi xác minh cốt lõi*], [*Trạng thái*],
    [`tests/test_pipeline.py`], [21], [Luật gán nhãn (giữ WTI âm, bác bỏ khí âm, xử lý ngày lễ), dịch trễ PIT, chống rò rỉ trên 41 đặc trưng, chuẩn hóa mùa vụ nhân quả, hàm Huber và *kiểm chứng đạo hàm số BPTT mạng GRU trên 9/9 tensor*], [21/21 Đạt],
    [`tests/test_evaluate.py`], [11], [Độ chính xác MAE/RMSE/sMAPE, tính đối xứng hàm Pinball, độ phủ khoảng tin cậy, Block Bootstrap tái lập, DM-HAC-HLN, kiểm định PT và công thức tay Holm–Bonferroni], [11/11 Đạt],
    [`tests/test_modeling.py`], [10], [Toàn vẹn bảng kiểm định 179 tháng, đủ 7 tập loại trừ, CQR cải thiện độ phủ & Pinball, tệp JSON dự báo trực tiếp đúng thứ tự $P_(10) < P_(50) < P_(90)$, đủ 22 hình `SVG` và bảng phân tích sâu], [10/10 Đạt],
    [`tests/test_app.py`], [2], [Kiểm thử giả lập trình duyệt `Streamlit AppTest`: tải đủ 4 thẻ không ngoại lệ và xác minh kéo thanh trượt *What-If* cập nhật giá dự báo đúng hướng], [2/2 Đạt],
    [*Tổng cộng*], [*44*], [*Phủ toàn bộ luồng dữ liệu, toán học, mô hình và giao diện*], [*44/44 Đạt*],
  ),
) <tbl-qa>


// ============================================================================
// CHƯƠNG 5. KẾT QUẢ THỰC NGHIỆM VÀ ĐÁNH GIÁ CHUYÊN SÂU
// ============================================================================
= Kết quả thực nghiệm và đánh giá chuyên sâu

== Bảng đối chiếu tiêu chí nghiệm thu chốt trước

Trước khi đi vào từng phép đo chi tiết, @tbl-scorecard tổng kết trung thực kết quả thực nghiệm đối chiếu với sáu tiêu chí chốt trước từ Chương 1, phân tách rành mạch giữa các hạng mục đạt trọn vẹn và các phát hiện giới hạn mang tính bản chất thị trường.

#figure(
  caption: [Bảng chấm điểm đối chiếu kết quả thực nghiệm với sáu tiêu chí nghiệm thu chốt trước (C1–C6).],
  acad-table(
    columns: (8%, 22%, 48%, 22%),
    align: (center, left, left, center),
    [*Mã*], [*Tiêu chí*], [*Bằng chứng định lượng thực tế*], [*Đánh giá*],
    [C1], [Toàn vẹn và chống rò rỉ PIT], [370.660/370.660 dòng được kiểm toán; 44/44 ca kiểm thử đạt; đối chứng PIT vs. chưa dịch trễ chứng minh rò rỉ ảo +0,018 USD/MMBtu], [*Đạt 100%*],
    [C2], [Cải thiện dự báo điểm EOM], [`ElasticNet` giảm MAE 0,0253 USD (0,4351 vs. 0,4603); `Huber` giảm RMSE 8,8% (0,6925 vs. 0,7591); nhưng không vượt `NG=F` (0,4233) và chưa vượt ngưỡng $p_("Holm") < 0,05$], [*Đạt một phần* (khẳng định hiệu quả thị trường)],
    [C3], [Dự báo định hướng EOM], [`XGBoost` đạt 60,23% ($"PT" = 2,75, p = 0,0029$); `LightGBM` toàn đặc trưng đạt 61,36% ($p = 0,0011$); `ElasticNet` đạt 59,09% ($p = 0,0074$)], [*Đạt vượt mức*],
    [C4], [Giá trị hợp đồng trung bình tháng], [`Huber` giảm 27,3% MAE (0,2932 vs. 0,4033 USD, DM $p = 7,89 times 10^(-5)$), định hướng 75,42% ($p = 4,54 times 10^(-12)$), vượt cả `NG=F` (+0,0221 USD)], [*Đạt xuất sắc*],
    [C5], [Hiệu chuẩn bất định xác suất], [CQR đạt độ phủ 78,8% (đích 80%; cao hơn LGBM thô 66,5% và Gaussian RW 74,3%) cùng Pinball thấp nhất 0,1494], [*Đạt 100%*],
    [C6], [Kiểm chứng toán học GRU], [Đạo hàm giải tích BPTT khớp sai phân trung tâm trên 9/9 tensor tham số với sai số tương đối tối đa $1,401 times 10^(-9) < 10^(-6)$], [*Đạt 100%*],
  ),
) <tbl-scorecard>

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
+ *Trường phái học sâu (`NumPy GRU`):* với cấu hình mặc định `seq_len = 6`, `GRU` giảm RMSE xuống 0,7294 USD (-3,9% so với `no_change`) nhưng kém hơn nhẹ về MAE (0,4654 USD, -0,0051 USD). Đây là *kết quả âm tính trung thực* phản ánh giới hạn mẫu nhỏ ($N = 249$ tháng, số tham số lớn hơn nhiều so với mô hình tuyến tính thưa); tuy nhiên khảo sát siêu tham số tại Mục 5.6 chỉ ra rằng khi mở rộng độ dài chuỗi lên `seq_len = 9` (bao phủ trọn chu kỳ mùa vụ), `GRU` đảo chiều sang cải thiện dương MAE đạt 0,4497 USD/MMBtu.

== Phân tích loại trừ đặc trưng theo 7 tổ hợp nghiệp vụ

@fig-ablation (và bảng đầy đủ 21 dòng tại Phụ lục A, @tbl-app-ablation) kiểm tra giả thuyết liệu việc bổ sung ngày càng nhiều biến vĩ mô và tài chính có giúp cải thiện dự báo EOM hay không. Kết quả phơi bày một quy luật nhất quán ở cả ba đại diện (`ElasticNet`, `Huber`, `LightGBM`):

+ *Không có đường cong kỳ hạn (`gas_only`, `gas_oil`, `gas_fundamentals`, `gas_macro_fin`):* gần như toàn bộ mô hình đều suy giảm hiệu năng (MAE tăng lên 0,461–0,506 USD/MMBtu). Chẳng hạn, `Huber` dùng `gas_fundamentals` tăng MAE lên 0,5056 USD (kém `no_change` có ý nghĩa thống kê với DM $p_("Holm") = 0,0315$).
+ *Bước nhảy hiệu năng duy nhất đến từ nhóm `futures`:* ngay khi bổ sung 4 đặc trưng đường cong kỳ hạn (`gas_futures`), MAE của `ElasticNet` giảm mạnh từ 0,4663 xuống 0,4354 USD (-6,6%), của `Huber` giảm từ 0,4826 xuống 0,4431 USD (-8,2%) và RMSE giảm từ 0,7535 xuống 0,6925 USD.
+ *Tác dụng chọn lọc đặc trưng của phạt $L_1$:* khi nạp toàn bộ 41 đặc trưng (`all_features`), `Huber` (chỉ có phạt $L_2$) bị suy thoái nặng về MAE (0,4936 USD) do nhiễu chiều cao, trong khi `ElasticNet` nhờ thành phần phạt $L_1$ tự động nén về 0 gần 30 biến nhiễu nên vẫn duy trì MAE tốt nhất ở mức 0,4351 USD.

#figure(
  image("figures/11_feature_ablation.svg", width: 92%),
  caption: [Kết quả phân tích loại trừ đặc trưng trên 7 tổ hợp nghiệp vụ cho `ElasticNet`, `Huber` và `LightGBM-Huber`.],
) <fig-ablation>

== Dự báo xác suất P10–P90 (CQR) và dự báo độ biến động

Trong quản trị rủi ro năng lượng, biết biên độ dao động bất lợi P90 quan trọng ngang bằng dự báo điểm P50. @tbl-prob-vol và @fig-fc-intervals, @fig-regime-vol minh họa hiệu quả nổi trội của hồi quy phân vị bảo giác trực tuyến và mô hình biến động.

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

Bản đồ nhiệt 15 năm (@fig-yearly-heat, số liệu đầy đủ tại Phụ lục A, @tbl-app-yearly) chứng minh sức bền nhất quán theo thời gian: mô hình học máy tốt nhất thắng mốc `no_change` ở *10 trên 15 năm riêng lẻ*, nổi bật là năm khủng hoảng Châu Âu *2022* (`Huber` đạt 1,577 USD vs. `NG=F` 1,621 USD và `no_change` 1,710 USD) và năm *2026* (`Huber` đạt 0,685 USD vs. `no_change` 0,989 USD, giảm 30,7%). Trái lại, năm *2023* là ngoại lệ duy nhất mà cả `NG=F` (0,423 USD) lẫn các mô hình tuyến tính đều kém `no_change` (0,317 USD), do sau khủng hoảng 2022 đường cong kỳ hạn liên tục ở trạng thái bù hoãn mua sâu (+24% vào 01/2023) kỳ vọng giá phục hồi nhưng mùa đông ấm kỷ lục tiếp tục đẩy giá giao ngay đi xuống.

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
+ *Chuẩn hiệu năng hệ thống:* toàn bộ các mô hình tuyến tính (`ElasticNet`, `Huber`) và `LightGBM` đều có thời gian huấn luyện dưới 35 ms, độ trễ suy luận dưới 1,5 ms và dung lượng mô hình dưới 55 KB (riêng `NumPy GRU` huấn luyện 0,44 giây, suy luận 0,67 ms, 12,1 KB), hoàn toàn thỏa mãn yêu cầu phi chức năng `NFR-02` ($< 50$ ms).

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

// ============================================================================
// CHƯƠNG 6. CÁC VẤN ĐỀ KHÓ, GIẢI PHÁP VÀ ĐÓNG GÓP NỔI BẬT
// ============================================================================
= Các vấn đề khó, giải pháp và đóng góp nổi bật

Xuyên suốt quá trình xây dựng hệ thống trên dữ liệu năng lượng thực tế kéo dài gần một thế kỷ, nhóm đã đối diện năm bài toán kỹ thuật và phương pháp luận hóc búa. Chương này trình bày hệ thống từng thách thức theo cấu trúc ba phần rõ ràng: *Vấn đề*, *Cách giải quyết* và *Kết quả*.

== Bài toán 1: Nghịch lý hiệu quả thị trường trên giá giao ngay và giá trị ứng dụng thực tiễn

*Vấn đề:* Trên mục tiêu giá giao ngay cuối tháng (EOM), hợp đồng tương lai thanh khoản cao `NG=F` đã tổng hợp sẵn kỳ vọng của hàng nghìn tổ chức giao dịch chuyên nghiệp về tồn kho và dự báo thời tiết ngắn hạn. Các mô hình học máy thuần túy khó lòng vượt qua `NG=F` một cách có ý nghĩa thống kê sau hiệu chỉnh đa kiểm định Holm–Bonferroni, dễ dẫn đến hai sai lầm đối cực: hoặc cố tinh chỉnh quá khớp để "ép" kết quả thắng ảo, hoặc kết luận bi quan rằng học máy vô dụng trên thị trường khí đốt.

*Cách giải quyết:* Nhóm không ngụy tạo ưu thế trên EOM mà đối sánh trung thực với cả `no_change` lẫn `NG=F`, đồng thời tái định nghĩa bài toán theo đúng nhu cầu kinh doanh thực tế của doanh nghiệp tiêu thụ khí: tách biệt *mục tiêu giá trung bình tháng* (chuẩn thanh toán hợp đồng mua sắm), phân rã hiệu năng theo *chế độ khủng hoảng và 5% tháng cú sốc cực đoan*, và chuyển trọng tâm từ dự báo điểm đơn thuần sang *dự báo định hướng và quản trị rủi ro biên độ*.

*Kết quả:* Hệ thống vừa duy trì sự trung thực khoa học tuyệt đối (báo cáo rõ `NG=F` đạt 0,4233 USD trên EOM), vừa khám phá ba vùng giá trị thực tế vượt trội: (i) `Huber` giảm 27,3% MAE trên hợp đồng trung bình tháng (DM $p = 7,89 times 10^(-5)$, tiết giảm 19,71 triệu USD sai số dự toán tích lũy và thắng cả `NG=F`); (ii) `Huber` giảm 25,0% MAE ở nhóm 5% tháng cú sốc cực đoan nhất (1,532 vs. 1,603 USD của `NG=F`); và (iii) `XGBoost`/`LightGBM` đạt độ chính xác định hướng 60,2%–61,4% có ý nghĩa thống kê ($p < 0,003$).

== Bài toán 2: Rò rỉ tương lai ẩn qua độ trễ công bố đa tần suất

*Vấn đề:* Khi kết hợp 30 chuỗi ở 4 tần suất (ngày, tuần, tháng, quý), các phép ghép nối thông thường theo mốc lịch `YYYY-MM` vô tình đưa vào tập đặc trưng tại cuối tháng $t$ các số liệu CPI, tỷ lệ thất nghiệp, chỉ số nhiệt độ NOAA HDD/CDD, giá khí Châu Âu của chính tháng $t$ (vốn chỉ được công bố vào tuần thứ hai tháng $t+1$) hoặc GDP quý (chỉ công bố sau khi kết thúc quý tới 1–3 tháng). Tương tự, tính dị thường mùa vụ HDD bằng trung bình toàn bộ giai đoạn 1990–2026 cũng làm rò rỉ thông tin khí hậu tương lai.

*Cách giải quyết:* Xây dựng cơ chế căn chỉnh thời điểm công bố (PIT) tự động trong `src/clean.py` (+1 tháng cho mọi biến vĩ mô/thời tiết/khí EU, +3 tháng cho GDP, tự động loại bỏ tháng hiện hành chưa đóng cửa), cài đặt hàm tính dị thường mùa vụ nhân quả chỉ sử dụng các năm $s < t$ cùng tháng lịch trong `src/features.py`, và viết kiểm thử đơn vị chặn rò rỉ bằng phương pháp nhiễu hóa tương lai (thay đổi toàn bộ dữ liệu sau mốc $t$ và khẳng định vector đặc trưng tại $t$ bất biến tuyệt đối).

*Kết quả:* Triệt tiêu 100% rò rỉ tương lai trên toàn bộ 41 đặc trưng (xác minh bởi 21/21 ca kiểm thử trong `test_pipeline.py`), đồng thời thử nghiệm đối chứng `monthly.csv` vs. `monthly_leaky.csv` định lượng rõ ràng rằng việc bỏ dịch trễ PIT sẽ đánh lừa người đánh giá bằng mức cải thiện ảo *+0,0180 USD/MMBtu* và làm sai lệch RMSE tới 0,038 USD.

== Bài toán 3: Lỗ hổng dữ liệu 41 ngày năm 2004, ngoại lai vật lý thực và giới hạn API không khóa

*Vấn đề:* Trong thực tế thu thập dữ liệu mở, giao diện công khai EIA trả về mã lỗi `403 Forbidden` khi không có khóa API; nguồn FRED lại chứa lỗ hổng đứt quãng 41 ngày liên tiếp ở chuỗi chuẩn Henry Hub (25/02/2004–06/04/2004) cùng hàng nghìn ngày lễ mang ký tự `"."`; đồng thời dữ liệu dầu thô WTI xuất hiện giá trị âm lịch sử `-36,98 USD/thùng` ngày 20/04/2020 dễ bị các quy tắc lọc ngoại lai máy móc xóa nhầm.

*Cách giải quyết:* Nhóm thiết kế lại hoàn toàn tầng thu thập 100% không khóa API từ ba nguồn chính thống ổn định (FRED 18 chuỗi, Yahoo Finance 9 chuỗi, NOAA NCEI 3 chuỗi) kèm chữ ký kiểm tra toàn vẹn `SHA-256`; xây dựng bộ gán nhãn kiểm toán theo từng quy tắc vật lý riêng cho từng nhóm tài sản (bảo toàn WTI âm nhưng bác bỏ khí giao ngay âm); nối duy nhất 1 tháng 03/2004 tiền mẫu bằng hợp đồng tương lai `NG=F` cùng ngày thay vì nội suy tương lai; và sử dụng hàm mất mát Huber để tự động giảm chấn ảnh hưởng của các cú sốc thật mà không xóa dữ liệu.

*Kết quả:* Mọi người dùng có thể tái lập 100% kho dữ liệu 370.660 dòng chỉ bằng một câu lệnh không cần đăng ký khóa bí mật; đối chiếu chéo bốn cặp nguồn độc lập đạt độ tương quan 0,945–0,99999; toàn bộ 219 ngày biến động cực đoan và giá WTI âm được bảo toàn minh bạch.

== Bài toán 4: Khoảng dự báo quá hẹp do đuôi siêu dày và quá khớp mẫu nhỏ

*Vấn đề:* Với độ nhọn dư lợi suất ngày lên tới 454,67 và số mẫu huấn luyện ban đầu chỉ 70 tháng, khoảng dự báo giả định phân phối chuẩn (Gaussian Random Walk) chỉ phủ được 74,30% quan sát thực tế (mục tiêu 80%), trong khi mô hình hồi quy phân vị `LightGBM` chưa hiệu chuẩn còn tệ hơn với độ phủ tụt xuống 66,48%, khiến doanh nghiệp đánh giá thấp nghiêm trọng rủi ro tăng giá mùa đông.

*Cách giải quyết:* Tích hợp thuật toán hồi quy phân vị bảo giác trực tuyến (*Online Conformalized Quantile Regression — CQR*) @romano2019 ngay bên trong vòng lặp kiểm định cuốn chiếu với cửa sổ trượt 48 tháng hoàn toàn thuộc quá khứ (Thuật toán 2). Bổ chính phi tham số $Q_t$ mở rộng đối xứng hai biên phân vị dựa trên phân bố sai số thực tế gần nhất mà không cần bất kỳ giả định phân phối chuẩn nào.

*Kết quả:* Độ phủ thực nghiệm phục hồi từ 66,48% lên *78,77%* (tiệm cận rất sát mục tiêu 80%) đồng thời đạt tổn thất Pinball thấp nhất 0,1494. Nhóm cũng thẳng thắn phát hiện giới hạn còn tồn tại qua phân tích 12 tháng lịch (độ phủ mùa đông tháng 1–2 là 60,0%–66,7% so với 86,7%–93,3% mùa hè), mở ra hướng nâng cấp CQR phân tầng theo mùa rất rõ ràng cho tương lai.

== Bài toán 5: Làm chủ toán học học sâu chuỗi thời gian trên mẫu nhỏ

*Vấn đề:* Nhiều báo cáo học máy sử dụng mạng nơ-ron sâu như một "hộp đen" thông qua thư viện cấp cao nhưng bỏ qua kiểm chứng độ ổn định đạo hàm và không giải thích được vì sao mạng sâu thường thất bại trên chuỗi thời gian vĩ mô ít mẫu ($N < 300$).

*Cách giải quyết:* Nhóm tự cài đặt hoàn chỉnh bộ hồi quy chuỗi GRU bằng thuần thư viện `NumPy` (`src/gru_numpy.py`), viết tường minh toàn bộ phương trình lan truyền thuận và lan truyền ngược theo thời gian (BPTT) với hàm mất mát Huber, bộ tối ưu Adam, suy giảm trọng số $L_2$, cắt chuẩn đạo hàm và dừng sớm theo đúng thứ tự thời gian; sau đó viết bài kiểm tra đạo hàm số bằng sai phân trung tâm ($epsilon = 10^(-5)$) trên cả 9 tensor tham số và tiến hành quét độ dài chuỗi `seq_len` (3/6/9/12 tháng).

*Kết quả:* Toàn bộ 9/9 tensor tham số vượt qua kiểm chứng đạo hàm số với sai số tương đối tối đa chỉ *$1,401 times 10^(-9)$* (nhỏ hơn ngưỡng $10^(-6)$ gần ba bậc độ lớn). Thực nghiệm cho thấy bằng chứng định lượng rõ nét về hành vi học sâu trên mẫu nhỏ: ở `seq_len = 6` mô hình giảm RMSE (-3,9%) nhưng thua nhẹ MAE; khi tăng ngữ cảnh lên `seq_len = 9` bao phủ chu kỳ mùa vụ, `GRU` vượt `no_change` với MAE 0,4497 USD, dù vẫn nhường ngôi đầu cho các mô hình tuyến tính thưa (`ElasticNet` 0,4298–0,4351 USD).

// ============================================================================
// CHƯƠNG 7. KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN
// ============================================================================
= Kết luận và hướng phát triển

== Tổng kết mức độ hoàn thành yêu cầu hệ thống

Đồ án đã thiết kế, cài đặt và kiểm chứng hoàn chỉnh một hệ thống khoa học dữ liệu đầu–cuối cho bài toán dự báo giá khí đốt tự nhiên Henry Hub theo chu kỳ tháng. @tbl-trace xác nhận toàn bộ sáu yêu cầu chức năng và năm yêu cầu phi chức năng đề ra ở Chương 2 đều được hoàn thành đầy đủ với bằng chứng kiểm thử định lượng.

#figure(
  caption: [Bảng truy xuất xác nhận mức độ hoàn thành 11 yêu cầu chức năng (FR) và phi chức năng (NFR).],
  compact-table(
    columns: (11%, 27%, 44%, 18%),
    align: (center, left, left, center),
    [*Mã*], [*Yêu cầu*], [*Bằng chứng hoàn thành trong kho mã*], [*Trạng thái*],
    [FR-01], [Thu thập tự động không khóa], [`src/collect.py`: tải 370.660 dòng / 30 chuỗi từ FRED, Yahoo, NOAA], [Hoàn thành],
    [FR-02], [Kiểm toán không xóa ngầm], [`cleaning_log.csv` (100% phân loại), bảo toàn WTI âm & 219 cú sốc], [Hoàn thành],
    [FR-03], [Căn chỉnh PIT chống rò rỉ], [`src/clean.py` + `src/features.py`, 21/21 ca `test_pipeline.py`], [Hoàn thành],
    [FR-04], [Mô hình đa trường phái & CQR], [11 cấu hình trên 179 tháng, DM/PT/Bootstrap/Holm, CQR 78,8%], [Hoàn thành],
    [FR-05], [Giải thích SHAP & *What-If*], [Hình `14`, `16`, `whatif_scenarios.csv`, cập nhật $< 50$ ms], [Hoàn thành],
    [FR-06], [Bảng điều khiển 4 thẻ], [`app.py` (`Streamlit` + `Plotly`), 2/2 ca `AppTest` không ngoại lệ], [Hoàn thành],
    [NFR-01], [Tính tái lập tuyệt đối], [`SEED = 42`, `manifest.json` (`SHA-256`), khóa `requirements.txt`], [Hoàn thành],
    [NFR-02], [Hiệu năng suy luận $< 50$ ms], [Tuyến tính 0,92 ms, GBDT 1,44 ms, GRU 0,67 ms (`system_benchmarks.csv`)], [Hoàn thành],
    [NFR-03], [Chính xác số học BPTT], [Sai số tương đối tối đa $1,401 times 10^(-9) < 10^(-6)$ trên 9/9 tensor], [Hoàn thành],
    [NFR-04], [Kiến trúc mô-đun 3 tầng], [Đồ thị phụ thuộc DAG không chu trình (@fig-moddep)], [Hoàn thành],
    [NFR-05], [Đồ họa vector chuẩn khoa học], [22 biểu đồ vector `SVG`/`PNG` đồng bộ từ `src/plot_style.py`], [Hoàn thành],
  ),
) <tbl-trace>

== Khuyến nghị triển khai ba cấp độ cho doanh nghiệp năng lượng

Từ toàn bộ bằng chứng thực nghiệm ở Chương 5, nhóm đề xuất lộ trình vận hành thực tế chia theo ba cấp độ ứng dụng (@tbl-deploy) nhằm tối ưu hóa tỷ lệ lợi ích trên chi phí và độ phức tạp:

#figure(
  caption: [Khuyến nghị cấu hình triển khai ba cấp độ theo bài toán nghiệp vụ thực tế của doanh nghiệp năng lượng.],
  acad-table(
    columns: (16%, 24%, 26%, 34%),
    align: (left, left, left, left),
    [*Cấp độ*], [*Bài toán nghiệp vụ*], [*Cấu hình mô hình khuyến nghị*], [*Kỳ vọng hiệu quả & Lưu ý vận hành*],
    [Cấp độ 1 (Ưu tiên cao nhất)], [Lập dự toán và mua sắm theo hợp đồng trung bình tháng], [`Huber (gas_futures)` trên mục tiêu `Monthly Mean` + CQR 80%], [Giảm 27,3% MAE, định hướng 75,4%, tiết giảm ~1,32 triệu USD/năm sai số dự toán cho quy mô 1M MMBtu/tháng],
    [Cấp độ 2 (Quản trị rủi ro)], [Kiểm tra sức chịu đựng ngân sách và đo lường VaR biên độ], [Online CQR `Quantile LightGBM` + `EWMA`/`GARCH(1,1)-t` + Thẻ *What-If*], [Độ phủ thực nghiệm 78,8% (Pinball 0,1494); giảm 18,5% sai số dự báo biến động; nên cộng biên dự phòng mùa đông],
    [Cấp độ 3 (Giao dịch EOM)], [Định giá giao ngay cuối tháng và tín hiệu đảo chiều sau cú sốc], [`ElasticNet` ($alpha = 0,025$) kết hợp `Huber` và theo dõi `NG=F` làm chuẩn], [Giảm 5,5%–6,6% MAE và 8,8% RMSE vs. `no_change`; phát huy giá trị mạnh nhất ở các tháng có `futures_basis` âm sâu],
  ),
) <tbl-deploy>

== Các mối đe dọa tính hợp lệ của nghiên cứu

Tuân thủ chuẩn mực phản biện khoa học, nhóm nhận diện bốn nhóm hạn chế tiềm ẩn (*threats to validity*) cần lưu ý khi diễn giải kết quả:
+ *Tính hợp lệ cấu trúc (Construct validity):* đường cong kỳ hạn được đại diện bằng hợp đồng tháng kế tiếp `NG=F`; việc bổ sung đầy đủ cấu trúc kỳ hạn 3–12 tháng (*calendar spreads* như chênh lệch tháng 3–tháng 4 "widowmaker") có thể cung cấp thêm thông tin về kỳ vọng tồn kho cuối mùa đông.
+ *Tính hợp lệ nội tại (Internal validity):* dù đã dịch trễ PIT nghiêm ngặt (+1m/+3m), dữ liệu CPI và GDP tải từ FRED là chuỗi *đã hiệu chỉnh cuối cùng* (*final revised series*) chứ chưa phải ảnh chụp từng thời điểm công bố gốc (*ALFRED real-time vintage*). Tuy nhiên, kết quả loại trừ và SHAP xác nhận các biến vĩ mô đóng góp rất nhỏ so với `futures_basis` (vốn không bao giờ bị hồi tố), nên kết luận cốt lõi hoàn toàn vững chắc.
+ *Tính hợp lệ ngoại tại (External validity):* các kết quả gắn liền với cấu trúc hạ tầng đường ống và xuất khẩu LNG của trung tâm Henry Hub Bắc Mỹ; khi chuyển sang thị trường khí đốt Châu Âu (TTF) hoặc Châu Á (JKM), cần bổ sung trực tiếp biến tồn kho khí Châu Âu và cước vận tải tàu LNG.
+ *Tính hợp lệ kết luận thống kê (Statistical conclusion validity):* với 179 tháng kiểm thử có độ biến động rất lớn, công suất thống kê (*statistical power*) của kiểm định DM hai phía có hiệu chỉnh Holm–Bonferroni chưa đủ lớn để khẳng định chênh lệch nhỏ 0,025 USD/MMBtu trên mục tiêu EOM, dù các kiểm định định hướng PT và kết quả trên mục tiêu trung bình tháng đều đạt mức ý nghĩa áp đảo ($p < 10^(-4)$).

== Hướng phát triển trong tương lai

Trên nền tảng kiến trúc mô-đun sẵn có, hệ thống có thể mở rộng theo bốn hướng ưu tiên rõ ràng:
+ *Hồi quy phân vị bảo giác phân tầng theo mùa và chế độ (Regime-Conditional CQR):* tính riêng hai ngưỡng hiệu chuẩn $Q_t^("winter")$ và $Q_t^("summer")$ (hoặc chuẩn hóa điểm không tương thích theo độ biến động dự báo `GARCH(1,1)-t`) để nâng độ phủ mùa đông từ 60%–67% lên sát 80%.
+ *Tích hợp dữ liệu thực thời ALFRED và tồn kho ngầm hàng tuần EIA (tùy chọn có khóa):* thay thế chuỗi vĩ mô đã hiệu chỉnh bằng chuỗi bản gốc theo ngày công bố thực tế và bổ sung trực tiếp sai lệch tồn kho khí ngầm 5 năm của EIA.
+ *Bổ sung dữ liệu thời tiết phân giải cao và dòng chảy xuất khẩu LNG:* tích hợp dự báo thời tiết phân vùng địa lý (Texas, Đông Bắc, Trung Tây Hoa Kỳ) ở tần suất ngày cùng công suất nạp khí các nhà máy hóa lỏng LNG vịnh Mexico.
+ *Mô hình chuyển đổi chế độ (Markov-Switching) và tự động hóa MLOps:* triển khai quy trình tái huấn luyện tự động định kỳ qua GitHub Actions kết hợp cảnh báo trôi dạt phân phối (*concept drift*) khi sai số trượt vượt ngưỡng 2 độ lệch chuẩn.

// ============================================================================
// TÀI LIỆU THAM KHẢO
// ============================================================================
#pagebreak()
#heading(level: 1, numbering: none)[Tài liệu tham khảo]
#bibliography("refs.bib", title: none, style: "ieee")

// ============================================================================
// PHỤ LỤC A: BẢNG SỐ LIỆU CHI TIẾT VÀ TRUY XUẤT NGUỒN GỐC
// ============================================================================
#pagebreak()
#in-appendix.update(true)
#set heading(numbering: "A.1")
#counter(heading).update(0)
= Bảng số liệu chi tiết và truy xuất nguồn gốc

== Bảng phân tích loại trừ đặc trưng đầy đủ (21 cấu hình)

@tbl-app-ablation lưu trữ toàn bộ 21 dòng kết quả của thí nghiệm loại trừ 7 tổ hợp đặc trưng nhân quả trên ba mô hình đại diện (`reports/tables/feature_ablation.csv`).

#figure(
  caption: [Kết quả đầy đủ 21 cấu hình phân tích loại trừ 7 nhóm đặc trưng trên 179 tháng kiểm định cuốn chiếu (EOM Spot).],
  compact-table(
    columns: (20%, 17%, 9%, 9%, 9%, 9%, 11%, 8%, 8%),
    align: (left, left, right, right, right, right, right, right, right),
    [*Tập đặc trưng*], [*Mô hình*], [*MAE*], [*RMSE*], [*sMAPE*], [*Hướng*], [*Gain vs NC*], [*DM $p$*], [*$p_("Holm")$*],
    [`gas_only`], [`huber_linear`], [0,4826], [0,7535], [13,59], [50,57], [-0,0223], [0,069], [1,000],
    [`gas_only`], [`elastic_net`], [0,4663], [0,7433], [13,24], [51,70], [-0,0060], [0,393], [1,000],
    [`gas_only`], [`lightgbm_huber`], [0,4606], [0,7585], [12,99], [53,41], [-0,0002], [0,963], [1,000],
    [`gas_futures`], [`huber_linear`], [0,4431], [*0,6925*], [12,50], [55,11], [+0,0173], [0,411], [1,000],
    [`gas_futures`], [`elastic_net`], [0,4354], [0,6946], [12,28], [56,82], [+0,0249], [0,110], [1,000],
    [`gas_futures`], [`lightgbm_huber`], [0,4543], [0,7500], [12,74], [56,82], [+0,0060], [0,399], [1,000],
    [`gas_fundamentals`], [`huber_linear`], [0,5056], [0,8262], [14,16], [49,43], [-0,0453], [0,002], [0,032],
    [`gas_fundamentals`], [`elastic_net`], [0,4697], [0,7573], [13,31], [53,41], [-0,0094], [0,215], [1,000],
    [`gas_fundamentals`], [`lightgbm_huber`], [0,4657], [0,7653], [13,17], [48,86], [-0,0053], [0,278], [1,000],
    [`gas_oil`], [`huber_linear`], [0,4802], [0,7372], [13,67], [50,00], [-0,0199], [0,151], [1,000],
    [`gas_oil`], [`elastic_net`], [0,4625], [0,7342], [13,17], [50,00], [-0,0022], [0,765], [1,000],
    [`gas_oil`], [`lightgbm_huber`], [0,4558], [0,7466], [13,00], [55,68], [+0,0046], [0,514], [1,000],
    [`gas_macro_fin`], [`huber_linear`], [0,5063], [0,7767], [14,39], [51,14], [-0,0459], [0,037], [0,741],
    [`gas_macro_fin`], [`elastic_net`], [0,4681], [0,7387], [13,32], [46,59], [-0,0077], [0,367], [1,000],
    [`gas_macro_fin`], [`lightgbm_huber`], [0,4693], [0,7736], [13,22], [51,70], [-0,0090], [0,199], [1,000],
    [`gas_futures_fund`], [`huber_linear`], [0,4680], [0,7507], [13,23], [54,55], [-0,0077], [0,731], [1,000],
    [`gas_futures_fund`], [`elastic_net`], [0,4380], [0,7036], [12,35], [57,39], [+0,0223], [0,162], [1,000],
    [`gas_futures_fund`], [`lightgbm_huber`], [0,4534], [0,7414], [12,75], [57,95], [+0,0070], [0,335], [1,000],
    [`all_features`], [`huber_linear`], [0,4936], [0,7633], [14,14], [54,55], [-0,0332], [0,244], [1,000],
    [`all_features`], [`elastic_net`], [*0,4351*], [0,7047], [*12,20*], [59,09], [*+0,0253*], [0,131], [1,000],
    [`all_features`], [`lightgbm_huber`], [0,4542], [0,7467], [12,78], [*61,36*], [+0,0062], [0,293], [1,000],
  ),
) <tbl-app-ablation>

== Bảng phân rã sai số theo từng năm (2012–2026)

@tbl-app-yearly cung cấp đầy đủ MAE từng năm (USD/MMBtu) của tám mô hình tiêu biểu xuất trực tiếp từ `reports/tables/yearly_breakdown.csv`.

#figure(
  caption: [Chi tiết MAE (USD/MMBtu) theo từng năm kiểm thử 2012–2026 (15 năm, tổng 179 tháng).],
  compact-table(
    columns: (7%, 6%, 9%, 10%, 10%, 10%, 10%, 10%, 10%, 18%),
    align: (center, center, right, right, right, right, right, right, right, left),
    [*Năm*], [*Tháng*], [*Giá TB*], [*No-Change*], [*`NG=F`*], [*ElasticNet*], [*Huber*], [*SARIMAX*], [*LGBM*], [*Mô hình ML tốt nhất*],
    [2012], [12], [2,79], [0,293], [0,271], [0,320], [0,326], [0,393], [0,286], [`lightgbm_huber`],
    [2013], [12], [3,75], [0,245], [0,225], [0,252], [0,302], [0,329], [0,271], [`elastic_net`],
    [2014], [12], [4,27], [0,411], [0,384], [0,395], [0,450], [0,375], [0,413], [`sarimax`],
    [2015], [12], [2,56], [0,162], [0,131], [0,113], [0,132], [0,115], [0,100], [`lightgbm_huber`],
    [2016], [12], [2,62], [0,266], [0,221], [0,253], [0,254], [0,300], [0,253], [`lightgbm_huber`],
    [2017], [12], [3,02], [0,265], [0,281], [0,258], [0,290], [0,283], [0,312], [`elastic_net`],
    [2018], [12], [3,12], [0,395], [0,373], [0,409], [0,373], [0,404], [0,369], [`ensemble_top3`],
    [2019], [12], [2,53], [0,183], [0,114], [0,127], [0,154], [0,127], [0,175], [`sarimax`],
    [2020], [12], [2,05], [0,315], [0,309], [0,280], [0,314], [0,284], [0,319], [`elastic_net`],
    [2021], [12], [3,76], [0,439], [0,459], [0,496], [0,440], [0,459], [0,419], [`lightgbm_huber`],
    [2022], [12], [6,38], [1,710], [1,621], [1,651], [*1,577*], [1,641], [1,708], [*`huber_linear`*],
    [2023], [12], [2,55], [0,317], [0,423], [0,365], [0,428], [0,398], [0,327], [`lightgbm_huber`],
    [2024], [12], [2,20], [0,462], [0,387], [0,409], [0,400], [0,384], [0,432], [`sarimax`],
    [2025], [12], [3,45], [0,498], [0,491], [0,464], [0,540], [0,520], [0,475], [`elastic_net`],
    [2026], [11], [3,31], [0,989], [0,680], [0,761], [*0,685*], [0,711], [0,987], [*`huber_linear`*],
  ),
) <tbl-app-yearly>

== Bảng đối chiếu truy xuất 1-1 từ số liệu báo cáo đến tệp nguồn

Nhằm đảm bảo khả năng kiểm toán và tái lập hoàn toàn theo chuẩn nghiên cứu mở, @tbl-provenance ánh xạ trực tiếp mọi bảng biểu, số liệu và hình vẽ trong báo cáo tới tệp nguồn cùng lệnh sinh tương ứng trong kho mã `Gas-Prediction`.

#figure(
  caption: [Bảng ánh xạ truy xuất 1-1 giữa nội dung báo cáo và tệp nguồn sinh tự động trong kho mã.],
  compact-table(
    columns: (28%, 36%, 36%),
    align: (left, left, left),
    [*Hạng mục trong báo cáo*], [*Tệp dữ liệu / Hình nguồn*], [*Lệnh tái lập trong môi trường `.venv`*],
    [Dữ liệu thô 30 chuỗi & chữ ký SHA-256], [`data/raw/*.csv`, `data/raw/manifest.json`], [`python -m src.collect`],
    [Kiểm toán 370.660 dòng, PIT & đối chiếu chéo], [`reports/tables/cleaning_log.csv`, `cross_check.csv`, `gas_gaps.csv`, `data/processed/monthly.csv`], [`python -m src.clean`],
    [Chẩn đoán kinh tế lượng & Hình 01–09], [`stationarity_tests.csv`, `granger_causality.csv`, `vif_table.csv`, `event_study.csv`, `figures/01..09.svg`], [`python -m src.eda`],
    [Kiểm định 179 tháng, CQR, SHAP, Hình 10–15], [`backtest.csv`, `feature_ablation.csv`, `probabilistic_results.csv`, `sensitivity_analysis.csv`, `live_forecast.json`], [`python -m src.model`],
    [Phân tích 15 năm, Top-10, quét siêu tham số], [`yearly_breakdown.csv`, `worst_errors_top10.csv`, `elasticnet_alpha_sweep.csv`, `window_sensitivity.csv`, `figures/17..19.svg`], [`python -m src.deep_analysis`],
    [Kiến trúc, *What-If*, UML, mô phỏng kinh tế], [`whatif_scenarios.csv`, `economic_simulation.csv`, `system_architecture.svg`, `figures/16,20,21,22.svg`], [`python -m src.make_diagrams; python -m src.extra_figures`],
    [Kiểm thử tự động 44/44 & kiểm chứng BPTT], [`tests/test_pipeline.py`, `test_evaluate.py`, `test_modeling.py`, `test_app.py`], [`python -m pytest -q`],
    [Bảng điều khiển tương tác 4 thẻ], [`app.py`], [`streamlit run app.py`],
  ),
) <tbl-provenance>
