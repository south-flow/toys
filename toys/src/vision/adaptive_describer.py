"""
自适应场景描述器 - 智能模式

设计思路：
1. 当物体检测结果太多（>阈值）或置信度不高时，自动调用VLM加强识别
2. 结合YOLO的快速检测和VLM的精准理解，实现高效准确的场景描述
3. 支持可配置的触发条件和降级策略

触发条件：
- 检测物体数量过多（>max_objects）
- 平均置信度过低（<min_avg_confidence）
- 低置信度物体过多（>max_low_conf_ratio）
"""

from typing import List, Optional, Dict, Any
import numpy as np
from .detector import DetectionResult, BaseDetector
from .scene_describer import BaseSceneDescriber, TemplateDescriber
from .vlm_describer import BaseVLMDescriber


class AdaptiveDescriber(BaseSceneDescriber):
    """
    自适应场景描述器
    
    根据检测结果质量自动选择描述策略：
    - 质量好：使用快速的模板描述
    - 质量差：调用VLM进行加强识别
    """

    def __init__(
        self,
        detector: BaseDetector,
        vlm_describer: Optional[BaseVLMDescriber] = None,
        template_describer: Optional[BaseSceneDescriber] = None,
        # 触发VLM的条件
        max_objects: int = 15,  # 检测物体数量超过此值时触发VLM
        min_avg_confidence: float = 0.6,  # 平均置信度低于此值时触发VLM
        max_low_conf_ratio: float = 0.3,  # 低置信度物体比例超过此值时触发VLM
        low_conf_threshold: float = 0.5,  # 判断为"低置信度"的阈值
    ):
        """
        初始化自适应描述器
        
        :param detector: 物体检测器
        :param vlm_describer: VLM描述器（可选，不提供则降级为模板描述）
        :param template_describer: 模板描述器（可选，默认创建）
        :param max_objects: 触发VLM的最大物体数
        :param min_avg_confidence: 触发VLM的最小平均置信度
        :param max_low_conf_ratio: 触发VLM的最大低置信度比例
        :param low_conf_threshold: 判断为低置信度的阈值
        """
        self.detector = detector
        self.vlm_describer = vlm_describer
        self.template_describer = template_describer or TemplateDescriber(include_confidence=False)
        
        # 触发条件
        self.max_objects = max_objects
        self.min_avg_confidence = min_avg_confidence
        self.max_low_conf_ratio = max_low_conf_ratio
        self.low_conf_threshold = low_conf_threshold

    def _should_use_vlm(self, detections: List[DetectionResult]) -> tuple[bool, str]:
        """
        判断是否应该使用VLM加强识别
        
        :return: (should_use_vlm, reason)
        """
        if not detections:
            return False, "no_detections"
        
        if len(detections) > self.max_objects:
            return True, f"too_many_objects({len(detections)}>{self.max_objects})"
        
        # 计算平均置信度
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        if avg_conf < self.min_avg_confidence:
            return True, f"low_avg_confidence({avg_conf:.2f}<{self.min_avg_confidence})"
        
        # 计算低置信度物体比例
        low_conf_count = sum(1 for d in detections if d.confidence < self.low_conf_threshold)
        low_conf_ratio = low_conf_count / len(detections)
        if low_conf_ratio > self.max_low_conf_ratio:
            return True, f"high_low_conf_ratio({low_conf_ratio:.2f}>{self.max_low_conf_ratio})"
        
        return False, "quality_good"

    def describe(self, detections: List[DetectionResult]) -> str:
        """
        根据检测结果质量自动选择描述策略
        
        :param detections: 检测结果列表
        :return: 场景描述文本
        """
        should_use_vlm, reason = self._should_use_vlm(detections)
        
        if should_use_vlm and self.vlm_describer:
            # 使用VLM加强识别
            return self._describe_with_vlm(detections, reason)
        else:
            # 使用模板描述
            return self.template_describer.describe(detections)

    def _describe_with_vlm(self, detections: List[DetectionResult], reason: str) -> str:
        """
        使用VLM加强识别
        
        :param detections: 初始检测结果
        :param reason: 触发VLM的原因
        :return: VLM生成的描述
        """
        # 这里需要原始图像，但当前接口只有检测结果
        # 实际使用时需要修改接口或在外层传入图像
        try:
            # 如果VLM描述器支持从检测结果生成描述
            if hasattr(self.vlm_describer, 'describe_from_detections'):
                return self.vlm_describer.describe_from_detections(detections, reason)
            else:
                # 降级到模板描述，并标注使用了VLM模式
                template_desc = self.template_describer.describe(detections)
                return f"[VLM模式-{reason}] {template_desc}"
        except Exception as e:
            # VLM调用失败，降级到模板描述
            template_desc = self.template_describer.describe(detections)
            return f"[VLM失败，已降级] {template_desc}"

    def get_detection_quality_score(self, detections: List[DetectionResult]) -> float:
        """
        计算检测质量评分 (0-1)
        
        :return: 质量评分，1.0表示最优
        """
        if not detections:
            return 0.0
        
        # 物体数量评分（最优范围3-8个）
        obj_count = len(detections)
        if 3 <= obj_count <= 8:
            obj_score = 1.0
        elif obj_count < 3:
            obj_score = 0.5 + obj_count / 6
        else:
            obj_score = max(0.3, 1.0 - (obj_count - 8) / 20)
        
        # 置信度评分
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        conf_score = avg_conf
        
        # 置信度分布评分（低置信度物体比例越低越好）
        low_conf_ratio = sum(1 for d in detections if d.confidence < self.low_conf_threshold) / len(detections)
        dist_score = 1.0 - low_conf_ratio
        
        # 综合评分（加权平均）
        quality_score = 0.3 * obj_score + 0.4 * conf_score + 0.3 * dist_score
        return quality_score

    def get_detection_stats(self, detections: List[DetectionResult]) -> Dict[str, Any]:
        """
        获取检测统计信息
        
        :return: 统计字典
        """
        if not detections:
            return {
                "total_count": 0,
                "avg_confidence": 0.0,
                "low_conf_count": 0,
                "low_conf_ratio": 0.0,
                "quality_score": 0.0,
                "should_use_vlm": False,
                "vlm_reason": "no_detections"
            }
        
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        low_conf_count = sum(1 for d in detections if d.confidence < self.low_conf_threshold)
        low_conf_ratio = low_conf_count / len(detections)
        quality_score = self.get_detection_quality_score(detections)
        should_use_vlm, reason = self._should_use_vlm(detections)
        
        return {
            "total_count": len(detections),
            "avg_confidence": avg_conf,
            "low_conf_count": low_conf_count,
            "low_conf_ratio": low_conf_ratio,
            "quality_score": quality_score,
            "should_use_vlm": should_use_vlm,
            "vlm_reason": reason,
            "detections": [
                {
                    "class_name": d.class_name,
                    "confidence": d.confidence,
                    "bbox": d.bbox
                }
                for d in detections
            ]
        }


class SmartPipeline:
    """
    智能视觉处理管道
    
    集成检测器和自适应描述器，提供端到端的场景理解能力
    """

    def __init__(
        self,
        detector: BaseDetector,
        vlm_describer: Optional[BaseVLMDescriber] = None,
        adaptive_config: Optional[Dict[str, Any]] = None,
    ):
        """
        初始化智能管道
        
        :param detector: 物体检测器
        :param vlm_describer: VLM描述器（可选）
        :param adaptive_config: 自适应描述器配置
        """
        self.detector = detector
        self.vlm_describer = vlm_describer
        
        # 创建自适应描述器
        config = adaptive_config or {}
        self.describer = AdaptiveDescriber(
            detector=detector,
            vlm_describer=vlm_describer,
            **config
        )

    def process(self, image: np.ndarray) -> Dict[str, Any]:
        """
        处理图像，返回检测结果和场景描述
        
        :param image: BGR格式图像
        :return: 处理结果字典
        """
        # 执行检测
        detections = self.detector.detect(image)
        
        # 生成描述
        description = self.describer.describe(detections)
        
        # 获取统计信息
        stats = self.describer.get_detection_stats(detections)
        
        return {
            "image_shape": image.shape,
            "detections": detections,
            "description": description,
            "stats": stats,
            "used_vlm": stats["should_use_vlm"]
        }

    def process_with_vlm_image(self, image: np.ndarray) -> Dict[str, Any]:
        """
        处理图像，支持VLM直接使用原始图像
        
        :param image: BGR格式图像
        :return: 处理结果字典
        """
        # 执行检测
        detections = self.detector.detect(image)
        
        # 判断是否需要VLM
        should_use_vlm, reason = self.describer._should_use_vlm(detections)
        
        if should_use_vlm and self.vlm_describer:
            # 使用VLM直接处理原始图像
            try:
                description = self.vlm_describer.describe_scene(image, detections)
            except Exception as e:
                # 降级到模板描述
                description = self.describer.template_describer.describe(detections)
                reason = f"{reason}(VLM失败)"
        else:
            # 使用模板描述
            description = self.describer.template_describer.describe(detections)
        
        # 获取统计信息
        stats = self.describer.get_detection_stats(detections)
        
        return {
            "image_shape": image.shape,
            "detections": detections,
            "description": description,
            "stats": stats,
            "used_vlm": should_use_vlm,
            "vlm_reason": reason
        }
