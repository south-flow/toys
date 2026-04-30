"""
物体检测模块
提供统一的检测接口，当前使用YOLOv8实现，可轻松替换为其他模型。
"""
from abc import ABC, abstractmethod
import cv2
import numpy as np
from typing import List, Tuple, Optional


class DetectionResult:
    """检测结果的数据结构"""

    def __init__(self, class_name: str, confidence: float, bbox: Tuple[int, int, int, int]):
        self.class_name = class_name  # 类别名称
        self.confidence = confidence  # 置信度 (0~1)
        self.bbox = bbox  # 边界框 (x, y, w, h)


class BaseDetector(ABC):
    """检测器抽象基类，所有具体检测器需继承并实现 detect 方法"""

    @abstractmethod
    def detect(self, image: np.ndarray) -> List[DetectionResult]:
        """
        对输入图像进行物体检测
        :param image: BGR格式的图像 (numpy array)
        :return: DetectionResult 对象列表
        """
        pass


class YOLODetector(BaseDetector):
    """YOLOv8 检测器实现"""

    def __init__(self, model_path: str = "yolov8n.pt", conf_threshold: float = 0.5, device: str = "cpu"):
        """
        初始化YOLO检测器
        :param model_path: 模型权重路径，可以是本地文件或自动下载的模型名（如'yolov8n.pt'）
        :param conf_threshold: 置信度阈值，低于该值的检测结果将被过滤
        :param device: 运行设备 ('cpu' 或 'cuda')
        """
        self.conf_threshold = conf_threshold
        # 导入YOLO（这里延迟导入，避免不必要的依赖）
        try:
            from ultralytics import YOLO
        except ImportError:
            raise ImportError("请安装 ultralytics: pip install ultralytics")

        self.model = YOLO(model_path)
        # 设置设备
        self.model.to(device)

    def detect(self, image: np.ndarray) -> List[DetectionResult]:
        """
        执行YOLO检测
        """
        # YOLO要求输入为RGB，而OpenCV默认是BGR，需要转换
        image_rgb = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
        results = self.model(image_rgb, verbose=False)[0]  # 只取第一个图像的结果

        detections = []
        for box in results.boxes:
            conf = float(box.conf[0])
            if conf < self.conf_threshold:
                continue

            # 获取类别ID和名称
            cls_id = int(box.cls[0])
            class_name = results.names[cls_id]

            # 边界框坐标 (x1, y1, x2, y2) -> 转换为 (x, y, w, h)
            x1, y1, x2, y2 = map(int, box.xyxy[0])
            w, h = x2 - x1, y2 - y1

            detections.append(DetectionResult(class_name, conf, (x1, y1, w, h)))

        return detections


# 如果你有自定义的检测器，可以在此处添加，例如：
# class CustomDetector(BaseDetector):
#     def detect(self, image):
#         # 加载自己的模型并推理
#         pass


# 简单的工厂函数，便于切换检测器
def create_detector(detector_type: str = "yolo", **kwargs) -> BaseDetector:
    """
    创建检测器实例
    :param detector_type: 支持 "yolo" 或将来自定义的类型
    :param kwargs: 传递给具体检测器的参数
    :return: BaseDetector 实例
    """
    if detector_type == "yolo":
        return YOLODetector(**kwargs)
    else:
        raise ValueError(f"不支持的检测器类型: {detector_type}")