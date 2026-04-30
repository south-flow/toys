#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Smart Vision Mode - Adaptive VLM Demo

This script demonstrates the adaptive VLM system:
- Automatically calls VLM when detection results are too many or confidence is low
- Supports real-time camera processing and image file processing
- Shows detailed detection statistics and quality scores

Usage:
    python smart_vision_demo.py                    # Interactive menu
    python smart_vision_demo.py --mode camera      # Camera mode
    python smart_vision_demo.py --mode image --input image.jpg  # Image mode
    python smart_vision_demo.py --mode test        # Test mode (no camera needed)
"""

import sys
import os
import argparse
import time
from datetime import datetime
from pathlib import Path

# Add project path
ROOT = Path(__file__).parent.parent.parent
sys.path.insert(0, str(ROOT))

try:
    import cv2
    import numpy as np
except ImportError:
    print("[ERROR] Missing dependency: opencv-python")
    print("[INFO] Install with: pip install opencv-python")
    sys.exit(1)


def print_banner():
    """Print welcome banner"""
    print("""
    ============================================================
    [SMART VISION] Adaptive VLM Demo
    Automatically calls VLM when detection quality is poor
    ============================================================
    """)


def print_help():
    """Print help information"""
    print("""
    ============================================================
    KEYBOARD SHORTCUTS
    ============================================================
    [SPACE] - Process current frame
    [V]     - Toggle VLM mode (ON/OFF)
    [S]     - Save current frame
    [H]     - Show help
    [Q]     - Exit
    ============================================================
    """)


def load_vision_pipeline():
    """Load vision processing pipeline"""
    try:
        from toys.src.pipeline.smart_pipeline import create_vision_pipeline
        return create_vision_pipeline(use_vlm=False, detector_device="cpu")
    except ImportError as e:
        print(f"[ERROR] Cannot import vision module: {e}")
        print("[INFO] Make sure all dependencies are installed")
        return None


def run_camera_mode():
    """Real-time camera processing mode"""
    print("\n[CAMERA MODE]")
    print("-" * 60)
    
    pipeline = load_vision_pipeline()
    if not pipeline:
        return
    
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("[ERROR] Cannot open camera")
        return
    
    print("[OK] Camera opened")
    print_help()
    
    use_vlm = False
    frame_count = 0
    
    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            
            frame_count += 1
            display_frame = frame.copy()
            
            # Display info
            cv2.putText(display_frame, f"Frame: {frame_count}", (10, 30), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
            vlm_text = "VLM: ON" if use_vlm else "VLM: OFF"
            color = (0, 255, 0) if use_vlm else (0, 165, 255)
            cv2.putText(display_frame, vlm_text, (10, 60), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.7, color, 2)
            cv2.putText(display_frame, "Press [SPACE] to process, [H] for help", (10, 90), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 0), 1)
            
            cv2.imshow("Smart Vision - Camera Mode", display_frame)
            key = cv2.waitKey(1) & 0xFF
            
            if key == ord("q"):
                print("\n[EXIT] Exiting camera mode")
                break
            elif key == ord("h"):
                print_help()
            elif key == ord("v"):
                use_vlm = not use_vlm
                print(f"\n[VLM] {'Enabled' if use_vlm else 'Disabled'}")
            elif key == ord("s"):
                filename = f"smart_vision_{datetime.now().strftime('%Y%m%d_%H%M%S')}.jpg"
                cv2.imwrite(filename, frame)
                print(f"\n[SAVE] Frame saved: {filename}")
            elif key == 32:  # Space
                print(f"\n{'='*60}")
                print(f"[TIME] {datetime.now().strftime('%H:%M:%S')} - Processing...")
                start_time = time.time()
                
                # Recreate pipeline to toggle VLM mode
                if use_vlm:
                    try:
                        from toys.src.pipeline.smart_pipeline import create_vision_pipeline
                        pipeline = create_vision_pipeline(use_vlm=True, detector_device="cpu")
                    except Exception as e:
                        print(f"[WARN] VLM init failed: {e}")
                        print("[INFO] Make sure DASHSCOPE_API_KEY is set")
                        pipeline = load_vision_pipeline()
                else:
                    pipeline = load_vision_pipeline()
                
                try:
                    result = pipeline.process(frame)
                    elapsed = time.time() - start_time
                    
                    stats = result['stats']
                    print(f"\n[STATS] Detection Results:")
                    print(f"  Object count:      {stats['total_count']}")
                    print(f"  Avg confidence:    {stats['avg_confidence']:.3f}")
                    print(f"  Low conf ratio:    {stats['low_conf_ratio']:.1%}")
                    print(f"  Quality score:     {stats['quality_score']:.3f}")
                    print(f"  Use VLM:           {'YES' if result['used_vlm'] else 'NO'}")
                    print(f"  Trigger reason:    {result['vlm_reason']}")
                    
                    print(f"\n[DESC] Scene Description:")
                    print(f"  {result['description']}")
                    
                    print(f"\n[PERF] Performance:")
                    print(f"  Processing time:   {elapsed:.2f}s")
                    print("="*60)
                except Exception as e:
                    print(f"[ERROR] Processing failed: {e}")
                    print("="*60)
    
    except KeyboardInterrupt:
        print("\n[INTERRUPT] Received interrupt signal")
    finally:
        cap.release()
        cv2.destroyAllWindows()
        print("\n[OK] Camera closed")


def run_image_mode(image_path):
    """Image file processing mode"""
    print(f"\n[IMAGE MODE] {image_path}")
    print("-" * 60)
    
    if not os.path.exists(image_path):
        print(f"[ERROR] Image not found: {image_path}")
        return
    
    frame = cv2.imread(image_path)
    if frame is None:
        print("[ERROR] Cannot read image")
        return
    
    pipeline = load_vision_pipeline()
    if not pipeline:
        return
    
    print("[PROCESS] Processing...")
    start_time = time.time()
    
    try:
        result = pipeline.process(frame)
        elapsed = time.time() - start_time
        
        stats = result['stats']
        print(f"\n{'='*60}")
        print("[STATS] Detection Results:")
        print("="*60)
        print(f"Object count:      {stats['total_count']}")
        print(f"Avg confidence:    {stats['avg_confidence']:.3f}")
        print(f"Low conf ratio:    {stats['low_conf_ratio']:.1%}")
        print(f"Quality score:     {stats['quality_score']:.3f}")
        print(f"Use VLM:           {'YES' if result['used_vlm'] else 'NO'}")
        print(f"Trigger reason:    {result['vlm_reason']}")
        
        print(f"\n[DESC] Scene Description:")
        print(f"{result['description']}")
        
        print(f"\n[PERF] Performance:")
        print(f"Processing time:   {elapsed:.2f}s")
        print("="*60)
        
        # Display image
        cv2.imshow("Smart Vision - Image Mode", frame)
        print("\nPress any key to close...")
        cv2.waitKey(0)
        cv2.destroyAllWindows()
    
    except Exception as e:
        print(f"[ERROR] Processing failed: {e}")


def run_test_mode():
    """Test mode - simulated detection results"""
    print("\n[TEST MODE] Simulated Detection Results")
    print("-" * 60)
    
    try:
        from toys.src.vision.detector import DetectionResult
        from toys.src.vision.scene_describer import TemplateDescriber
        from toys.src.vision.adaptive_describer import AdaptiveDescriber
    except ImportError as e:
        print(f"[ERROR] Cannot import module: {e}")
        return
    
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
    print("[OK] Test completed!")
    print("="*60)


def run_interactive_menu():
    """Interactive menu"""
    print_banner()
    
    while True:
        print(f"\n{'='*60}")
        print("[MENU] Main Menu")
        print("="*60)
        print("1. Real-time camera processing")
        print("2. Image file processing")
        print("3. Test mode (simulated detection)")
        print("4. Help")
        print("0. Exit")
        print("="*60)
        
        choice = input("\nSelect (0-4): ").strip()
        
        if choice == "0":
            print("\n[EXIT] Goodbye!")
            break
        elif choice == "1":
            run_camera_mode()
        elif choice == "2":
            image_path = input("Enter image path: ").strip()
            run_image_mode(image_path)
        elif choice == "3":
            run_test_mode()
        elif choice == "4":
            print_help()
        else:
            print("[ERROR] Invalid selection")


def main():
    """Main function"""
    parser = argparse.ArgumentParser(
        description="Smart Vision Mode - Adaptive VLM Demo",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python smart_vision_demo.py                    # Interactive menu
  python smart_vision_demo.py --mode camera      # Camera mode
  python smart_vision_demo.py --mode image --input image.jpg  # Image mode
  python smart_vision_demo.py --mode test        # Test mode
        """
    )
    parser.add_argument("--mode", choices=["camera", "image", "test", "menu"],
                       default="menu", help="Run mode")
    parser.add_argument("--input", help="Input image path (required for image mode)")
    
    args = parser.parse_args()
    
    print_banner()
    
    if args.mode == "menu":
        run_interactive_menu()
    elif args.mode == "camera":
        run_camera_mode()
    elif args.mode == "image":
        if not args.input:
            print("[ERROR] Image mode requires --input parameter")
            sys.exit(1)
        run_image_mode(args.input)
    elif args.mode == "test":
        run_test_mode()
    
    print("\n[OK] Program ended\n")


if __name__ == "__main__":
    main()
