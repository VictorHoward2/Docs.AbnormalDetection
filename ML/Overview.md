Bối cảnh: Hiện nay có nhiều người dùng thi thoảng cảm thấy điện thoại mình bị hack, bị phần mềm nghe lén, thu thập thông tin, điều khiển từ xa, ... 
Giải pháp đang được coi trọng: Xây dựng một ML nhận đầu vào là dữ liệu về thói quen sử dụng điện thoại của người dùng trong vòng n ngày đầu tiên (n>=30), rồi sau sử dụng ML đó để tiếp tục nhận diện xem ngày thứ n + 1 có dấu hiệu nào bất thường hay không, nếu có thì lấy ra các dấu hiệu bất thường, nếu không có thấy dấu hiệu bất thường thì tiếp tục sử dụng ngày đó để train cho ML. Xác định tính khả thi, vấn đề khi gặp phải, biết rằng hiện tại giải pháp đang hướng tới việc cài đặt ML trực tiếp trên điện thoại người dùng và liệu có thể train ML trực tiếp trên điện thoại người dùng mỗi ngày không?

Bài toán ML tương ứng
Đây là bài toán Unsupervised Anomaly Detection theo chuỗi thời gian (time series anomaly detection).
Hai hướng tiếp cận chính:
1, Isolation Forest / One-Class SVM / LOF (non-deep)
    Dữ liệu dạng feature vector (gộp hoặc trung bình 8 slot).
    Huấn luyện bằng n ngày đầu tiên → mô hình “bình thường”.
    Dự đoán ngày n+1 → tính score bất thường.
2, Autoencoder / LSTM Autoencoder (deep learning)
    Mỗi người dùng = chuỗi hành vi theo ngày.
    Train mô hình tái tạo chuỗi → khi reconstruction error cao → bất thường.

Quy trình xử lý đề xuất
| Giai đoạn                              | Mục tiêu                                          | Mô hình gợi ý                          |
| -------------------------------------- | ------------------------------------------------- | -------------------------------------- |
| 1️⃣ Tiền xử lý                         | Chuẩn hóa dữ liệu, tạo feature vector             | Normalize, min-max, flatten hoặc PCA   |
| 2️⃣ Huấn luyện “thói quen bình thường” | Học mẫu hành vi đặc trưng trong 30 ngày đầu       | Isolation Forest / Autoencoder         |
| 3️⃣ Dự đoán ngày mới                   | Tính anomaly score                                | Nếu score > threshold → bất thường     |
| 4️⃣ Phân tích nguyên nhân              | Tra cứu trong `details` → xác định event gây lệch | Lọc theo key feature có biến động mạnh |
