"""
视觉模块的工具函数
"""
import cv2
import numpy as np
from .detector import DetectionResult


def draw_detections(image: np.ndarray, detections: list, color=(0, 255, 0)) -> np.ndarray:
    """
    在图像上绘制检测框和标签（调试用）
    :param image: 原始BGR图像
    :param detections: DetectionResult 列表
    :param color: 框的颜色
    :return: 绘制后的图像
    """
    img = image.copy()
    for det in detections:
        x, y, w, h = det.bbox
        cv2.rectangle(img, (x, y), (x + w, y + h), color, 2)
        label = f"{det.class_name} {det.confidence:.2f}"
        cv2.putText(img, label, (x, y - 10), cv2.FONT_HERSHEY_SIMPLEX, 0.5, color, 2)
    return img


def resize_for_display(image: np.ndarray, max_width: int = 800) -> np.ndarray:
    """
    调整图像大小以适应显示，保持宽高比
    """
    h, w = image.shape[:2]
    if w > max_width:
        scale = max_width / w
        new_w = max_width
        new_h = int(h * scale)
        return cv2.resize(image, (new_w, new_h))
    return image