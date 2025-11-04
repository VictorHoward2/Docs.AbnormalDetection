# Isolation Forest

---

## 1. iTree là “tế bào gốc” của Isolation Forest

* **Isolation Forest (iForest)** = tập hợp của **nhiều Isolation Tree (iTree)**.
* Mỗi **iTree** được huấn luyện bằng **subsample (một tập dữ liệu con) ngẫu nhiên** của dữ liệu.
* iTree có nhiệm vụ duy nhất: **cô lập điểm dữ liệu** (isolate). Hay nói cách khác, chia tách dữ liệu sao cho mỗi dữ liệu rơi vào một lá (leaf) riêng biệt của cây.


---

## 2. Isolation Forest = Rừng các iTree

Công thức tổng quát:
```
1 Isolation Forest = nhiều iTree
1 iTree = nhiều Node
```
Mỗi iTree được xây **độc lập** với nhau:

* **Bộ subsample (ψ)** (các dữ liệu để tạo tree) của mỗi iTree là **ngẫu nhiên**, 
* **Cách cô lập dữ liệu (split)** trong mỗi iTree là **ngẫu nhiên**.

Mỗi Node trong iTree sẽ chia tập dữ liệu hiện tại thành 2 phần dựa trên:
* **1 feature** được chọn **ngẫu nhiên**,
* **1 ngưỡng (threshold)** được chọn **ngẫu nhiên** nằm trong khoảng giá trị hiện tại của feature đó.

---

## 3. Cách thức hoạt động

Ví dụ ta có 10 điểm dữ liệu như sau:
```
A: (5, 5)
B: (6, 5)
C: (5, 6)
D: (6, 6)
E: (5, 4)
F: (4, 5)
G: (50,50)    ← outlier (rất lệch)
H: (45,48)    ← outlier (lệch nhưng ít hơn G)
I: (5, 7)
J: (7, 5)
```
Dễ dàng nhận thấy: 
```
Cụm bình thường ≈ các điểm quanh (5,5). 
G và H là các điểm bất thường.
```

Chúng ta sẽ sử dụng Isolation Forest để phát hiện các điểm bất thường này. Giả sử thiết lập Isolation Forest chúng ta dùng có các tham số sau:
* Số lượng iTree (n_estimators) = 3
* Kích thước mẫu (subsample) dùng để xây mỗi iTree 𝜓 = 8
* Khi xây iTree, bước chia mỗi node sẽ: chọn 1 feature ngẫu nhiên (x hoặc y) và chọn ngưỡng (threshold) ngẫu nhiên nằm trong khoảng giá trị hiện tại của feature đó. (Tức là iTree dùng chia ngẫu nhiên — đây là điểm mấu chốt.)
Lưu ý: trong thực tế bạn dùng hàng trăm cây iTree; mình dùng 3 iTree để minh họa từng bước và phép tính. 

---


# 4. Xây 3 iTree mẫu và tính path length

> Quy ước: "**path length**" tính là **số lần phân chia (edges) đi từ root tới node lá - node còn lại 1 điểm dữ liệu duy nhất**. Path length tại root quy ước = 0, nếu một split tách điểm thành node size 1 (node lá) ngay lần đầu thì tại đó path length = 1, v.v.

### Tree 1 — mẫu (S_1 = {A,B,C,D,E,F,G,H}) (không có I,J)

* **Root (depth 0)**: chọn feature **x**, threshold **10** (phân chia trái: x < 10 và phải: x ≥ 10).

  * Left node: {A,B,C,D,E,F} (cụm)
  * Right node: {G(50,50), H(45,48)} (hai outlier)
* **Right node (depth 1)**: chọn feature **x**, threshold **47** →

  * Left: H (x=45) → size=1 → **H path length = 2**
  * Right: G (x=50) → size=1 → **G path length = 2**
* **Left subtree (cụm) tiếp tục** (ví dụ các split ngẫu nhiên tiếp theo đưa tới cô lập từng điểm):

  * Để phân tách từ A –> F sẽ cần thêm 3 bước chia để cô lập điểm A → ví dụ **A path length = 4**.

**Kết quả Tree1 (ví dụ):**

* path(A) = 4, path(G) = 2, path(H) = 2

---

### Tree 2 — mẫu (S_2 = {A,B,C,D,E,I,J,G}) (có G, không có H)

* **Root (depth 0)**: chọn feature **y**, threshold **10** →

  * Left: {A,B,C,D,E,I,J} (cụm)
  * Right: {G} (vì G.y = 50)
* **Right node (depth 1)**: {G} → đã size=1 → **G path length = 1**
* **Cụm còn lại**: A sẽ bị chia nhiều lần → ví dụ **A path length = 5** (do tách dần).

**Kết quả Tree2 (ví dụ):**

* path(A) = 5, path(G) = 1

* **Với H (không nằm trong sample)**, sau khi cây hình thành, ta mới bắt đầu “đưa H qua cây” (để đánh giá). H có y=48 → nó rơi vào right branch giống G ngay lần đầu, nên nó sẽ có path length giống của G => path(H) = 1
---

### Tree 3 — mẫu (S_3 = {A,B,C,D,E,F,I,J}) (KHÔNG có G, KHÔNG có H)

* Không có outlier trong sample → cây sẽ phân chia thành nhiều hơn. Khi ta đánh giá G hoặc H (không có trong sample), chúng sẽ đi theo nhánh tương ứng của các split ngẫu nhiên; vì các ngưỡng được chọn trong phạm vi giá trị của sample (x khoảng 4..7, y khoảng 4..7), G và H (x,y ~45..50) sẽ **luôn đi về cùng phía tại mỗi split**. Kết quả: path length cho G và H sẽ là random ở tree này.
* Ví dụ ta gán: **G path length = 6**, **H path length = 6**, **A path length = 3**.

**Kết quả Tree3 (ví dụ):**

* path(A) = 6, path(G) = 6, path(H) = 6

---

# 5) Tính trung bình path length E(h(x)) trên 3 cây

Tập trung vào ba điểm minh họa: A (bình thường), G (rất lệch), H (lệch vừa).

* A: (4 + 5 + 6) / 3 = 5.0 
* G: (2 + 1 + 6) / 3 = 3.0 
* H: (2 + 1 + 6) / 3 = 3.0 

=> Đây là E(h(A)), E(h(G)), E(h(H)).

---


# 3) Cách tính c(n) - Hằng số kỳ vọng độ sâu trung bình của cây có n điểm

Công thức anomaly score dùng c(n) để chuẩn hóa:
```
c(n) ≈ 2H(n−1) − 2(n−1)/n
```
với (H(m)) là harmonic number 
```
H(m) = ∑(1/i) với i = 1 → m
```
Đối với (n = 8):

* Tính H(7)
```
H(7) = 1 + 1/2 + 1/3 + 1/4 + 1/5 + 1/6 + 1/7 = 2.5928571428571425
```
* Thế vào công thức:  
```
  c(8) = 2 × 2.5928571428571425 − (2 × 7) / 8 = 3.435714285714285
```
Vậy c(8) ≈ 3.435714285714285. 

---
# 6) Tính anomaly score (s(x))

Công thức chuẩn:
```
s(x,𝜓) = 2 ^ [-E(h(x)) / c(𝜓)]
```

với 𝜓 = 8 và c(8) ≈ 3.435714285714285.

Thay số:

* Với A (E=4.0):
```
  s(A) = 2^(-5.0 / 3.4357142857) = 0.36467887739
```
* Với G, H (E≈3.3333333333):
```
  s(G) = 2^(-3.0 / 3.4357142857) = 0.5459418229
```


---

# 7) Diễn giải kết quả

* **G và H** có score ≈ **0.55**, cao nhất trong ba điểm → nghĩa là **G và H bị “cô lập nhanh” trên trung bình các cây**, do đó có khả năng là **outlier** hơn.
* **A** (bình thường) có score ≈ **0.36**, thấp hơn G/H — biểu hiện rằng A cần nhiều bước hơn để cô lập, tức là nằm trong cụm dày đặc.

> Lưu ý quan trọng: trong thực tế bạn sẽ chạy **nhiều cây (ví dụ 100 – 500)** và dùng 𝜓 chuẩn (thường 256 hoặc 128) → score ổn định hơn. Ngưỡng để gán là/outlier thường đặt ví dụ 0.5–0.7 tuỳ bài toán; với 𝜓 nhỏ và chỉ 3 cây trong ví dụ mình, các score chỉ để minh họa so sánh tương đối, không phải ngưỡng quyết định cuối.

---

# 8) Nhận xét về Isolation Forest
- Bởi vì mỗi iTree được tạo thành dựa vào việc chọn feature ngẫu nhiên, nên nếu như dữ liệu có quá nhiều feature chứa ít thông tin, sẽ dẫn tới việc có nhiều iTree cho ra path length của các dữ liệu abnormal tương đồng hoặc dài hơn các  path length của các dữ liệu normal, khiến cho điểm hiệu quả phân loại không cao.

---


