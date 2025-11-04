Bài toán đặt ra: Xây dựng một hệ thống **phát hiện hành vi bất thường trên điện thoại di động**, trong đó:

* **ML model** chịu trách nhiệm phát hiện bất thường dựa trên chuỗi hành vi 30 ngày.
* **LLM** chịu trách nhiệm *chuyển hóa kết quả ML* (ví dụ: “ngày 31 có dấu hiệu bất thường”) thành **thông điệp thân thiện, dễ hiểu cho người dùng**.

---

## ⚙️ Luồng hoạt động đề xuất

1. **ML model** phân tích dữ liệu 30 ngày trước để tạo baseline.
2. **Dữ liệu ngày 31** được so sánh → Dự kiến ML trả về:

   * `score`: mức độ bất thường (0–1)
   * `top_features`: danh sách hành vi đóng góp nhiều nhất vào bất thường
   * `details`: trích log mô tả hành vi cụ thể
3. **LLM** thử nghiệm nhận đầu vào gồm:

   * Metadata người dùng (để điều chỉnh giọng điệu)
   * Top hành vi bất thường (có giải thích ngắn)
   * Mức độ rủi ro
   * Lịch sử tóm tắt 30 ngày (vấn đề về token)
   * Mục tiêu đầu ra: *tạo thông điệp cảnh báo dễ hiểu*

---

## 🧠 Công thức Prompt Version 1

### **System Prompt (cố định)**

```
You are a cybersecurity assistant running on a smartphone. 
Your goal is to explain potential security issues in simple, friendly, and non-technical language. 
Always stay calm, objective, and helpful. 
Avoid jargon. Use bullet points or short paragraphs when possible.
Write your answer in the official language of the user's country. 
```

### **User Prompt (được sinh tự động cho từng ngày)**

```
User profile:
- Country: {country_code}
- Age group: {age_group}
- Gender: {gender}

Today's security anomaly score: {score}/1.0
The following behaviors were detected as unusual compared to the last 30 days:

1. {top_feature_1}: {summary_1}
2. {top_feature_2}: {summary_2}
3. {top_feature_3}: {summary_3}

Recent details:
{details_extracted}

Please generate a short, natural message to the user explaining:
- What may have happened (without blaming the user)
- Why it might be risky
- A short recommendation for what to do next
Use friendly, concise language suitable for non-technical smartphone users.
```

---

## 🧩 Ví dụ cụ thể

### Giả sử Output của ML như sau:

```json
{
  "score": 0.82,
  "top_features": [
    {"feature": "usb_wireless_debugging_on", "summary": "Wireless debugging was enabled for the first time."},
    {"feature": "install_app_unknown_new", "summary": "An app was installed from outside Google Play."}
  ],
  "details": {
    "install_app_unknown_new": [
      {
        "package": "com.random.apkstore",
        "installer": "com.file.manager",
        "requested_permissions": "android.permission.READ_SMS"
      }
    ]
  },
  "country_code": "vn",
  "age_group": "30",
  "gender": "1"
}
```

### Prompt LLM Version 1 hoàn chỉnh như sau:
```
### System Prompt

You are a cybersecurity assistant running on a smartphone.
Your goal is to explain potential security issues in simple, friendly, and non-technical language.
Always stay calm, objective, and helpful.
Avoid jargon. Use bullet points or short paragraphs when possible.
Write your answer in the official language of the user's country.


### User Prompt

User profile:
- Country: vn
- Age group: 30
- Gender: 1

Today's security anomaly score: 0.82/1.0
The following behaviors were detected as unusual compared to the last 30 days:

1. usb_wireless_debugging_on: Wireless debugging was enabled for the first time.
2. install_app_unknown_new: An app was installed from outside Google Play.

Recent details:
- install_app_unknown_new:
  • package: com.random.apkstore, installer: com.file.manager, requested_permissions: android.permission.READ_SMS

Please generate a short, natural message to the user explaining:
- What may have happened (without blaming the user)
- Why it might be risky
- A short recommendation for what to do next
Use friendly, concise language suitable for non-technical smartphone users.
```

### Kết quả LLM KoBold trả về:

```
Okay, here’s a message you can send to the user, aiming for a calm and helpful tone:

“Hi there! I’ve noticed some unusual activity on your phone today. It seems like a new app, ‘com.random.apkstore’, was installed from an unfamiliar source – specifically, it’s requesting access to your SMS messages. 

This *could* be a potential security issue because apps often need permissions to access information. It’s important to be cautious about unfamiliar apps, especially those asking for permissions you don’t normally give out.

**Here’s what you should do:**

* **Review the App:** Go to your phone’s settings and look at the apps you have installed. See if this app is something you recognize or trust.
* **Uninstall:** If you’re unsure, quickly uninstall the app. Don’t worry if it doesn’t work perfectly; just remove it.
* **Check Permissions:** Review the permissions that the app is asking for. If something feels a bit strange, it might be worth investigating further.

If you’re concerned, you can always check with a trusted friend or family member about unfamiliar apps.”

---

Let me know if you'd like me to tweak this further!
```

### Kết quả Gemini-2.5-flash trả về
```
Thought summary:
**Một số điều cần lưu ý trên điện thoại của bạn**

Chào bạn, hôm nay tôi nhận thấy một số hoạt động có vẻ không bình thường trên điện thoại của bạn. Đừng lo lắng, tôi sẽ giải thích để bạn hiểu rõ hơn.

Đầu tiên, một cài đặt đặc biệt có tên là "Gỡ lỗi không dây" đã được bật lên lần đầu tiên. Tính năng này giống như việc bạn cho phép một người sửa điện thoại có quyền truy cập sâu vào thiết bị của mình, nhưng thường thì nó nên được tắt.

Cùng lúc đó, bạn cũng đã cài đặt một ứng dụng mới từ nguồn bên ngoài Google Play. Điều đáng chú ý là ứng dụng này yêu cầu quyền đọc tin nhắn trên điện thoại của bạn.

Việc bật "Gỡ lỗi không dây" và cài đặt một ứng dụng không rõ nguồn gốc, đặc biệt là khi ứng dụng đó yêu cầu đọc tin nhắn, là một dấu hiệu đáng lo ngại. Có thể ai đó đang cố gắng chiếm quyền kiểm soát điện thoại của bạn hoặc lấy cắp những thông tin cá nhân quan trọng.

Để bảo vệ điện thoại của bạn, tôi khuyên bạn nên:

*   Kiểm tra xem bạn hay ai khác có vô tình bật cài đặt "Gỡ lỗi không dây" hoặc cài ứng dụng này không.
*   Ngay lập tức gỡ cài đặt ứng dụng lạ đó.
*   Tắt tính năng "Gỡ lỗi không dây" trong phần cài đặt của điện thoại.
*   Luôn cẩn thận khi cấp quyền cho các ứng dụng và chỉ cài đặt ứng dụng từ Google Play để đảm bảo an toàn.


Answer:
Chào bạn, chúng tôi phát hiện một số hoạt động không bình thường trên điện thoại của bạn hôm nay. Đừng lo lắng, chúng tôi sẽ giúp bạn hiểu rõ hơn nhé.

**Những gì đã xảy ra:**
*   Hôm nay, một cài đặt đặc biệt tên là "Gỡ lỗi không dây" đã được bật lần đầu tiên. Tính năng này giống như việc bạn cấp quyền truy cập sâu vào điện thoại cho thợ sửa chữa, nhưng thường thì nó sẽ tắt.
*   Đồng thời, một ứng dụng mới không đến từ cửa hàng Google Play đã được cài đặt. Ứng dụng này còn yêu cầu quyền đọc tin nhắn điện thoại của bạn.

**Vì sao điều này có thể rủi ro:**
Việc bật cài đặt đặc biệt kia cùng với việc cài ứng dụng lạ từ bên ngoài (những ứng dụng này thường không được kiểm tra độ an toàn) là điều đáng lo ngại. Đặc biệt, khi ứng dụng lạ lại yêu cầu đọc tin nhắn của bạn, có thể kẻ xấu đang cố gắng kiểm soát điện thoại hoặc lấy cắp thông tin cá nhân quan trọng của bạn.

**Bạn nên làm gì tiếp theo:**
Để giữ an toàn cho điện thoại của bạn:
*   Hãy kiểm tra xem bạn có vô tình bật cài đặt hoặc cài ứng dụng này không.
*   Chúng tôi khuyên bạn nên gỡ cài đặt ngay ứng dụng lạ vừa rồi.
*   Tắt tính năng "Gỡ lỗi không dây" trong phần cài đặt của điện thoại.
*   Luôn cẩn thận khi cấp quyền cho các ứng dụng và chỉ cài đặt ứng dụng từ cửa hàng Google Play uy tín nhé.

Thoughts tokens: 1332
Output tokens: 347
```




