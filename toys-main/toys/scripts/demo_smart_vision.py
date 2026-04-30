"""
Smart Vision System Demo - Adaptive Detection with VLM
"""

from typing import List, Dict, Any, Tuple


class DetectionResult:
    def __init__(self, class_name: str, confidence: float, bbox: Tuple[int, int, int, int]):
        self.class_name = class_name
        self.confidence = confidence
        self.bbox = bbox


class TemplateDescriber:
    def __init__(self, include_confidence: bool = False):
        self.include_confidence = include_confidence
    
    @staticmethod
    def _describe_position(bbox: Tuple[int, int, int, int]) -> str:
        x, y, w, h = bbox
        horiz = "left" if x + w * 0.5 < 300 else "right" if x + w * 0.5 > 700 else "center"
        vert = "top" if y + h * 0.5 < 250 else "bottom" if y + h * 0.5 > 550 else "middle"
        return "center" if horiz == "center" and vert == "middle" else f"{horiz}-{vert}"
    
    @staticmethod
    def _count_by_class(detections: List[DetectionResult]) -> Dict[str, List[DetectionResult]]:
        grouped = {}
        for det in detections:
            grouped.setdefault(det.class_name, []).append(det)
        return grouped
    
    def _format_single_class(self, class_name: str, items: List[DetectionResult]) -> str:
        count = len(items)
        prefix = f"{count} x"
        main_det = max(items, key=lambda d: d.bbox[2] * d.bbox[3])
        pos_desc = self._describe_position(main_det.bbox)
        conf_part = f" (conf: {main_det.confidence:.2f})" if self.include_confidence else ""
        return f"{pos_desc}: {prefix} {class_name}{conf_part}"
    
    def describe(self, detections: List[DetectionResult]) -> str:
        if not detections:
            return "No objects detected."
        grouped = self._count_by_class(detections)
        sorted_items = sorted(grouped.items(), key=lambda kv: (-len(kv[1]), kv[0]))
        parts = [self._format_single_class(cn, items) for cn, items in sorted_items]
        return " | ".join(parts)


class AdaptiveDescriber:
    def __init__(self, template_describer=None, max_objects=15, min_avg_confidence=0.6, max_low_conf_ratio=0.3, low_conf_threshold=0.5):
        self.template_describer = template_describer or TemplateDescriber()
        self.max_objects = max_objects
        self.min_avg_confidence = min_avg_confidence
        self.max_low_conf_ratio = max_low_conf_ratio
        self.low_conf_threshold = low_conf_threshold
    
    def _should_use_vlm(self, detections: List[DetectionResult]) -> Tuple[bool, str]:
        if not detections:
            return False, "no_detections"
        if len(detections) > self.max_objects:
            return True, f"too_many_objects({len(detections)}>{self.max_objects})"
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        if avg_conf < self.min_avg_confidence:
            return True, f"low_avg_confidence({avg_conf:.2f}<{self.min_avg_confidence})"
        low_conf_count = sum(1 for d in detections if d.confidence < self.low_conf_threshold)
        low_conf_ratio = low_conf_count / len(detections)
        if low_conf_ratio > self.max_low_conf_ratio:
            return True, f"high_low_conf_ratio({low_conf_ratio:.2f}>{self.max_low_conf_ratio})"
        return False, "quality_good"
    
    def describe(self, detections: List[DetectionResult]) -> str:
        return self.template_describer.describe(detections)
    
    def get_detection_quality_score(self, detections: List[DetectionResult]) -> float:
        if not detections:
            return 0.0
        obj_count = len(detections)
        obj_score = 1.0 if 3 <= obj_count <= 8 else (0.5 + obj_count / 6 if obj_count < 3 else max(0.3, 1.0 - (obj_count - 8) / 20))
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        low_conf_ratio = sum(1 for d in detections if d.confidence < self.low_conf_threshold) / len(detections)
        dist_score = 1.0 - low_conf_ratio
        return 0.3 * obj_score + 0.4 * avg_conf + 0.3 * dist_score
    
    def get_detection_stats(self, detections: List[DetectionResult]) -> Dict[str, Any]:
        if not detections:
            return {"total_count": 0, "avg_confidence": 0.0, "low_conf_count": 0, "low_conf_ratio": 0.0, "quality_score": 0.0, "should_use_vlm": False, "vlm_reason": "no_detections"}
        avg_conf = sum(d.confidence for d in detections) / len(detections)
        low_conf_count = sum(1 for d in detections if d.confidence < self.low_conf_threshold)
        low_conf_ratio = low_conf_count / len(detections)
        quality_score = self.get_detection_quality_score(detections)
        should_use_vlm, reason = self._should_use_vlm(detections)
        return {"total_count": len(detections), "avg_confidence": avg_conf, "low_conf_count": low_conf_count, "low_conf_ratio": low_conf_ratio, "quality_score": quality_score, "should_use_vlm": should_use_vlm, "vlm_reason": reason}


def create_mock_detections(scenario: str) -> List[DetectionResult]:
    if scenario == "good":
        return [DetectionResult("pikachu", 0.95, (100, 100, 50, 60)), DetectionResult("spoon", 0.92, (200, 150, 40, 30)), DetectionResult("block", 0.88, (300, 200, 60, 50))]
    elif scenario == "too_many":
        return [DetectionResult(f"obj{i}", 0.5 + (i % 5) * 0.1, (50 + i * 30, 100 + (i % 3) * 50, 40, 40)) for i in range(20)]
    elif scenario == "low_confidence":
        return [DetectionResult("obj1", 0.45, (100, 100, 50, 60)), DetectionResult("obj2", 0.48, (200, 150, 40, 30)), DetectionResult("obj3", 0.42, (300, 200, 60, 50)), DetectionResult("obj4", 0.50, (150, 250, 50, 50))]
    elif scenario == "mixed":
        return [DetectionResult("pikachu", 0.92, (100, 100, 50, 60)), DetectionResult("spoon", 0.88, (200, 150, 40, 30)), DetectionResult("unknown1", 0.45, (300, 200, 60, 50)), DetectionResult("unknown2", 0.48, (150, 250, 50, 50)), DetectionResult("block", 0.85, (400, 100, 50, 50))]
    else:
        raise ValueError(f"Unknown scenario: {scenario}")


if __name__ == "__main__":
    print("\n" + "=" * 70)
    print("  ADAPTIVE VISION SYSTEM DEMO")
    print("=" * 70)
    
    template_describer = TemplateDescriber(include_confidence=True)
    adaptive_describer = AdaptiveDescriber(template_describer=template_describer, max_objects=15, min_avg_confidence=0.6, max_low_conf_ratio=0.3, low_conf_threshold=0.5)
    
    scenarios = [
        ("good", "[GOOD] High quality - No VLM needed"),
        ("too_many", "[BAD] Too many objects - VLM needed"),
        ("low_confidence", "[BAD] Low confidence - VLM needed"),
        ("mixed", "[WARN] Mixed case - VLM may be needed")
    ]
    
    for scenario, description in scenarios:
        print(f"\n{description}")
        print("-" * 70)
        detections = create_mock_detections(scenario)
        stats = adaptive_describer.get_detection_stats(detections)
        
        print(f"Detection count:   {stats['total_count']}")
        print(f"Avg confidence:    {stats['avg_confidence']:.3f}")
        print(f"Low conf objects:  {stats['low_conf_count']}/{stats['total_count']} ({stats['low_conf_ratio']:.1%})")
        print(f"Quality score:     {stats['quality_score']:.3f}")
        print(f"Use VLM:           {'YES' if stats['should_use_vlm'] else 'NO'}")
        print(f"Trigger reason:    {stats['vlm_reason']}")
        
        description_text = adaptive_describer.describe(detections)
        print(f"\nDescription: {description_text}")
        
        print(f"\nDetection details:")
        for det in detections[:5]:
            conf_indicator = "[OK]" if det.confidence >= 0.7 else "[WARN]" if det.confidence >= 0.5 else "[LOW]"
            print(f"  {conf_indicator} {det.class_name:12} confidence: {det.confidence:.3f}")
        if len(detections) > 5:
            print(f"  ... and {len(detections) - 5} more objects")
    
    print("\n" + "=" * 70)
    print("  DEMO COMPLETED!")
    print("=" * 70 + "\n")
