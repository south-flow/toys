"""
AI 玩具 Demo - 完整功能演示

功能：
1. 摄像头实时对话（增强版）- 支持手动/持续模式、音色/场景切换
2. 图像文件处理 - 处理单张图片
3. 角色识别（1
1）- 使用视觉语言模型识别玩具
4. 故事讲述模式 - AI创作连续故事（支持结构化输出）
5. 异步高性能模式 - 低延迟实时对话
6. 智能视觉模式 - 自1适应VLM加强识别
7. 音色切换演示 - 展示多音色选择功能
8. 交互式菜单 - 友好的用户界面

使用示例：
    python run_demo.py                              # 交互式菜单
    python run_demo.py --mode camera                # 摄像头模式
    python run_demo.py --mode image --input toy.jpg # 图像处理
    python run_demo.py --mode recognize --input toy.jpg --use-vlm
    python run_demo.py --mode story --role 皮卡丘
    python run_demo.py --mode async
    python run_demo.py --mode smart-vision          # 智能视觉模式
    python run_demo.py --mode voice-demo            # 音色切换演示
    python run_demo.py --scene comfort              # 指定场景模式
    python run_demo.py --voice-preset yunxi_boy     # 指定音色
"""
import argparse
import os
import sys
import time
import asyncio
from datetime import datetime

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
SRC = os.path.join(ROOT, "src")
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)
if SRC not in sys.path:
    sys.path.insert(0, SRC)

import cv2
import numpy as np


def print_banner():
    """打印欢迎横幅"""
    print("""
    ╔═══════════════════════════════════════════════════════╗
    ║           🎮 Toy AI - 智能玩具对话系统 🎮               ║
    ║     让普通玩具变成会说话、会思考的AI伙伴！                   ║
    ╚═══════════════════════════════════════════════════════╝
    """)


def print_help():
    """打印帮助信息"""
    print("""
    ═══════════════════════════════════════════════════════
    📖 使用指南
    ═══════════════════════════════════════════════════════
    🎥 摄像头模式：
       [空格] - 触发对话  [c] - 持续模式  [s] - 保存画面
       [h] - 帮助  [r] - 重置历史  [q] - 退出
    
    💬 对话技巧：
       - 将玩具放在摄像头前，确保光线充足
    ═══════════════════════════════════════════════════════
    """)


def load_settings():
    """加载配置"""
    try:
        config_dir = os.path.join(ROOT, "config")
        if config_dir not in sys.path:
            sys.path.insert(0, config_dir)

        import settings
        return settings
    except Exception as e:
        print(f"⚠️  使用默认配置: {e}")
        class _Defaults:
            PROJECT_ROOT = ROOT
            AUDIO_OUTPUT_DIR = os.path.join(ROOT, "outputs", "audio")
            PROMPTS_DIR = os.path.join(ROOT, "config", "prompts")
            LLM_API_KEY = os.environ.get("DASHSCOPE_API_KEY", "")
            LLM_BASE_URL = "https://dashscope.aliyuncs.com/compatible-mode/v1"
            LLM_MODEL = os.environ.get("LLM_MODEL", "qwen-plus")
            LLM_CLIENT_TYPE = "api"
            DETECTOR_MODEL_PATH = "yolov8n.pt"
            DETECTOR_CONF_THRESHOLD = 0.5
            DETECTOR_DEVICE = "cpu"
            TTS_VOICE = "zh-CN-XiaoyiNeural"
            TTS_VOICE_PRESET = "xiaoyi_girl"
            TTS_RATE = "+0%"
            TTS_VOLUME = "+0%"
            DEFAULT_ROLE_NAME = "小玩偶"
            DEFAULT_PERSONALITY = "温柔、耐心、喜欢和小朋友聊天"
            DEFAULT_STORY_SETTING = "一个温暖的儿童房间"
            USE_FIRST_SENTENCE_ONLY = True
            PROMPT_SCENE_MODE = "default"
            USE_STRUCTURED_OUTPUT = False
            LLM_MAX_TOKENS = 96
            LLM_TEMPERATURE = 0.6
            LLM_TOP_P = 0.9
        return _Defaults()


def build_pipeline(settings, role_name=None, personality=None, story_mode=False, story_setting=None,
                   voice_preset=None, scene_mode=None, use_structured_output=None):
    """构建pipeline"""
    from pipeline import ToyAIPipeline, PipelineConfig
    from vision.detector import create_detector
    from language.llm_client import create_llm_client
    from language.prompt_builder import PromptBuilder
    from audio.tts_engine import create_tts_engine
    from audio.player import create_audio_player
    from memory.memory_manager import MemoryManager

    role_name = role_name or settings.DEFAULT_ROLE_NAME
    personality = personality or settings.DEFAULT_PERSONALITY
    story_setting = story_setting or settings.DEFAULT_STORY_SETTING
    scene_mode = scene_mode or getattr(settings, 'PROMPT_SCENE_MODE', 'default')
    use_structured_output = use_structured_output if use_structured_output is not None else getattr(settings, 'USE_STRUCTURED_OUTPUT', False)

    config = PipelineConfig(
        role_name=role_name,
        personality=personality,
        story_mode=story_mode,
        story_setting=story_setting,
        llm_client_type=settings.LLM_CLIENT_TYPE,
        llm_model=settings.LLM_MODEL,
        use_first_sentence_only=settings.USE_FIRST_SENTENCE_ONLY,
        prompt_scene_mode=scene_mode,
        use_structured_output=use_structured_output,
        llm_generation_kwargs={
            "max_tokens": getattr(settings, 'LLM_MAX_TOKENS', 96),
            "temperature": getattr(settings, 'LLM_TEMPERATURE', 0.6),
            "top_p": getattr(settings, 'LLM_TOP_P', 0.9),
        },
    )

    detector = create_detector(
        detector_type="yolo",
        model_path=settings.DETECTOR_MODEL_PATH,
        conf_threshold=settings.DETECTOR_CONF_THRESHOLD,
        device=settings.DETECTOR_DEVICE,
    )

    llm_client = create_llm_client(
        client_type="api",
        api_key=settings.LLM_API_KEY,
        base_url=settings.LLM_BASE_URL,
        model=config.llm_model,
    )

    # 支持音色预设
    tts_kwargs = dict(
        engine_type="edge",
        rate=settings.TTS_RATE,
        volume=settings.TTS_VOLUME,
        output_dir=settings.AUDIO_OUTPUT_DIR,
    )
    if voice_preset:
        tts_kwargs["voice_preset"] = voice_preset
    elif getattr(settings, 'TTS_VOICE_PRESET', None):
        tts_kwargs["voice_preset"] = settings.TTS_VOICE_PRESET
    else:
        tts_kwargs["voice"] = settings.TTS_VOICE

    tts_engine = create_tts_engine(**tts_kwargs)
    audio_player = create_audio_player(player_type="playsound")

    memory_manager = MemoryManager(
        host=getattr(settings, "MEMORY_DB_HOST", "127.0.0.1"),
        port=getattr(settings, "MEMORY_DB_PORT", 3306),
        user=getattr(settings, "MEMORY_DB_USER", "root"),
        password=getattr(settings, "MEMORY_DB_PASSWORD", ""),
        database=getattr(settings, "MEMORY_DB_NAME", "toy_ai"),
        charset=getattr(settings, "MEMORY_DB_CHARSET", "utf8mb4"),
        connect_timeout=getattr(settings, "MEMORY_DB_CONNECT_TIMEOUT", 5),
        enabled=getattr(settings, "MEMORY_ENABLED", True),
    )
    prompt_builder = PromptBuilder(template_dir=settings.PROMPTS_DIR, memory_manager=memory_manager)

    return ToyAIPipeline(
        config=config,
        detector=detector,
        llm_client=llm_client,
        prompt_builder=prompt_builder,
        tts_engine=tts_engine,
        audio_player=audio_player,
        memory_manager=memory_manager,
    )


def run_with_camera(pipeline, scene_mode="default"):
    """摄像头实时对话模式（增强版）"""
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("❌ 无法打开摄像头，请检查设备")
        return

    print("\n✅ 摄像头已打开")
    print_help()

    from audio.tts_engine import EdgeTTSEngine
    from language.prompt_builder import PromptBuilder
    SCENES = list(PromptBuilder.ROLE_SCENES.keys())
    VOICES = list(EdgeTTSEngine.VOICE_PRESETS.keys())
    current_scene_idx = SCENES.index(scene_mode) if scene_mode in SCENES else 0
    current_voice_idx = 0

    continuous_mode = False
    last_process_time = 0
    frame_count = 0
    is_processing = False  # 防止连续模式下多次识别堆积

    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break

            frame_count += 1
            display_frame = frame.copy()
            cur_scene = SCENES[current_scene_idx]
            cur_voice = VOICES[current_voice_idx]

            cv2.putText(display_frame, f"Frame: {frame_count}", (10, 30),
                       cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)
            cv2.putText(display_frame, f"Mode: {'Continuous' if continuous_mode else 'Manual'}",
                       (10, 58), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)
            cv2.putText(display_frame, f"Scene: {cur_scene}",
                       (10, 86), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 200, 0), 2)
            cv2.putText(display_frame, f"Voice: {cur_voice}",
                       (10, 114), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 255), 2)
            cv2.putText(display_frame, "[SPC]trigger [C]cont [N]scene [V]voice [R]reset [Q]quit",
                       (10, 142), cv2.FONT_HERSHEY_SIMPLEX, 0.45, (255, 255, 0), 1)

            cv2.imshow("AI Toy Demo", display_frame)
            key = cv2.waitKey(1) & 0xFF

            if key == ord("q"):
                print("\n👋 再见！")
                break
            elif key == ord("h"):
                print_help()
            elif key == ord("c"):
                continuous_mode = not continuous_mode
                print(f"\n{'✅ 开启' if continuous_mode else '❌ 关闭'}持续对话模式")
            elif key == ord("n"):  # 切换场景
                current_scene_idx = (current_scene_idx + 1) % len(SCENES)
                new_scene = SCENES[current_scene_idx]
                pipeline.config.prompt_scene_mode = new_scene
                print(f"\n🎭 切换场景: {new_scene} - {PromptBuilder.ROLE_SCENES[new_scene]}")
            elif key == ord("v"):  # 切换音色
                current_voice_idx = (current_voice_idx + 1) % len(VOICES)
                new_voice = VOICES[current_voice_idx]
                pipeline.tts_engine.set_voice(voice_preset=new_voice)
                print(f"\n🔊 切换音色: {new_voice} ({EdgeTTSEngine.VOICE_PRESETS[new_voice]})")
            elif key == ord("s"):
                filename = f"snapshot_{datetime.now().strftime('%Y%m%d_%H%M%S')}.jpg"
                cv2.imwrite(filename, frame)
                print(f"\n📸 画面已保存: {filename}")
            elif key == ord("r"):
                pipeline.chat_history = []
                print("\n🔄 对话历史已清空")

            should_process = (key == 32) or (continuous_mode and time.time() - last_process_time > 3)

            if should_process and not is_processing:
                is_processing = True
                print(f"\n{'='*60}")
                print(f"⏰ {datetime.now().strftime('%H:%M:%S')} | 场景: {cur_scene} | 音色: {cur_voice}")
                result = pipeline.process_frame(frame, user_utterance=None, block_audio=False)

                print(f"🔍 场景: {result.visual_desc}")
                print(f"💬 回复: {result.final_text}")
                if result.structured_data:
                    print(f"😊 情感: {result.structured_data.get('emotion', 'N/A')}")
                    print(f"🤸 动作: {result.structured_data.get('action', 'N/A')}")
                if result.timings_ms:
                    t = result.timings_ms
                    print(f"⏱  耗时: 检测{t.get('detect',0):.0f}ms | LLM{t.get('llm',0):.0f}ms "
                          f"| TTS{t.get('tts',0):.0f}ms | 总计{t.get('total',0):.0f}ms")
                print("="*60)
                last_process_time = time.time()
                is_processing = False

    except KeyboardInterrupt:
        print("\n⚠️  收到中断信号")
    finally:
        cap.release()
        cv2.destroyAllWindows()
        print("\n✅ 摄像头已关闭")


def run_with_image(pipeline, image_path):
    """图像文件处理模式"""
    if not os.path.exists(image_path):
        print(f"❌ 图像不存在: {image_path}")
        return

    print(f"\n📂 加载图像: {image_path}")
    frame = cv2.imread(image_path)
    if frame is None:
        print("❌ 无法读取图像")
        return

    print("🔄 处理中...")
    result = pipeline.process_frame(frame, user_utterance=None, block_audio=True)

    print(f"\n{'='*60}")
    print("📊 处理结果")
    print("="*60)
    print(f"🔍 场景: {result.visual_desc}")
    print(f"💬 回复: {result.final_text}")
    print(f"🎵 音频: {result.audio_path}")
    if result.structured_data:
        print(f"😊 情感: {result.structured_data.get('emotion', 'N/A')}")
        print(f"🤸 动作: {result.structured_data.get('action', 'N/A')}")
    if result.timings_ms:
        t = result.timings_ms
        print(f"⏱  耗时: 检测{t.get('detect',0):.0f}ms | 描述{t.get('describe',0):.0f}ms "
              f"| LLM{t.get('llm',0):.0f}ms | TTS{t.get('tts',0):.0f}ms | 总计{t.get('total',0):.0f}ms")
    print("="*60)

    cv2.imshow("Input Image", frame)
    print("\n按任意键关闭...")
    cv2.waitKey(0)
    cv2.destroyAllWindows()


def run_character_recognition(image_path, use_vlm=False):
    """角色识别模式"""
    if not os.path.exists(image_path):
        print(f"❌ 图像不存在: {image_path}")
        return
    
    frame = cv2.imread(image_path)
    if frame is None:
        print("❌ 无法读取图像")
        return
    
    print("🔍 识别角色中...")
    
    if use_vlm:
        try:
            from vision.vlm_describer import create_vlm_describer
            vlm = create_vlm_describer(describer_type="qwen-vl")
            result = vlm.recognize_character(frame)
            
            print(f"\n{'='*60}")
            print("🎭 角色识别结果（VLM）")
            print("="*60)
            print(f"✨ 角色: {result['character_name']}")
            print(f"🎨 性格: {result['personality']}")
            print(f"📝 特征: {result.get('features', 'N/A')}")
            print(f"🎯 置信度: {result['confidence']:.2%}")
            print(f"📚 已知: {'是' if result['is_known'] else '否'}")
            print("="*60)
        except Exception as e:
            print(f"❌ VLM识别失败: {e}")
            print("💡 提示: 请确保已设置DASHSCOPE_API_KEY环境变量")
    else:
        from vision.detector import create_detector
        detector = create_detector()
        detections = detector.detect(frame)
        
        print(f"\n{'='*60}")
        print("🎭 检测结果")
        print("="*60)
        if detections:
            for i, det in enumerate(detections, 1):
                print(f"{i}. {det.class_name} ({det.confidence:.2%})")
        else:
            print("未检测到物体")
        print("="*60)
    
    cv2.imshow("Recognition", frame)
    cv2.waitKey(0)
    cv2.destroyAllWindows()


def run_voice_demo(settings):
    """音色切换演示 - 展示所有可用音色"""
    from audio.tts_engine import create_tts_engine, EdgeTTSEngine

    print(f"\n{'='*60}")
    print("🔊 音色切换演示")
    print("="*60)

    presets = EdgeTTSEngine.get_voice_presets()
    print("可用音色预设：")
    for i, (name, voice_id) in enumerate(presets.items(), 1):
        print(f"  {i}. {name:20s} -> {voice_id}")

    print("\n将依次用每种音色朗读一句话...(按 Ctrl+C 跳过)")
    test_text = "你好，我是你的玩具小伙伴！"

    tts = create_tts_engine(
        engine_type="edge",
        rate=settings.TTS_RATE,
        volume=settings.TTS_VOLUME,
        output_dir=settings.AUDIO_OUTPUT_DIR,
    )

    from audio.player import create_audio_player
    player = create_audio_player(player_type="playsound")

    for name, voice_id in presets.items():
        try:
            print(f"\n🎙  [{name}] {voice_id}")
            tts.set_voice(voice_preset=name)
            audio_path = tts.synthesize(test_text)
            player.play(audio_path, block=True)
        except KeyboardInterrupt:
            print("\n⏭  跳过")
            break
        except Exception as e:
            print(f"  ⚠️  失败: {e}")

    print(f"\n{'='*60}")
    print("✅ 音色演示完成")
    print("="*60)


def run_story_mode(pipeline):
    """故事讲述模式"""
    print(f"\n{'='*60}")
    print("📖 故事讲述模式")
    print("="*60)
    print("按 [空格] 继续故事，按 [q] 退出")
    print("="*60 + "\n")
    
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("❌ 无法打开摄像头")
        return
    
    story_parts = []
    
    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            
            cv2.imshow("Story Mode", frame)
            key = cv2.waitKey(1) & 0xFF
            
            if key == ord("q"):
                break
            elif key == 32:
                print("\n✍️  创作中...")
                result = pipeline.process_frame(frame, user_utterance=None, block_audio=False)
                story_parts.append(result.final_text)
                print(f"\n📖 第{len(story_parts)}段: {result.final_text}")
                print("-"*60)
    finally:
        cap.release()
        cv2.destroyAllWindows()
        
        if story_parts:
            print(f"\n{'='*60}")
            print("📚 完整故事")
            print("="*60)
            for i, part in enumerate(story_parts, 1):
                print(f"\n第{i}段: {part}")
            print("="*60)


async def run_async_mode(settings, role_name, personality):
    """异步高性能模式"""
    print(f"\n{'='*60}")
    print("⚡ 异步高性能模式")
    print("="*60)
    print("按 [q] 退出")
    print("="*60 + "\n")
    
    from pipeline.async_pipeline import AsyncToyAIPipeline, StreamingConfig
    from vision.detector import create_detector
    from vision.scene_describer import create_describer
    from language.llm_client import create_llm_client
    from language.prompt_builder import PromptBuilder
    from audio.tts_engine import create_tts_engine
    from audio.player import create_audio_player
    from memory.memory_manager import MemoryManager
    
    config = StreamingConfig(enable_frame_skip=True, frame_skip_interval=2.0)

    memory_manager = MemoryManager(
        host=getattr(settings, "MEMORY_DB_HOST", "127.0.0.1"),
        port=getattr(settings, "MEMORY_DB_PORT", 3306),
        user=getattr(settings, "MEMORY_DB_USER", "root"),
        password=getattr(settings, "MEMORY_DB_PASSWORD", ""),
        database=getattr(settings, "MEMORY_DB_NAME", "toy_ai"),
        charset=getattr(settings, "MEMORY_DB_CHARSET", "utf8mb4"),
        connect_timeout=getattr(settings, "MEMORY_DB_CONNECT_TIMEOUT", 5),
        enabled=getattr(settings, "MEMORY_ENABLED", True),
    )
    prompt_builder = PromptBuilder(template_dir=settings.PROMPTS_DIR, memory_manager=memory_manager)

    pipeline = AsyncToyAIPipeline(
        detector=create_detector(),
        describer=create_describer(),
        llm_client=create_llm_client(client_type="api", api_key=settings.LLM_API_KEY, model=settings.LLM_MODEL),
        tts_engine=create_tts_engine(),
        audio_player=create_audio_player(),
        prompt_builder=prompt_builder,
        role_name=role_name,
        personality=personality,
        memory_manager=memory_manager,
        scene_mode=getattr(settings, "PROMPT_SCENE_MODE", "default"),
        story_mode=False,
        story_setting=getattr(settings, "DEFAULT_STORY_SETTING", "一个温暖的儿童房间"),
        config=config,
    )
    
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("❌ 无法打开摄像头")
        return
    
    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            
            result = await pipeline.process_frame_async(frame, user_utterance=None)
            if result:
                print(f"\n💬 [{datetime.now().strftime('%H:%M:%S')}] {result['response']}")
            
            cv2.imshow("Async Mode", frame)
            if cv2.waitKey(1) & 0xFF == ord('q'):
                break
            await asyncio.sleep(0.1)
    finally:
        cap.release()
        cv2.destroyAllWindows()
        pipeline.cleanup()


def run_smart_vision_demo():
    """智能视觉模式演示 - 自适应VLM"""
    print(f"\n{'='*60}")
    print("🧠 智能视觉模式演示 - 自适应VLM")
    print("="*60)
    print("当物体检测结果太多或置信度不高时，自动调用VLM加强识别")
    print("="*60 + "\n")
    
    try:
        from pipeline.smart_pipeline import create_vision_pipeline
    except ImportError:
        print("❌ 无法导入智能视觉模块")
        print("💡 请确保已安装所有依赖")
        return
    
    # 创建管道
    print("🔧 初始化智能视觉管道...")
    try:
        pipeline = create_vision_pipeline(use_vlm=False, detector_device="cpu")
        print("✅ 管道初始化成功\n")
    except Exception as e:
        print(f"❌ 初始化失败: {e}")
        return
    
    # 打开摄像头
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("❌ 无法打开摄像头")
        return
    
    print("✅ 摄像头已打开")
    print("按 [空格] 处理当前画面")
    print("按 [v] 切换VLM模式")
    print("按 [q] 退出\n")
    
    use_vlm = False
    frame_count = 0
    
    try:
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            
            frame_count += 1
            display_frame = frame.copy()
            
            # 显示信息
            cv2.putText(display_frame, f"Frame: {frame_count}", (10, 30), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 0), 2)
            vlm_text = "VLM: ON" if use_vlm else "VLM: OFF"
            color = (0, 255, 0) if use_vlm else (0, 165, 255)
            cv2.putText(display_frame, vlm_text, (10, 60), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.7, color, 2)
            cv2.putText(display_frame, "Press [SPACE] to process", (10, 90), 
                       cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 0), 2)
            
            cv2.imshow("Smart Vision Demo", display_frame)
            key = cv2.waitKey(1) & 0xFF
            
            if key == ord("q"):
                print("\n👋 退出智能视觉模式")
                break
            elif key == ord("v"):
                use_vlm = not use_vlm
                print(f"\n{'✅ 启用' if use_vlm else '❌ 禁用'} VLM模式")
            elif key == 32:  # 空格
                print(f"\n{'='*60}")
                print(f"⏰ {datetime.now().strftime('%H:%M:%S')} - 处理中...")
                start_time = time.time()
                
                # 重新创建管道以切换VLM模式
                if use_vlm:
                    try:
                        pipeline = create_vision_pipeline(use_vlm=True, detector_device="cpu")
                    except:
                        print("⚠️  VLM初始化失败，使用YOLO模式")
                        pipeline = create_vision_pipeline(use_vlm=False, detector_device="cpu")
                else:
                    pipeline = create_vision_pipeline(use_vlm=False, detector_device="cpu")
                
                try:
                    result = pipeline.process(frame)
                    elapsed = time.time() - start_time
                    
                    stats = result['stats']
                    print(f"\n📊 检测统计:")
                    print(f"  物体数量:      {stats['total_count']}")
                    print(f"  平均置信度:    {stats['avg_confidence']:.3f}")
                    print(f"  低置信度比例:  {stats['low_conf_ratio']:.1%}")
                    print(f"  质量评分:      {stats['quality_score']:.3f}")
                    print(f"  使用VLM:       {'是' if result['used_vlm'] else '否'}")
                    print(f"  触发原因:      {result['vlm_reason']}")
                    
                    print(f"\n📝 场景描述:")
                    print(f"  {result['description']}")
                    
                    print(f"\n⚡ 性能:")
                    print(f"  处理耗时:      {elapsed:.2f}秒")
                    print("="*60)
                except Exception as e:
                    print(f"❌ 处理失败: {e}")
                    print("="*60)
    
    except KeyboardInterrupt:
        print("\n⚠️  收到中断信号")
    finally:
        cap.release()
        cv2.destroyAllWindows()
        print("\n✅ 摄像头已关闭")


def run_interactive_menu():
    """交互式菜单模式"""
    print_banner()

    while True:
        print(f"\n{'='*60}")
        print("📋 主菜单")
        print("="*60)
        print("1. 摄像头实时对话")
        print("2. 图像文件处理")
        print("3. 角色识别（VLM）")
        print("4. 故事讲述模式")
        print("5. 异步高性能模式")
        print("6. 智能视觉模式（自适应VLM）")
        print("7. 音色切换演示")
        print("8. 查看配置")
        print("9. 帮助")
        print("0. 退出")
        print("="*60)

        choice = input("\n请选择 (0-9): ").strip()

        if choice == "0":
            print("\n👋 再见！")
            break
        elif choice == "1":
            settings = load_settings()
            scenes = list(__import__('language.prompt_builder', fromlist=['PromptBuilder']).PromptBuilder.ROLE_SCENES.keys())
            print(f"\n可用场景: {', '.join(scenes)}")
            scene = input(f"选择场景 (默认 default): ").strip() or "default"
            voices = list(__import__('audio.tts_engine', fromlist=['EdgeTTSEngine']).EdgeTTSEngine.VOICE_PRESETS.keys())
            print(f"可用音色: {', '.join(voices)}")
            voice = input(f"选择音色 (默认 xiaoyi_girl): ").strip() or None
            pipeline = build_pipeline(settings, scene_mode=scene, voice_preset=voice)
            run_with_camera(pipeline, scene_mode=scene)
        elif choice == "2":
            path = input("图像路径: ").strip()
            settings = load_settings()
            pipeline = build_pipeline(settings)
            run_with_image(pipeline, path)
        elif choice == "3":
            path = input("图像路径: ").strip()
            run_character_recognition(path, use_vlm=True)
        elif choice == "4":
            settings = load_settings()
            pipeline = build_pipeline(settings, story_mode=True, use_structured_output=True)
            run_story_mode(pipeline)
        elif choice == "5":
            settings = load_settings()
            asyncio.run(run_async_mode(settings, "小玩偶", "活泼可爱"))
        elif choice == "6":
            run_smart_vision_demo()
        elif choice == "7":
            settings = load_settings()
            run_voice_demo(settings)
        elif choice == "8":
            settings = load_settings()
            print(f"\n{'='*60}")
            print("⚙️  配置信息")
            print("="*60)
            print(f"LLM模型:    {settings.LLM_MODEL}")
            print(f"检测器:     {settings.DETECTOR_MODEL_PATH}")
            print(f"TTS音色:    {settings.TTS_VOICE} (预设: {getattr(settings, 'TTS_VOICE_PRESET', 'N/A')})")
            print(f"场景模式:   {getattr(settings, 'PROMPT_SCENE_MODE', 'default')}")
            print(f"结构化输出: {getattr(settings, 'USE_STRUCTURED_OUTPUT', False)}")
            print(f"LLM参数:    max_tokens={getattr(settings, 'LLM_MAX_TOKENS', 96)} "
                  f"temperature={getattr(settings, 'LLM_TEMPERATURE', 0.6)}")
            print(f"角色:       {settings.DEFAULT_ROLE_NAME}")
            print(f"API Key:    {'✅ 已设置' if settings.LLM_API_KEY else '❌ 未设置'}")
            print("="*60)
        elif choice == "9":
            print_help()
        else:
            print("❌ 无效选择")


def main():
    """主函数"""
    parser = argparse.ArgumentParser(description="AI 玩具 Demo - 完整功能演示")
    parser.add_argument("--mode", choices=["camera", "image", "recognize", "story", "async", "smart-vision", "voice-demo", "menu"],
                       default="menu", help="运行模式")
    parser.add_argument("--input", help="输入图像路径")
    parser.add_argument("--role", help="角色名称")
    parser.add_argument("--personality", help="性格描述")
    parser.add_argument("--story-setting", help="故事背景")
    parser.add_argument("--use-vlm", action="store_true", help="使用VLM")
    parser.add_argument("--scene", default=None,
                       choices=["default", "comfort", "teaching", "story", "qa"],
                       help="提示词场景模式")
    parser.add_argument("--voice-preset", default=None,
                       choices=["xiaoyi_girl", "xiaoxiao_girl", "yunxi_boy", "yunyang_boy", "en_jenny_female", "en_guy_male"],
                       help="TTS音色预设")
    parser.add_argument("--structured-output", action="store_true", help="启用结构化JSON输出")

    args = parser.parse_args()
    settings = load_settings()

    if not settings.LLM_API_KEY:
        print("\n❌ 未设置 DASHSCOPE_API_KEY")
        print("💡 Windows: set DASHSCOPE_API_KEY=your_key")
        print("💡 Linux/Mac: export DASHSCOPE_API_KEY=your_key")
        sys.exit(1)

    if args.mode == "menu":
        run_interactive_menu()
    elif args.mode == "camera":
        print_banner()
        pipeline = build_pipeline(settings, role_name=args.role, personality=args.personality,
                                  voice_preset=args.voice_preset, scene_mode=args.scene,
                                  use_structured_output=args.structured_output)
        run_with_camera(pipeline, scene_mode=args.scene or "default")
    elif args.mode == "image":
        if not args.input:
            print("❌ 需要 --input 参数")
            sys.exit(1)
        print_banner()
        pipeline = build_pipeline(settings, role_name=args.role, personality=args.personality,
                                  voice_preset=args.voice_preset, scene_mode=args.scene,
                                  use_structured_output=args.structured_output)
        run_with_image(pipeline, args.input)
    elif args.mode == "recognize":
        if not args.input:
            print("❌ 需要 --input 参数")
            sys.exit(1)
        print_banner()
        run_character_recognition(args.input, use_vlm=args.use_vlm)
    elif args.mode == "story":
        print_banner()
        pipeline = build_pipeline(settings, role_name=args.role, personality=args.personality,
                                  story_mode=True, story_setting=args.story_setting,
                                  voice_preset=args.voice_preset,
                                  use_structured_output=args.structured_output)
        run_story_mode(pipeline)
    elif args.mode == "async":
        print_banner()
        asyncio.run(run_async_mode(settings, args.role or "小玩偶", args.personality or "活泼可爱"))
    elif args.mode == "smart-vision":
        print_banner()
        run_smart_vision_demo()
    elif args.mode == "voice-demo":
        print_banner()
        run_voice_demo(settings)

    print("\n✅ 程序结束")


if __name__ == "__main__":
    main()
