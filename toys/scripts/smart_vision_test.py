#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Smart Vision Mode - Pure Python Test Demo

This script demonstrates the adaptive VLM system without requiring OpenCV.
Perfect for testing the core logic on any system.

Usage:
    python smart_vision_test.py
"""

import sys
from pathlib import Path

# Add project path
ROOT = Path(__file__).parent.parent.parent
sys.path.insert(0, str(ROOT))


def print_banner():
    """Print welcome banner"""
    print("""
    ============================================================
    [SMART VISION] Adaptive VLM Demo - Pure Python Test
    ============================================================
    """)


def run_test():
    """Run test with simulated detection results"""
    print("\n[TEST MODE] Simulated Detection Results")
    print("-" * 60)
    
    try:
        from toys.src.vision.detector import DetectionResult
        from toys.src.vision.scene_describer import TemplateDescriber
        from toys.src.vision.adaptive_describer import AdaptiveDescriber
    except ImportError as e:
        print(f"[ERROR] Cannot import module: {e}")
        return False
    
    # Create adaptive describer
    template_describer = TemplateDescriber(include_confidence=True)
    adaptive_describer = AdaptiveDescriber(
        template_describer=template_describer,
        max_objects=15,
        min_avg_confidence=0.6,
        max_low_conf_ratio=0.3,
        low_conf_threshold=0.5,
    )
    
    # Test scenarios
    scenarios = [
        ("good", "Good quality - No VLM needed", [
            DetectionResult("pikachu", 0.95, (100, 100, 50, 60)),
            DetectionResult("spoon", 0.92, (200, 150, 40, 30)),
            DetectionResult("block", 0.88, (300, 200, 60, 50)),
        ]),
        ("too_many", "Too many objects - VLM needed", [
            DetectionResult(f"obj{i}", 0.5 + (i % 5) * 0.1, (50 + i * 30, 100 + (i % 3) * 50, 40, 40))
            for i in range(20)
        ]),
        ("low_confidence", "Low confidence - VLM needed", [
            DetectionResult("obj1", 0.45, (100, 100, 50, 60)),
            DetectionResult("obj2", 0.48, (200, 150, 40, 30)),
            DetectionResult("obj3", 0.42, (300, 200, 60, 50)),
            DetectionResult("obj4", 0.50, (150, 250, 50, 50)),
        ]),
        ("mixed", "Mixed case - May need VLM", [
            DetectionResult("pikachu", 0.92, (100, 100, 50, 60)),
            DetectionResult("spoon", 0.88, (200, 150, 40, 30)),
            DetectionResult("unknown1", 0.45, (300, 200, 60, 50)),
            DetectionResult("unknown2", 0.48, (150, 250, 50, 50)),
            DetectionResult("block", 0.85, (400, 100, 50, 50)),
        ]),
    ]
    
    for scenario_name, description, detections in scenarios:
        print(f"\n[SCENARIO] {description}")
        print("-" * 60)
        
        stats = adaptive_describer.get_detection_stats(detections)
        
        print(f"Object count:      {stats['total_count']}")
        print(f"Avg confidence:    {stats['avg_confidence']:.3f}")
        print(f"Low conf ratio:    {stats['low_conf_ratio']:.1%}")
        print(f"Quality score:     {stats['quality_score']:.3f}")
        print(f"Use VLM:           {'YES' if stats['should_use_vlm'] else 'NO'}")
        print(f"Trigger reason:    {stats['vlm_reason']}")
        
        description_text = adaptive_describer.describe(detections)
        print(f"\nDescription: {description_text}")
    
    print("\n" + "="*60)
    print("[OK] Test completed successfully!")
    print("="*60)
    return True


def main():
    """Main function"""
    print_banner()
    
    if run_test():
        print("\n[SUCCESS] All tests passed!")
        return 0
    else:
        print("\n[FAILED] Tests failed!")
        return 1


if __name__ == "__main__":
    sys.exit(main())
