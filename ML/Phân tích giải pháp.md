
# Tổng quan nhanh (bối cảnh)

* Dữ liệu mỗi **ngày** là một vector hành vi (mỗi feature có 8 slot ⇒ có thể flatten thành `F × 8` chiều).
* Bạn có **~30 bản ghi** (ngày) ban đầu để train “mẫu bình thường” cho từng thiết bị cá nhân.
* Yêu cầu: phát hiện bất thường ngày kế tiếp; nếu bình thường thì dùng dữ liệu đó để cập nhật mô hình.

---

# Tiêu chí đánh giá chung (dùng xuyên suốt phân tích)

1. **Yêu cầu dữ liệu tối thiểu**: liệu mô hình cần nhiều mẫu để học “thói quen”?
2. **Độ nhạy / false positives**: với 30 ngày, hệ giữ threshold thế nào?
3. **Chi phí tính toán (train / inference)**: CPU, RAM, thời gian, battery.
4. **Khả năng triển khai Android**: có thư viện, chuyển đổi sang TFLite/PyTorch Mobile, hay phải viết lại.
5. **Khả năng train on-device hàng ngày / incremental**: có hỗ trợ online / incremental update không?
6. **Giải thích & gỡ lỗi**: có thể cho biết feature gây anomaly không?

---

# 1) Isolation Forest

**Ý tưởng**: xây cây cô lập (ensemble of isolation trees) để đo “anomaly score” — điểm càng cao => càng bất thường.

Ưu điểm

* Hoạt động tốt với dữ liệu không gắn nhãn (unsupervised).
* Tương đối mạnh với outliers tuýp “point anomalies”.
* Kết quả giải thích được: có thể tra cứu feature đóng góp (khó nhưng có cách ước lượng).

Nhược điểm / Vấn đề

* **Dữ liệu ít (30 ngày)**: có thể train được, nhưng kết quả **kém ổn định** — isolation forest cần đủ mẫu để cây “học” phân bố. Với 30 samples, model dễ **overfit** (một vài điểm gây phân bố thành “bình thường” lệch).
* **Ngưỡng (threshold)**: khó chọn threshold hợp lý; cần calibration (ví dụ holdout vài ngày để tune).
* **On-device training**: bản thân thuật toán không quá nặng nếu số cây, chiều dữ liệu nhỏ. Nhưng:

  * Không có implementation “sẵn” trong Android Java/Kotlin như sklearn. Cần:

    * port code Java/Kotlin (không quá khó), hoặc
    * train server-side rồi chuyển model (trees) sang client (kích thước model nhỏ).
  * Training trên device với 30 samples là khả thi về CPU/RAM (vài chục KB–MB), nhưng tốn battery khi training thường xuyên (nhưng mỗi ngày re-train trên 30 sample không lớn).
* **Inference**: rất nhẹ — chạy nhanh, ít memory.
* **Incremental training**: IsolationForest chuẩn không hỗ trợ incremental learning; cần retrain toàn bộ ensemble khi thêm ngày mới.

Khi nên dùng

* Khi bạn ưu tiên inference nhẹ, muốn triển khai nhanh, và chấp nhận retrain toàn bộ mỗi khi cập nhật (hoặc retrain server-side).

---

# 2) One-Class SVM (OC-SVM)

**Ý tưởng**: học vùng “bình thường” trong không gian đặc trưng; điểm rời vùng bị đánh dấu bất thường.

Ưu điểm

* Hiệu quả trên một số tập dữ liệu kích thước vừa (và các kernel khác nhau).

Nhược điểm / Vấn đề

* **Dữ liệu ít**: OC-SVM có thể làm việc với ít dữ liệu hơn deep models, nhưng **rất nhạy** đến hyperparameters (kernel, nu, gamma). Với 30 ngày, khả năng **underfitting hoặc overfitting** cao nếu không tune kỹ.
* **Tính toán**: training cost O(n³) trong cài đặt chuẩn => **không phù hợp để train trên thiết bị** (dù n=30 thì chi phí không lớn, nhưng implementation và numeric stability là vấn đề).
* **Triển khai Android**: thiếu implementation native; có thể dùng lib C++ (libsvm) build cho Android — nhưng phức tạp.
* **Incremental learning**: không dễ; cần retrain toàn bộ khi có sample mới.
* **Inference**: nhẹ-moderate, phụ thuộc số support vectors.

Khi nên dùng

* Thí nghiệm ban đầu trong môi trường offline/server để benchmark. **Không khuyến nghị train trực tiếp trên hàng triệu thiết bị** hoặc làm baseline on-device cho mọi người.

---

# 3) LOF (Local Outlier Factor) — non-deep

**Ý tưởng**: so sánh mật độ điểm với mật độ của neighbors; điểm có mật độ thấp hơn neighbor => anomaly.

Ưu điểm

* Đặc biệt tốt với nhóm outliers kiểu “mật độ thấp”.
* Cấu trúc đơn giản, interpretability khá tốt (neighborhood-based).

Nhược điểm / Vấn đề

* **Dữ liệu ít**: LOF dựa trên k-nearest neighbors; với n≈30, việc chọn k (ví dụ k=5) làm cho kết quả biến động lớn — dễ ra false positives.
* **Tính toán**: cần tính khoảng cách toàn bộ (O(n²)), với n nhỏ thì OK. Nhưng nếu bạn dùng features flatten lớn (F×8 chiều), tính distance cao-dim có vấn đề (curse of dimensionality).
* **On-device**: inference (tính LOF cho 1 sample so với lịch sử 30) là khả thi trực tiếp trên device (tính khoảng cách tới 30 vec). Training không có — LOF là thuật toán không “train” nhưng cần lưu lịch sử.
* **Incremental**: dễ — chỉ cần thêm sample vào buffer (vòng tròn 30 ngày) và tính lại LOF, không cần retrain nặng.

Khi nên dùng

* Nếu bạn muốn approach “memory-based” nhỏ, có thể dùng như baseline on-device: **lưu 30 ngày**, mỗi ngày compute LOF của ngày mới so với lịch sử — đơn giản, dễ triển khai.

---

# 4) Autoencoder (AE — dense feedforward)

**Ý tưởng**: học nén-tái tạo vector ngày; reconstruction error lớn ⇒ anomaly.

Ưu điểm

* Mạnh trong việc học cấu trúc nhiều chiều, có thể capture tương tác feature-slot.
* Có thể gắn thêm bottleneck nhỏ giúp generalize.

Nhược điểm / Vấn đề

* **Dữ liệu ít (30 ngày)**: deep autoencoder dễ bị overfit với dữ liệu nhỏ — sẽ “ghi nhớ” từng ngày và reconstruction error sẽ rất nhỏ, dẫn đến **không phát hiện anomaly** (hay phát hiện quá nhạy). Cần regularization, data augmentation, hoặc pretraining.
* **Tài nguyên**:

  * **Training**: nếu mạng nhỏ (ví dụ: input 100–500 dim, 1–2 hidden layers nhỏ), training trên 30 sample là cực nhanh, nhưng không hiệu quả. Để cho AE có ích cần nhiều data hoặc pretraining trên tập lớn (population-level) rồi fine-tune cá nhân.
  * **Inference**: nhẹ-moderate; AE nhỏ có thể được export sang **TensorFlow Lite** hoặc **PyTorch Mobile** → inference on-device nhanh, low-latency.
* **On-device training**:

  * Fine-tuning một AE nhỏ trên device mỗi ngày có thể **khá tốn năng lượng** nhưng **khả thi** nếu:

    * Mạng nhỏ (kB–MB), epochs ít (vài chục), và huấn luyện vào lúc máy cắm sạc + Wi-Fi.
    * Sử dụng TFLite with on-device training (TFLite supports training APIs limited) — nhưng thao tác kỹ thuật khá phức tạp.
* **Explainability**: reconstruction error per-feature có thể chỉ ra feature nào đóng góp nhiều — tốt cho phân tích nguyên nhân.

Khi nên dùng

* Nếu bạn **có thể thu thập dữ liệu population-level** (nhiều user) để pretrain một AE chung, rồi **fine-tune on-device** (transfer learning), AE là lựa chọn cân bằng giữa hiệu năng và khả năng giải thích.

---

# 5) LSTM Autoencoder (sequence model)

**Ý tưởng**: model tuần tự (sequence) học chuỗi ngày hoặc chuỗi slot trong ngày; capture temporal patterns.

Ưu điểm

* Mạnh khi mẫu có **mối tương quan thời gian** dài (ví dụ: pattern qua nhiều ngày).
* Có thể phát hiện drift trong trend dài hạn.

Nhược điểm / Vấn đề

* **Dữ liệu ít**: LSTM cần nhiều sequence để generalize; 30 ngày là **rất ít** — model sẽ overfit hoặc không học được pattern đủ.
* **Tài nguyên**:

  * Training LSTM nặng hơn AE dense; inference cũng nặng hơn, tuy nhiên **inference** trên LSTM nhỏ vẫn khả thi với TFLite.
  * **On-device training hàng ngày**: **không khuyến nghị** — tốn CPU, battery; chỉ thực hiện khi cắm sạc và ít频繁.
* **Triển khai**: cần dùng TensorFlow/Keras → chuyển sang TFLite. Kỹ thuật phức tạp hơn so với AE.
* **Incremental learning**: không có native incremental; phải retrain hoặc dùng truncated BPTT fine-tune.

Khi nên dùng

* Khi bạn có đủ dữ liệu (nhiều ngày, nhiều thiết bị) và cần bắt pattern chuỗi phức tạp. Nên pretrain server-side, chỉ inference on-device, hoặc dùng federated learning.

---

# Vấn đề chung khi dữ liệu **rất ít** (≈30 ngày)

1. **Không đủ để train model phức tạp** (AE/LSTM) cá nhân mà không overfit.
2. **Thresholding** khó khăn — cần cơ chế adaptive threshold (ví dụ: percentile-based over historical scores).
3. **Cold start**: giai đoạn đầu (ngày 1–30) có thể dùng rule-based detection (hard rules trên sự kiện rủi ro cao) để bảo vệ.
4. **Độ biến thiên hành vi cá nhân**: 30 ngày có thể chưa phản ánh thói quen (kỳ nghỉ, thay đổi lịch làm việc). Cần time-window dài hơn nếu có thể.

---

# Khả năng triển khai **on-device** (Android) — thực tế & gợi ý

## Thư viện & công cụ thường dùng

* **Inference**: TensorFlow Lite (TFLite), PyTorch Mobile — hỗ trợ model nhỏ (AE, LSTM) inference nhanh.
* **Training on-device**: TFLite có experimental on-device training APIs; PyTorch Mobile hỗ trợ một số fine-tune. Cài đặt phức tạp.
* **Classic algorithms (IsolationForest, LOF)**: không có “one-click” Java/Kotlin libs như sklearn; nhưng:

  * LOF / distance computations dễ viết thủ công (vì n nhỏ).
  * IsolationForest có thể port hoặc lưu cây dạng cấu trúc JSON và thực thi inference bằng code nhẹ.

## Tính toán & bộ nhớ (ước lượng thực tế)

> Lưu ý: các con số dưới là ước lượng qualitative (order-of-magnitude), tuỳ device (CPU/ARM, RAM).

* **LOF (n=30, dim~200)**

  * Lưu lịch sử: ~30 × 200 × 8 bytes ≈ 48 KB → rất nhỏ.
  * Tính distance: 30 dot products → <10 ms trên CPU smartphone.
  * Battery: rất nhỏ.

* **IsolationForest (ensemble 50 trees, small depth)**

  * Model size: vài 10s–100s KB.
  * Inference: vài ms per tree.
  * Training on-device: retrain ensemble có thể tốn vài 100s ms– vài s (tùy implement).

* **Autoencoder small (input 200 → hidden 64 → bottleneck 16)**

  * Model size: ~tens–hundreds KB.
  * Inference: <50 ms.
  * On-device fine-tune 1–10 epochs: có thể vài s–tens s và tiêu thụ đáng kể CPU/battery.

* **LSTM small**

  * Model size: ~hundreds KB – vài MB.
  * Inference: tens–hundreds ms.
  * Training: costly — không phù hợp cho frequent on-device retrain.

## Chiến lược khả thi

1. **Hybrid (đề xuất thực tế)**:

   * **Rule-based** real-time alert cho sự kiện rủi ro cao (usb debugging on, unknown installer, device admin enabled, sim change...) — ngay lập tức cảnh báo user.
   * **On-device lightweight anomaly detection**: LOF (kNN-based) hoặc IsolationForest (small ensemble) dùng 30–90 ngày lịch sử → inference on-device.
   * **Server-side heavy model**: pretrain AE/LSTM trên tập dữ liệu population-level; export weights → deploy TFLite to device for inference. Optionally allow scheduled **fine-tune on-device** when device charging + Wi-Fi.
   * **Federated learning** (nếu muốn improve model chung mà giữ privacy): server coordinate; device compute local gradient; server aggregate (kỹ thuật phức tạp).

2. **When on-device training reasonable**:

   * Nếu chỉ fine-tune một mạng AE *nhỏ* và bạn **chỉ làm điều này khi thiết bị cắm sạc + Wi-Fi**, on-device update hàng vài ngày là khả thi.
   * Tuyệt đối tránh retrain liên tục nền (battery drain + UX tệ).

---

# Vấn đề operational / đối mặt khi triển khai thực tế

1. **False positives (FP)**: cảnh báo nhiều → user bỏ qua. Cần UI/UX để giải thích (ví dụ: “phát hiện cài app ngoài CH Play vào 03:15”).
2. **Concept drift**: hành vi người dùng thay đổi theo thời gian → cần adaptive thresholds hoặc periodic retrain.
3. **Adversarial behavior**: attacker có thể dàn trải hoạt động để tránh detection (low-and-slow); sequence-aware methods (LSTM) tốt hơn nhưng đòi nhiều dữ liệu.
4. **Privacy & legal**: logs chi tiết (package names, timestamps) có thể nhạy cảm — xử lý on-device hoặc mã hoá/ẩn danh khi gửi server.
5. **Heterogeneous devices**: hiệu năng khác nhau; cần fallback cho low-end devices (chỉ rules + LOF).
6. **Robustness**: missing data, timezone changes, daylight saving, slot alignment — tiền xử lý phải chuẩn.
7. **Metric / evaluation**: không có ground truth → cần định danh nhãn (labelling) ít nhất trên tập nhỏ để đánh giá precision/recall. Dùng simulated attacks để benchmark.

---

# Phân tích so sánh tóm tắt (bảng ngắn)

| Model           |                              Dữ liệu ít (30d) |                      On-device train | On-device inference |           Khả năng giải thích | Độ phức tạp triển khai |
| --------------- | --------------------------------------------: | -----------------------------------: | ------------------: | ----------------------------: | ---------------------: |
| LOF             |    Tương đối ổn (nhưng k small làm biến động) | Không cần train, chỉ cần lưu lịch sử |             Rất nhẹ |           Rất tốt (neighbors) |                   Thấp |
| IsolationForest |        Khoảng ổn nhưng dễ biến động với n nhỏ |       Có (retrain toàn bộ) — khả thi |             Rất nhẹ |                    Trung bình |                  Trung |
| One-Class SVM   |                Khó tune, rủi ro over/underfit |                    Không khuyến nghị |        Nhẹ-moderate |                          Thấp |                    Cao |
| Autoencoder     | Kém với 30d nếu ko pretrain; tốt nếu pretrain |              Fine-tune khả thi (tốn) |        Nhẹ-moderate | Tốt (per-feature recon error) |              Trung-cao |
| LSTM-AE         |                   Kém với 30d; cần nhiều data |       Không khuyến nghị thường xuyên |            Moderate |              Tốt cho temporal |                    Cao |

---

# Lộ trình triển khai thử nghiệm (recommended MVP)

1. **Phase 0 — Rule-based protection** (immediate): phát hiện và alert các sự kiện rủi ro cao (usb debugging on, unknown installer, device admin, sim change, uninstall biometric, etc.).
2. **Phase 1 — Lightweight on-device anomaly baseline**:

   * Implement **LOF (kNN)** trên buffer 30–90 ngày để detect ngày bất thường.
   * Đồng thời build **IsolationForest** (server-side or on-device with small ensemble) để so sánh.
   * Triển khai UI/UX: show lỗi, allow user feedback (false positive, confirm compromise).
3. **Phase 2 — Population pretrain + on-device inference**:

   * Thu thập (ẩn danh) dữ liệu để pretrain **Autoencoder** hoặc **LSTM-AE** server-side.
   * Export model → TFLite → inference on-device (fast).
   * Nếu đủ confident, enable scheduled **on-device fine-tune** (cắm sạc + Wi-Fi).
4. **Phase 3 — Improve via federated learning (optional)**:

   * Nếu privacy là mục tiêu, xếp federated learning để aggregate improvements mà không gửi raw logs.
5. **Monitoring & labelling**:

   * Thiết lập workflow để thu thập label (người dùng xác nhận compromise / false positive) để đo và cải tiến.

---

# Quy tắc triển khai on-device an toàn (best practices)

* Chỉ train khi **thiết bị cắm sạc và trên Wi-Fi**; giới hạn mỗi lần fine-tune (số epochs, CPU usage).
* Giữ **model nhỏ** (< 1–2 MB) cho performance ổn.
* Bảo mật model & logs (encrypt at rest); nếu gửi bất kỳ data lên server => anonymize & get consent.
* Có fallback: nếu device quá yếu, bật chỉ rule + LOF on-device và gửi minimal telemetry (consent) để phân tích server-side.

---

# Kết luận & khuyến nghị ngắn gọn

* Với **chỉ 30 ngày dữ liệu**:

  * **LOF** hoặc **IsolationForest (small)** là lựa chọn **khởi đầu thực tế** cho on-device detection vì triển khai nhanh, inference nhẹ.
  * **One-Class SVM** ít phù hợp vì khó tune & triển khai.
  * **Autoencoder/LSTM** **không đủ dữ liệu** để train cá nhân tốt — tuy nhiên **pretrain trên dữ liệu population** rồi **inference on-device** (với khả năng fine-tune rất thận trọng) là chiến lược mạnh nhất về lâu dài.
* **On-device training hàng ngày**: khả thi cho mô hình nhỏ / fine-tune khi thiết bị cắm sạc; **không khuyến nghị** retrain nặng (LSTM/full AE) hàng ngày.
* **Hybrid approach** (rules + LOF/IF on-device + pretrain AE server-side) là con đường thực dụng nhất.

---

