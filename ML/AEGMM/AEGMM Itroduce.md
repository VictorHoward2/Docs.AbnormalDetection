
# Denoising Autoencoder + Latent GMM (DAGMM-style) — KHuyến nghị

## Tại sao

* Dữ liệu bạn có: nhiều chiều, nhiều feature không-informative, chỉ 1–few informative. AE tái tạo sẽ học compress/represent chung, nhưng có thể **bỏ qua noise** nhờ denoising. Kết hợp với **mô hình mật độ trên latent (ví dụ GMM)** giúp tách “reconstruction small nhưng latent rơi vào vùng mật độ thấp” — phát hiện anomalies mà AE đơn thuần có thể bỏ sót.
* DAGMM (Deep Autoencoding Gaussian Mixture Model) là một thiết kế đã được chứng minh tốt cho anomaly detection: AE để nén + network tính các chỉ số reconstruction + latent → GMM trên embedding để ước lượng density.

## Kiến trúc chi tiết (gợi ý)

* **Input**: vector daily flatten (dim D = num_features × 8) hoặc normalized stats per-feature.
* **Denoising AE encoder**:

  * Input D
  * Dense 1: 512 (ReLU) → Dropout 0.1
  * Dense 2: 256 (ReLU)
  * Dense 3: 64 (ReLU)  ← latent z (dim 64)
* **Decoder**: mirror (64→256→512→D) với Sigmoid/Linear output tùy scale.
* **Compression diagnostics**: compute per-sample:
6

  * reconstruction error per-dim (MSE vector)
  * relative error (norm)
  * latent L2 norm
* **Compression-to-density network (estimator)**:

  * Input concat([z, recon_err_scalar, latent_norm]) → Dense 64 → Dense 32 → output φ (soft assignments)
  * Fit a GMM (K components small, K=1..5) on φ or directly predict responsibilities and estimate sample energy = -log ∑_k π_k N(φ|μ_k, Σ_k).
* **Anomaly score** = weighted sum: α * normalized reconstruction_error + β * energy_from_GMM.

## Loss / training

* **Stage 1**: Train Denoising AE (min MSE) with input dropout/noise (e.g., Gaussian noise 0.01–0.05).
* **Stage 2**: Freeze AE, train estimator + GMM jointly (or train end-to-end: total loss = λ_recon * MSE + λ_energy * (-log likelihood under GMM)).
* Regularization: L2 weight decay, small dropout.
* Early stopping on validation set (if you have).

## Tuning when informative features rare

* **Denoising** forces AE not to memorize: helps generalize.
* **Feature weighting**: optionally upweight known-security features (install_app_unknown, usb_debugging, etc.) during training/ loss by multiplying those dims by factor >1 so that AE focuses on them.
* **Sparsity penalty** on latent (L1) to encourage compact representation.
* **Augmentation**: create synthetic anomalies by injecting rare events into normal days to improve detection calibration.

## Thresholding

* Compute anomaly scores on historical “normal” days (population or per-user). Set threshold as percentile (e.g., 99th) of scores or via (mean + k*std) after robust scaling. Use user feedback to refine.

## Pros / Cons

* Pros: handles high-dim noisy features, combines reconstruction + density → robust to informative-scarce case. Provide per-feature recon error for explainability.
* Cons: cần population data to pretrain well; on-device fine-tune possible but needs careful resource management.

## On-device feasibility

* **Model size**: small AE (latent 64) ~ few hundred KB after quantization.
* **Inference**: very light with TFLite.
* **On-device fine-tune**: possible for small AE (few epochs) using TFLite training APIs or PyTorch Mobile — do only when device charging + Wi-Fi. Alternatively keep training server-side and push updated weights.

---
