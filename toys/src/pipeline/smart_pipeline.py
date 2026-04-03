"""
智能视觉处理管道 - 集成适配器

将自适应描述器集成到主处理流程中，提供完整的端到端解决方案
"""

from typing import Optional, Dict, Any, List
import numpy as np
from pathlib import Path

from toys.src.vision.detector import BaseDetector, YOLODetector, DetectionResult
from toys.src.vision.scene_describer import BaseSceneDescriber, TemplateDescriber
from toys.src.vision.adaptive_describer import AdaptiveDescriber
from toys.src.vision.vlm_describer import BaseVLMDescriber, create_vlm_describer


class VisionPipelineConfig:
    """视觉处理管道配置"""
    
    def __init__(
        self,
        # 检测器配置
        detector_type: str = "yolo",
        detector_model: str = "yolov8n.pt",
        detector_conf_threshold: float = 0.5,
        detector_device: str = "cpu",
        
        # VLM配置
        use_vlm: bool = False,
        vlm_type: str = "qwen-vl",  # "qwen-vl" 或 "local"
        vlm_api_key: Optional[str] = None,
        vlm_model: str = "qwen-vl-plus",
        
        # 自适应策略配置
        max_objects: int = 15,
        min_avg_confidence: float = 0.6,
        max_low_conf_ratio: float = 0.3,
        low_conf_threshold: float = 0.5,
        
        # 其他配置
        include_confidence_in_description: bool = False,
    ):
        """初始化配置"""
        # 检测器配置
        self.detector_type = detector_type
        self.detector_model = detector_model
        self.detector_conf_threshold = detector_conf_threshold
        self.detector_device = detector_device
        
        # VLM配置
        self.use_vlm = use_vlm
        self.vlm_type = vlm_type
        self.vlm_api_key = vlm_api_key
        self.vlm_model = vlm_model
        
        # 自适应策略配置
        self.max_objects = max_objects
        self.min_avg_confidence = min_avg_confidence
        self.max_low_conf_ratio = max_low_conf_ratio
        self.low_conf_threshold = low_conf_threshold
        
        # 其他配置
        self.include_confidence_in_description = include_confidence_in_description


class VisionPipeline:
    """
    完整的视觉处理管道
    
    功能：
    1. 物体检测（YOLO）
    2. 自适应场景描述（模板 + VLM）
    3. 质量评估和统计
    4. 灵活的配置和降级策略
    """
    
    def __init__(self, config: Optional[VisionPipelineConfig] = None):
        """
        初始化视觉管道
        
        :param config: 管道配置
        """
        self.config = config or VisionPipelineConfig()
        
        # 初始化检测器
        self.detector = self._create_detector()
        
        # 初始化VLM描述器（可选）
        self.vlm_describer = None
        if self.config.use_vlm:
            self.vlm_describer = self._create_vlm_describer()
        
        # 初始化模板描述器
        self.template_describer = TemplateDescriber(
            include_confidence=self.config.include_confidence_in_description
        )
        
        # 初始化自适应描述器
        self.adaptive_describer = AdaptiveDescriber(
            detector=self.detector,
            vlm_describer=self.vlm_describer,
            template_describer=self.template_describer,
            max_objects=self.config.max_objects,
            min_avg_confidence=self.config.min_avg_confidence,
            max_low_conf_ratio=self.config.max_low_conf_ratio,
            low_conf_threshold=self.config.low_conf_threshold,
        )
        
        self.stats_history: List[Dict[str, Any]] = []

    def _create_detector(self) -> BaseDetector:
        """创建检测器"""
        if self.config.detector_type == "yolo":
            return YOLODetector(
                model_path=self.config.detector_model,
                conf_threshold=self.config.detector_conf_threshold,
                device=self.config.detector_device,
            )
        else:
            raise ValueError(f"不支持的检测器类型: {self.config.detector_type}")

    def _create_vlm_describer(self) -> Optional[BaseVLMDescriber]:
        """创建VLM描述器"""
        try:
            return create_vlm_describer(
                describer_type=self.config.vlm_type,
                api_key=self.config.vlm_api_key,
                model=self.config.vlm_model,
            )
        except Exception as e:
            print(f"警告: VLM初始化失败 ({e})，将降级到模板描述")
            return None

    def process(self, image: np.ndarray) -> Dict[str, Any]:
        """
        处理单张图像
        
        :param image: BGR格式图像
        :return: 处理结果
        """
        # 执行检测
        detections = self.detector.detect(image)
        
        # 判断是否需要VLM
        should_use_vlm, vlm_reason = self.adaptive_describer._should_use_vlm(detections)
        
        # 生成描述
        if should_use_vlm and self.vlm_describer:
            try:
                description = self.vlm_describer.describe_scene(image, detections)
                used_vlm = True
            except Exception as e:
                # VLM调用失败，降级到模板描述
                description = self.template_describer.describe(detections)
                used_vlm = False
                vlm_reason = f"{vlm_reason}(VLM失败: {str(e)[:50]})"
        else:
            description = self.template_describer.describe(detections)
            used_vlm = False
        
        # 获取统计信息
        stats = self.adaptive_describer.get_detection_stats(detections)
        stats["used_vlm"] = used_vlm
        stats["vlm_reason"] = vlm_reason
        
        # 保存到历史记录
        self.stats_history.append(stats)
        
        return {
            "image_shape": image.shape,
            "detections": detections,
            "description": description,
            "stats": stats,
            "used_vlm": used_vlm,
            "vlm_reason": vlm_reason,
        }

    def process_batch(self, images: List[np.ndarray]) -> List[Dict[str, Any]]:
        """
        批量处理多张图像
        
        :param images: 图像列表
        :return: 处理结果列表
        """
        results = []
        for i, image in enumerate(images):
            print(f"处理图像 {i+1}/{len(images)}...")
            result = self.process(image)
            results.append(result)
        return results

    def get_pipeline_stats(self) -> Dict[str, Any]:
        """
        获取管道统计信息
        
        :return: 统计字典
        """
        if not self.stats_history:
            return {
                "total_processed": 0,
                "vlm_usage_count": 0,
                "vlm_usage_ratio": 0.0,
                "avg_detection_count": 0.0,
                "avg_confidence": 0.0,
                "avg_quality_score": 0.0,
            }
        
        total = len(self.stats_history)
        vlm_count = sum(1 for s in self.stats_history if s.get("should_use_vlm", False))
        
        avg_det_count = sum(s["total_count"] for s in self.stats_history) / total
        avg_conf = sum(s["avg_confidence"] for s in self.stats_history) / total
        avg_quality = sum(s["quality_score"] for s in self.stats_history) / total
        
        return {
            "total_processed": total,
            "vlm_usage_count": vlm_count,
            "vlm_usage_ratio": vlm_count / total if total > 0 else 0.0,
            "avg_detection_count": avg_det_count,
            "avg_confidence": avg_conf,
            "avg_quality_score": avg_quality,
        }

    def print_stats(self):
        """打印管道统计信息"""
        stats = self.get_pipeline_stats()
        print("\n" + "=" * 60)
        print("视觉管道统计信息")
        print("=" * 60)
        print(f"处理图像总数: {stats['total_processed']}")
        print(f"VLM调用次数: {stats['vlm_usage_count']}")
        print(f"VLM使用率: {stats['vlm_usage_ratio']:.1%}")
        print(f"平均检测物体数: {stats['avg_detection_count']:.1f}")
        print(f"平均置信度: {stats['avg_confidence']:.3f}")
        print(f"平均质量评分: {stats['avg_quality_score']:.3f}")
        print("=" * 60)


# 便捷工厂函数
def create_vision_pipeline(
    use_vlm: bool = False,
    detector_device: str = "cpu",
    **kwargs
) -> VisionPipeline:
    """
    创建视觉处理管道
    
    :param use_vlm: 是否使用VLM
    :param detector_device: 检测器运行设备
    :param kwargs: 其他配置参数
    :return: VisionPipeline实例
    """
    config = VisionPipelineConfig(
        use_vlm=use_vlm,
        detector_device=detector_device,
        **kwargs
    )
    return VisionPipeline(config)


# 预设配置
class PipelinePresets:
    """管道预设配置"""
    
    @staticmethod
    def fast_mode() -> VisionPipelineConfig:
        """快速模式：仅使用YOLO，不调用VLM"""
        return VisionPipelineConfig(
            use_vlm=False,
            detector_model="yolov8n.pt",
            detector_device="cpu",
            max_objects=20,
            min_avg_confidence=0.5,
        )
    
    @staticmethod
    def balanced_mode() -> VisionPipelineConfig:
        """平衡模式：根据检测质量自动调用VLM"""
        return VisionPipelineConfig(
            use_vlm=True,
            vlm_type="qwen-vl",
            detector_model="yolov8m.pt",
            detector_device="cuda",
            max_objects=15,
            min_avg_confidence=0.6,
            max_low_conf_ratio=0.3,
        )
    
    @staticmethod
    def accurate_mode() -> VisionPipelineConfig:
        """精准模式：优先使用VLM获得最佳理解"""
        return VisionPipelineConfig(
            use_vlm=True,
            vlm_type="qwen-vl",
            vlm_model="qwen-vl-max",
            detector_model="yolov8l.pt",
            detector_device="cuda",
            max_objects=10,
            min_avg_confidence=0.7,
            max_low_conf_ratio=0.2,
        )
    
    @staticmethod
    def local_mode() -> VisionPipelineConfig:
        """本地模式：使用本地VLM模型，无需API"""
        return VisionPipelineConfig(
            use_vlm=True,
            vlm_type="local",
            detector_model="yolov8n.pt",
            detector_device="cuda",
            max_objects=15,
            min_avg_confidence=0.6,
        )
