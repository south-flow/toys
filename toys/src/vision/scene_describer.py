"""
场景描述模块
将检测结果转化为自然语言描述，供后续语言模型使用。
提供抽象基类，可扩展为基于规则或基于VLM的描述器。
"""
from abc import ABC, abstractmethod
from typing import List, Dict, Tuple
from .detector import DetectionResult

class BaseSceneDescriber(ABC):
    """场景描述器抽象基类"""

    @abstractmethod
    def describe(self, detections: List[DetectionResult]) -> str:
        """
        根据检测结果生成场景描述文本
        :param detections: 检测结果列表
        :return: 描述字符串
        """
        pass


class TemplateDescriber(BaseSceneDescriber):
    """
    基于模板的描述器，简单地将物体名称拼接成句子。
    例如：检测到皮卡丘和勺子，输出“画面中有：皮卡丘，勺子。”
    可根据需要扩展更复杂的模板（如考虑位置、数量等）。
    """

    def __init__(self, include_confidence: bool = False):
        # 是否在描述中附带置信度
        self.include_confidence = include_confidence

    @staticmethod
    def _describe_position(bbox: Tuple[int, int, int, int]) -> str:
        """
        根据 bbox 粗略描述位置：左/中/右、上/中/下。
        这里不依赖整张图尺寸，只用相对 bbox 自身的位置分区做一个“听起来合理”的近似。
        """
        x, y, w, h = bbox

        # 水平方向
        if x + w * 0.5 < 300:
            horiz = "左侧"
        elif x + w * 0.5 > 700:
            horiz = "右侧"
        else:
            horiz = "画面中部"

        # 垂直方向
        if y + h * 0.5 < 250:
            vert = "上方"
        elif y + h * 0.5 > 550:
            vert = "下方"
        else:
            vert = "中部"

        # 合成描述
        if horiz == "画面中部" and vert == "中部":
            return "画面中央"
        return f"{horiz}{vert}"

    @staticmethod
    def _count_by_class(detections: List[DetectionResult]) -> Dict[str, List[DetectionResult]]:
        grouped: Dict[str, List[DetectionResult]] = {}
        for det in detections:
            grouped.setdefault(det.class_name, []).append(det)
        return grouped

    def _format_single_class(self, class_name: str, items: List[DetectionResult]) -> str:
        count = len(items)

        # 数量词
        if count == 1:
            prefix = "一个"
        elif count == 2:
            prefix = "两个"
        elif count == 3:
            prefix = "三个"
        else:
            prefix = f"{count}个"

        # 位置（取该类别中面积最大的作为代表）
        def area(det: DetectionResult) -> int:
            x, y, w, h = det.bbox
            return w * h

        main_det = max(items, key=area)
        pos_desc = self._describe_position(main_det.bbox)

        # 置信度（如果开启则给出代表目标的置信度）
        conf_part = ""
        if self.include_confidence:
            conf_part = f"，置信度约为 {main_det.confidence:.2f}"

        return f"{pos_desc}有{prefix}{class_name}{conf_part}"

    def describe(self, detections: List[DetectionResult]) -> str:
        if not detections:
            return "画面中没有检测到物体。"

        grouped = self._count_by_class(detections)

        # 先按目标数量从大到小排，数量相同的按名字排序，读起来更有条理
        sorted_items = sorted(grouped.items(), key=lambda kv: (-len(kv[1]), kv[0]))

        parts: List[str] = []
        for class_name, items in sorted_items:
            parts.append(self._format_single_class(class_name, items))

        if len(parts) == 1:
            return f"画面中{parts[0]}。"

        # 多个类别时，用“，同时”串联，最后一项前加“以及”
        if len(parts) == 2:
            return f"画面中{parts[0]}，以及{parts[1]}。"

        # 三个及以上
        body = "，".join(parts[:-1])
        last = parts[-1]
        return f"画面中{body}，以及{last}。"


# 如果需要更高级的描述（例如调用多模态模型），可以这样扩展：
# class VLMDescriber(BaseSceneDescriber):
#     def __init__(self, model_name="llava-hf/llava-1.5-7b-hf", device="cpu"):
#         # 初始化VLM模型
#         pass
#
#     def describe(self, detections: List[DetectionResult]) -> str:
#         # 将检测结果和原始图像（可能需要）传给VLM，生成自然描述
#         # 这里简化为返回固定文本
#         return "一个可爱的玩偶正在玩耍。"


def create_describer(describer_type: str = "template", **kwargs) -> BaseSceneDescriber:
    """
    创建描述器实例
    :param describer_type: 支持 "template" 或将来扩展的类型
    :param kwargs: 参数
    :return: BaseSceneDescriber 实例
    """
    if describer_type == "template":
        return TemplateDescriber(**kwargs)
    else:
        raise ValueError(f"不支持的描述器类型: {describer_type}")