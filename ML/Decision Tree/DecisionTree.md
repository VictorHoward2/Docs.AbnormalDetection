
---

## 🎯 Bài toán

Ta có tập dữ liệu nhỏ về việc **dự đoán có mua sản phẩm hay không** dựa trên 3 yếu tố:

| ID | Tuổi       | Thu nhập   | Học sinh? | Mua sản phẩm? |
| -- | ---------- | ---------- | --------- | ------------- |
| 1  | Trẻ        | Cao        | Không     | Không         |
| 2  | Trẻ        | Cao        | Có        | Không         |
| 3  | Trung niên | Cao        | Không     | Có            |
| 4  | Già        | Trung bình | Không     | Có            |
| 5  | Già        | Thấp       | Có        | Có            |
| 6  | Già        | Thấp       | Không     | Không         |
| 7  | Trung niên | Thấp       | Có        | Có            |
| 8  | Trẻ        | Trung bình | Không     | Không         |
| 9  | Trẻ        | Thấp       | Có        | Có            |
| 10 | Già        | Trung bình | Có        | Có            |

---

## 🧩 Bước 1: Tính Entropy của toàn bộ tập dữ liệu

Ta có 10 mẫu:

* **6 Có mua**
* **4 Không mua**

[
Entropy(S) = -p(+) \log_2(p(+)) - p(-) \log_2(p(-))
]
[
= -\frac{6}{10}\log_2(\frac{6}{10}) - \frac{4}{10}\log_2(\frac{4}{10})
]
[
= -0.6 \times (-0.737) - 0.4 \times (-1.322) ≈ 0.971
]

👉 **Entropy(S) = 0.971**

---

## 🧩 Bước 2: Tính Entropy và Information Gain cho từng thuộc tính

### (A) **Thuộc tính: Tuổi**

Giá trị có thể: Trẻ, Trung niên, Già.

#### - Nhóm Trẻ:

| ID | Mua?  |
| -- | ----- |
| 1  | Không |
| 2  | Không |
| 8  | Không |
| 9  | Có    |

=> 3 Không, 1 Có
[
Entropy(Trẻ) = -\frac{3}{4}\log_2(\frac{3}{4}) - \frac{1}{4}\log_2(\frac{1}{4}) = 0.811
]

#### - Nhóm Trung niên:

| 3, 7 | → 2 Có → Entropy = 0.0 |

#### - Nhóm Già:

| 4, 5, 6, 10 | → 3 Có, 1 Không |
[
Entropy(Già) = -\frac{3}{4}\log_2(\frac{3}{4}) - \frac{1}{4}\log_2(\frac{1}{4}) = 0.811
]

#### → Entropy trung bình cho “Tuổi”

[
Entropy(Tuổi) = \frac{4}{10}(0.811) + \frac{2}{10}(0) + \frac{4}{10}(0.811) = 0.649
]

#### → Information Gain:

[
Gain(Tuổi) = 0.971 - 0.649 = 0.322
]

---

### (B) **Thuộc tính: Thu nhập**

Giá trị: Cao, Trung bình, Thấp.

#### - Nhóm Cao: (ID 1, 2, 3)

| Không, Không, Có | → 1 Có, 2 Không |
[
Entropy(Cao) = 0.918
]

#### - Nhóm Trung bình: (ID 4, 8, 10)

| Có, Không, Có | → 2 Có, 1 Không |
[
Entropy(Trung bình) = 0.918
]

#### - Nhóm Thấp: (ID 5, 6, 7, 9)

| Có, Không, Có, Có | → 3 Có, 1 Không |
[
Entropy(Thấp) = 0.811
]

#### → Entropy(Thu nhập)

[
Entropy(Thu nhập) = \frac{3}{10}(0.918) + \frac{3}{10}(0.918) + \frac{4}{10}(0.811) = 0.884
]
[
Gain(Thu nhập) = 0.971 - 0.884 = 0.087
]

---

### (C) **Thuộc tính: Học sinh**

Giá trị: Có / Không

#### - Nhóm Có: (ID 2, 5, 7, 9, 10)

→ 4 Có, 1 Không
[
Entropy(Có) = -\frac{4}{5}\log_2(\frac{4}{5}) - \frac{1}{5}\log_2(\frac{1}{5}) = 0.722
]

#### - Nhóm Không: (ID 1, 3, 4, 6, 8)

→ 2 Có, 3 Không
[
Entropy(Không) = -\frac{3}{5}\log_2(\frac{3}{5}) - \frac{2}{5}\log_2(\frac{2}{5}) = 0.971
]

#### → Entropy(Học sinh)

[
Entropy(Học sinh) = \frac{5}{10}(0.722) + \frac{5}{10}(0.971) = 0.846
]
[
Gain(Học sinh) = 0.971 - 0.846 = 0.125
]

---

## 🧮 Kết luận bước 1

| Thuộc tính | Entropy sau chia | Information Gain |
| ---------- | ---------------- | ---------------- |
| Tuổi       | 0.649            | **0.322**        |
| Thu nhập   | 0.884            | 0.087            |
| Học sinh   | 0.846            | 0.125            |

→ **Chọn "Tuổi" làm nút gốc (root node)** vì có Information Gain cao nhất.

---

## 🌳 Bước 3: Chia nhánh theo “Tuổi”

```
                 [Tuổi?]
           /Trẻ     |Trung niên   \Già
```

### Nhánh 1: Tuổi = Trung niên

* Dữ liệu: toàn bộ “Có mua” → Entropy = 0
  → Lá: **Mua sản phẩm = Có**

### Nhánh 2: Tuổi = Trẻ

Dữ liệu con: (1, 2, 8, 9) → 3 Không, 1 Có
Entropy = 0.811
→ Tiếp tục chia nhánh trên thuộc tính khác.

Ta thử chia tiếp nhánh này theo “Học sinh”.

#### - Học sinh = Có: (2, 9)

→ 1 Không, 1 Có → Entropy = 1.0

#### - Học sinh = Không: (1, 8)

→ 2 Không → Entropy = 0.0

→ **Information Gain(Học sinh trong nhóm Trẻ)** = 0.811 − (0.5×1 + 0.5×0) = 0.311
→ Chọn “Học sinh” làm node con.

```
Tuổi=Trẻ
   ├── Học sinh=Không → Không mua
   └── Học sinh=Có → (Cần chia thêm)
```

Ở nhánh “Học sinh = Có”, ta có (2, 9):

* 2: Cao → Không
* 9: Thấp → Có
  → chia tiếp theo “Thu nhập” là hợp lý.

---

## 🌲 Cây quyết định hoàn chỉnh (đã cắt tỉa đơn giản)

```
                         [Tuổi?]
               /Trẻ            |Trung niên             \Già
         [Học sinh?]          (Có mua)            [Thu nhập?]
        /        \                                 /       \
   Không        Có                            Trung bình   Thấp
 (Không mua)  [Thu nhập?]                     (Có mua)     (Có mua)
             /        \
          Cao        Thấp
       (Không mua)  (Có mua)
```

---

## 🔍 Dự đoán thử

Ví dụ:
Một người **Trẻ**, **Cao**, **Học sinh = Có**
→ Tuổi = Trẻ → Học sinh = Có → Thu nhập = Cao
→ ✅ Dự đoán: **Không mua**

---

## 📘 Tổng kết quá trình

| Bước | Nội dung                               | Kết quả                         |
| ---- | -------------------------------------- | ------------------------------- |
| 1    | Tính Entropy tổng thể                  | 0.971                           |
| 2    | Tính Information Gain cho các feature  | Tuổi có IG cao nhất             |
| 3    | Chọn "Tuổi" làm nút gốc, tiếp tục chia | Theo "Học sinh", rồi "Thu nhập" |
| 4    | Dự đoán trên cây                       | Theo điều kiện các nhánh        |

---

