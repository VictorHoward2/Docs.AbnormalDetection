#!/bin/bash

# Thoát script nếu có bất kỳ lỗi nào xảy ra
set -e

# Kiểm tra xem script có đang chạy trên Android (Termux) hay không
if [ "$(uname -o)" != "Android" ]; then
echo "Error: This script is only intended for Termux on Android!"
exit 1
fi

# Hiển thị banner của chương trình
echo "--------------------------------------------"
echo "KoboldCPP Quick Installer for Termux (Android only!)"
echo "--------------------------------------------"

# Kiểm tra xem có tham số dòng lệnh được truyền vào không
if [ $# -ge 1 ]; then
    choice="$1"
    echo "Using command-line argument: $choice"
# Kiểm tra xem script có đang chạy trong chế độ tương tác (có terminal) hay không
elif [ -t 0 ]; then
    # Hiển thị menu lựa chọn cho người dùng
    echo "[1] - Cài đặt và chạy với model mặc định Gemma3-1B"
    echo "[2] - Chỉ cài đặt mà không tải model, bạn có thể tải model sau"
    echo "[3] - Tải model GGUF từ URL (Yêu cầu đã cài đặt KoboldCPP)"
    echo "[4] - Tải model GGUF có sẵn từ ổ đĩa (Yêu cầu đã cài đặt KoboldCPP)"
    echo "[5] - Thoát script"
    echo "--------------------------------------------"
    read -p "Enter your choice [1-5]: " choice
else
    # Non-interactive, default to choice 1
    echo "Defaulting to normal install and model download. Run script interactively for other options. Install will start in 3 seconds."
    choice="1"
    sleep 3
fi

# Xác định thư mục chứa script (hoạt động cho cả 2 trường hợp: chạy trực tiếp và qua pipe curl)
if [ -f "$0" ]; then
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"  # Trường hợp chạy bình thường (./install.sh)
else
    SCRIPT_DIR="$(pwd)"  # Trường hợp chạy qua pipe (curl | sh)
fi

# Xử lý lựa chọn của người dùng
if [ "$choice" = "5" ]; then
    # Thoát script nếu người dùng chọn 5
    echo "Exiting script. Goodbye!"
    exit 0
elif [ "$choice" = "4" ]; then
    # Tìm kiếm các file model GGUF trong thư mục hiện tại
    echo "[*] Searching for .gguf model files in $SCRIPT_DIR..."
    MODEL_FILES=$(find "$SCRIPT_DIR" -type f -maxdepth 1 -name "*.gguf" 2>/dev/null)
    if [ -z "$MODEL_FILES" ]; then
        echo "No .gguf model files found in $SCRIPT_DIR"
        exit 1
    fi
    echo "Available model files:"
    i=1
    for file in $MODEL_FILES; do
        echo "[$i] $file"
        eval "MODEL_$i=\"$file\""
        i=$((i+1))
    done
    read -p "Enter the number of the model you want to load: " model_choice
    # Validate input
    if ! [[ "$model_choice" =~ ^[0-9]+$ ]] || [ "$model_choice" -lt 1 ] || [ "$model_choice" -ge "$i" ]; then
        echo "Invalid selection."
        exit 1
    fi
    eval "SELECTED_MODEL=\$MODEL_$model_choice"
    echo "Now launching with model $SELECTED_MODEL"
    python koboldcpp.py --model $SELECTED_MODEL
    exit 0
elif [ "$choice" = "3" ]; then
    read -r -p "Please input FULL URL of model you wish to download and run: " SELECTED_MODEL
    echo "Starting download of model $SELECTED_MODEL"
    python koboldcpp.py --model $SELECTED_MODEL
    exit 0
elif [ "$choice" = "2" ]; then
    echo "[*] Install without model download..."
    INSTALL_MODEL=false
elif [ "$choice" = "1" ]; then
    echo "[*] Install with model download..."
    INSTALL_MODEL=true
else
    echo "Invalid choice. Exiting."
    exit 1
fi

# Kiểm tra các gói phần mềm cần thiết
echo "[*] Checking Dependencies..."
check_wget=$(command -v wget || true)  # Kiểm tra wget
check_git=$(command -v git || true)    # Kiểm tra git
check_python=$(command -v python || true)  # Kiểm tra python
if [ -n "$check_wget" ] && [ -n "$check_git" ] && [ -n "$check_python" ]; then
    # Nếu tất cả các gói đã được cài đặt
    echo "[*] Dependencies are already installed..."
else
    echo "[*] Setup dependencies..."
    apt update
    DEBIAN_FRONTEND=noninteractive apt-get install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" openssl
    pkg install -y wget git python
    pkg upgrade -o Dpkg::Options::="--force-confold" -y
fi

# Kiểm tra xem KoboldCPP đã tồn tại trong thư mục hiện tại chưa
if [ -f "$SCRIPT_DIR/koboldcpp.py" ]; then
    # Tìm thấy file koboldcpp.py trong thư mục hiện tại
    echo "[*] Detected existing koboldcpp.py in $SCRIPT_DIR"
    KOBOLDCPP_DIR="$SCRIPT_DIR"
elif [ -d "$SCRIPT_DIR/koboldcpp" ] && [ -f "$SCRIPT_DIR/koboldcpp/koboldcpp.py" ]; then
    # Tìm thấy thư mục koboldcpp đã clone từ trước
    echo "[*] Detected existing koboldcpp clone in $SCRIPT_DIR/koboldcpp"
    KOBOLDCPP_DIR="$SCRIPT_DIR/koboldcpp"
else
    echo "[*] No existing koboldcpp found. Cloning repository..."
    cd "$SCRIPT_DIR"
    git clone https://github.com/LostRuins/koboldcpp.git
    KOBOLDCPP_DIR="$SCRIPT_DIR/koboldcpp"
fi

# Kiểm tra và build KoboldCPP nếu cần
cd "$KOBOLDCPP_DIR"
if [ -f "$KOBOLDCPP_DIR/koboldcpp_default.so" ]; then
    # Nếu đã có file .so, không cần build lại
    echo "[*] Found koboldcpp_default.so — skipping build step."
else
    # Build KoboldCPP với 2 luồng
    echo "[*] Building KoboldCPP now..."
    make -j 2
fi

echo "[*] Your KoboldCPP Installation is Complete!"
# Tải model nếu người dùng đã chọn cài đặt với model
if [ "$INSTALL_MODEL" = true ]; then
    # Tải model Gemma3-1B từ Hugging Face
    echo "[*] Downloading Gemma3-1B, a small GGUF model..."
    python koboldcpp.py --model https://huggingface.co/ggml-org/gemma-3-1b-it-GGUF/resolve/main/gemma-3-1b-it-Q4_K_M.gguf
else
    # Hiển thị hướng dẫn sử dụng nếu không tải model
    echo "To use it, please obtain a GGUF model, then run it with the command 'python koboldcpp.py --model (your_gguf)' and then open a web browser to http://localhost:5001"
fi