"""
预下载 Demo 所需的模型与目录

- YOLO：首次使用时会自动下载，本脚本提前触发下载，避免 demo 运行时等待。
- 创建 TTS 音频输出目录。

用法（在项目根目录执行）：
    python scripts/download_models.py
"""
import os
import sys

# 项目根目录
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "src")
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)
if SRC not in sys.path:
    sys.path.insert(0, SRC)

def main():
    print("正在准备模型与目录...")

    # 1. YOLO 权重：默认下载到项目 data/models/ 目录
    try:
        from ultralytics import YOLO
    except ImportError:
        print("未安装 ultralytics，跳过 YOLO 下载。请执行: pip install ultralytics")
    else:
        try:
            from config import settings
            model_path = getattr(settings, "DETECTOR_MODEL_PATH", "yolov8n.pt")
            models_dir = getattr(settings, "MODELS_DIR", os.path.join(ROOT, "data", "models"))
        except Exception:
            model_path = "yolov8n.pt"
            models_dir = os.path.join(ROOT, "data", "models")
        # 若路径是相对路径或仅文件名，则放到 data/models 下
        if not os.path.isabs(model_path) and os.path.dirname(model_path) == "":
            model_path = os.path.join(models_dir, model_path)
        os.makedirs(os.path.dirname(model_path) or ".", exist_ok=True)
        print(f"  YOLO 模型路径: {os.path.abspath(model_path)}")
        model = YOLO(model_path)
        print("  YOLO 已就绪（已下载或使用本地文件）。")

    # 2. 音频输出目录
    try:
        from config import settings
        audio_dir = getattr(settings, "AUDIO_OUTPUT_DIR", None)
    except Exception:
        audio_dir = os.path.join(ROOT, "outputs", "audio")
    if audio_dir:
        os.makedirs(audio_dir, exist_ok=True)
        print(f"  音频输出目录: {os.path.abspath(audio_dir)}")

    print("完成。")

if __name__ == "__main__":
    main()
