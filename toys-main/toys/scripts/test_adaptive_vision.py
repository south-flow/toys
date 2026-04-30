"""
自适应视觉系统测试脚本

演示智能模式如何根据检测质量自动选择描述策略
"""

import sys
import os
import numpy as np
from pathlib import Path

# 添加项目路径
project_root = Path(__file__).parent.parent
sys.path.insert(0, str(project_root))

from toys.src.vision.detector import DetectionResult, YOLODetector
from toys.src.vision.scene_describer import TemplateDescriber
from toys.src.vision.adaptive_describer import AdaptiveDescriber, SmartPipeline
from toys.src.vision.vlm_describer import create_vlm_describer


def create_mock_detections(scenario: str) -> list:
    """
    创建模拟检测结果用于测试
    
    :param scenario: 场景类型
        - "good": 检测质量好（3-5个物体，高置信度）
        - "too_many": 检测物体过多（>15个）
        - "low_confidence": 置信度过低
        - "mixed": 混合情况（部分低置信度）
    """
    if scenario == "good":
        # 质量好的检测结果
        return [
            DetectionResult("皮卡丘", 0.95, (100, 100, 50, 60)),
            DetectionResult("勺子", 0.92, (200, 150, 40, 30)),
            DetectionResult("积木", 0.88, (300, 200, 60, 50)),
        ]
    
    elif scenario == "too_many":
        # 检测物体过多
        detections = []
        for i in range(20):
            detections.append(
                DetectionResult(
                    f"物体{i}",
                    0.5 + (i % 5) * 0.1,
                    (50 + i * 30, 100 + (i % 3) * 50, 40, 40)
                )
            )
        return detections
    
    elif scenario == "low_confidence":
        # 置信度过低
        return [
            DetectionResult("物体1", 0.45, (100, 100, 50, 60)),
            DetectionResult("物体2", 0.48, (200, 150, 40, 30)),
            DetectionResult("物体3", 0.42, (300, 200, 60, 50)),
            DetectionResult("物体4", 0.50, (150, 250, 50, 50)),
        ]
    
    elif scenario == "mixed":
        # 混合情况：部分高置信度，部分低置信度
        return [
            DetectionResult("皮卡丘", 0.92, (100, 100, 50, 60)),
            DetectionResult("勺子", 0.88, (200, 150, 40, 30)),
            DetectionResult("不明物体1", 0.45, (300, 200, 60, 50)),
            DetectionResult("不明物体2", 0.48, (150, 250, 50, 50)),
            DetectionResult("积木", 0.85, (400, 100, 50, 50)),
        ]
    
    else:
        raise ValueError(f"未知场景: {scenario}")


def test_adaptive_describer():
    """测试自适应描述器"""
    print("=" * 60)
    print("自适应视觉系统测试")
    print("=" * 60)
    
    # 创建描述器
    template_describer = TemplateDescriber(include_confidence=True)
    
    # 创建自适应描述器（不使用VLM，仅演示逻辑）
    adaptive_describer = AdaptiveDescriber(
        detector=None,  # 这里不需要实际的检测器
        vlm_describer=None,  # 暂不使用VLM
        template_describer=template_describer,
        max_objects=15,
        min_avg_confidence=0.6,
        max_low_conf_ratio=0.3,
        low_conf_threshold=0.5,
    )
    
    # 测试不同场景
    scenarios = ["good", "too_many", "low_confidence", "mixed"]
    
    for scenario in scenarios:
        print(f"\n【场景：{scenario}】")
        print("-" * 60)
        
        detections = create_mock_detections(scenario)
        
        # 获取统计信息
        stats = adaptive_describer.get_detection_stats(detections)
        
        print(f"检测物体数: {stats['total_count']}")
        print(f"平均置信度: {stats['avg_confidence']:.3f}")
        print(f"低置信度物体: {stats['low_conf_count']}/{stats['total_count']} ({stats['low_conf_ratio']:.1%})")
        print(f"质量评分: {stats['quality_score']:.3f}")
        print(f"是否使用VLM: {stats['should_use_vlm']}")
        print(f"触发原因: {stats['vlm_reason']}")
        
        # 生成描述
        description = adaptive_describer.describe(detections)
        print(f"\n生成的描述:")
        print(f"  {description}")
        
        # 详细的检测结果
        print(f"\n检测详情:")
        for det in detections[:5]:  # 只显示前5个
            print(f"  - {det.class_name}: 置信度 {det.confidence:.3f}")
        if len(detections) > 5:
            print(f"  ... 还有 {len(detections) - 5} 个物体")


def test_smart_pipeline():
    """测试智能管道"""
    print("\n" + "=" * 60)
    print("智能管道测试")
    print("=" * 60)
    
    # 创建模拟检测器
    class MockDetector:
        def __init__(self, scenario):
            self.scenario = scenario
        
        def detect(self, image):
            return create_mock_detections(self.scenario)
    
    # 测试不同场景
    scenarios = ["good", "too_many", "low_confidence", "mixed"]
    
    for scenario in scenarios:
        print(f"\n【场景：{scenario}】")
        print("-" * 60)
        
        # 创建管道
        detector = MockDetector(scenario)
        pipeline = SmartPipeline(
            detector=detector,
            vlm_describer=None,
            adaptive_config={
                "max_objects": 15,
                "min_avg_confidence": 0.6,
                "max_low_conf_ratio": 0.3,
            }
        )
        
        # 处理模拟图像
        mock_image = np.zeros((480, 640, 3), dtype=np.uint8)
        result = pipeline.process(mock_image)
        
        print(f"检测物体数: {result['stats']['total_count']}")
        print(f"平均置信度: {result['stats']['avg_confidence']:.3f}")
        print(f"质量评分: {result['stats']['quality_score']:.3f}")
        print(f"是否使用VLM: {result['used_vlm']}")
        print(f"\n生成的描述:")
        print(f"  {result['description']}")


def test_with_real_detector():
    """测试真实检测器（需要安装ultralytics）"""
    print("\n" + "=" * 60)
    print("真实检测器测试")
    print("=" * 60)
    
    try:
        from ultralytics import YOLO
        print("✓ ultralytics 已安装")
        
        # 创建检测器
        detector = YOLODetector(model_path="yolov8n.pt", conf_threshold=0.5, device="cpu")
        print("✓ YOLOv8 模型已加载")
        
        # 创建智能管道
        pipeline = SmartPipeline(
            detector=detector,
            vlm_describer=None,
            adaptive_config={
                "max_objects": 15,
                "min_avg_confidence": 0.6,
                "max_low_conf_ratio": 0.3,
            }
        )
        print("✓ 智能管道已创建")
        
        # 创建测试图像（随机噪声）
        test_image = np.random.randint(0, 255, (480, 640, 3), dtype=np.uint8)
        
        print("\n处理测试图像...")
        result = pipeline.process(test_image)
        
        print(f"检测物体数: {result['stats']['total_count']}")
        print(f"平均置信度: {result['stats']['avg_confidence']:.3f}")
        print(f"质量评分: {result['stats']['quality_score']:.3f}")
        print(f"是否使用VLM: {result['used_vlm']}")
        print(f"\n生成的描述:")
        print(f"  {result['description']}")
        
    except ImportError:
        print("✗ ultralytics 未安装，跳过真实检测器测试")
        print("  安装命令: pip install ultralytics")


def test_configuration_sensitivity():
    """测试配置参数的敏感性"""
    print("\n" + "=" * 60)
    print("配置参数敏感性测试")
    print("=" * 60)
    
    # 创建混合场景的检测结果
    detections = create_mock_detections("mixed")
    
    # 测试不同的配置
    configs = [
        {
            "name": "严格模式（容易触发VLM）",
            "max_objects": 5,
            "min_avg_confidence": 0.8,
            "max_low_conf_ratio": 0.2,
        },
        {
            "name": "平衡模式（默认）",
            "max_objects": 15,
            "min_avg_confidence": 0.6,
            "max_low_conf_ratio": 0.3,
        },
        {
            "name": "宽松模式（很少触发VLM）",
            "max_objects": 30,
            "min_avg_confidence": 0.4,
            "max_low_conf_ratio": 0.5,
        },
    ]
    
    for config in configs:
        print(f"\n【{config['name']}】")
        print("-" * 60)
        
        name = config.pop("name")
        
        describer = AdaptiveDescriber(
            detector=None,
            vlm_describer=None,
            template_describer=TemplateDescriber(),
            **config
        )
        
        stats = describer.get_detection_stats(detections)
        
        print(f"配置: max_objects={config['max_objects']}, "
              f"min_avg_confidence={config['min_avg_confidence']}, "
              f"max_low_conf_ratio={config['max_low_conf_ratio']}")
        print(f"是否使用VLM: {stats['should_use_vlm']}")
        print(f"触发原因: {stats['vlm_reason']}")


if __name__ == "__main__":
    # 运行所有测试
    test_adaptive_describer()
    test_smart_pipeline()
    test_configuration_sensitivity()
    
    # 可选：测试真实检测器
    # test_with_real_detector()
    
    print("\n" + "=" * 60)
    print("所有测试完成！")
    print("=" * 60)
