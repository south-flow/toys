import os
import sys

import numpy as np


# 确保可以从 src 目录导入业务代码
ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "src"))
if ROOT_DIR not in sys.path:
    sys.path.insert(0, ROOT_DIR)

from pipeline import ToyAIPipeline  # noqa: E402
from vision.detector import BaseDetector, DetectionResult  # noqa: E402
from vision.scene_describer import BaseSceneDescriber  # noqa: E402
from language.llm_client import BaseLLMClient  # noqa: E402
from audio.tts_engine import BaseTTSEngine  # noqa: E402
from audio.player import BaseAudioPlayer  # noqa: E402


class DummyDetector(BaseDetector):
    """返回一个固定检测结果，避免依赖 YOLO 模型。"""

    def detect(self, image: np.ndarray):
        h, w = image.shape[:2]
        # 在画面中央给一个虚拟目标
        bbox = (w // 4, h // 4, w // 2, h // 2)
        return [DetectionResult("测试玩具", 0.9, bbox)]


class DummyDescriber(BaseSceneDescriber):
    def describe(self, detections):
        names = [d.class_name for d in detections]
        return f"测试场景中有：{', '.join(names)}。"


class DummyLLMClient(BaseLLMClient):
    def generate(self, prompt: str, **kwargs) -> str:
        # 返回两句中文，方便测试“只取第一句”的逻辑
        return "你好。我是测试玩偶。"


class DummyTTSEngine(BaseTTSEngine):
    def __init__(self):
        self.last_text = None
        self.output_dir = os.path.join(os.path.dirname(__file__), "tmp_audio")
        os.makedirs(self.output_dir, exist_ok=True)

    def synthesize(self, text: str, output_path: str | None = None) -> str:
        self.last_text = text
        path = output_path or os.path.join(self.output_dir, "test_audio.mp3")
        path = os.path.abspath(path)
        # 创建一个空文件占位，模拟 TTS 输出
        with open(path, "wb") as f:
            f.write(b"")
        return path


class DummyAudioPlayer(BaseAudioPlayer):
    def __init__(self):
        self.last_path = None
        self.last_block = None

    def play(self, audio_path: str, block: bool = True) -> None:
        # 只记录参数，不做真正播放
        self.last_path = audio_path
        self.last_block = block


def test_pipeline_process_frame_basic():
    """验证 ToyAIPipeline 能在完全假的依赖下跑通一帧。"""
    detector = DummyDetector()
    describer = DummyDescriber()
    llm = DummyLLMClient()
    tts = DummyTTSEngine()
    player = DummyAudioPlayer()

    pipeline = ToyAIPipeline(
        role_name="测试玩偶",
        personality="活泼、爱聊天",
        story_mode=False,
        detector=detector,
        describer=describer,
        llm_client=llm,
        tts_engine=tts,
        audio_player=player,
    )

    frame = np.zeros((480, 640, 3), dtype=np.uint8)
    result = pipeline.process_frame(frame, user_utterance="你好", block_audio=False)

    # 检测结果与场景描述
    assert len(result.detections) == 1
    assert "测试场景中有" in result.visual_desc

    # LLM 与文本后处理：只保留第一句
    assert result.raw_response == "你好。我是测试玩偶。"
    assert result.final_text == "你好。"

    # TTS 与播放器被正确调用
    assert tts.last_text == result.final_text
    assert player.last_path == result.audio_path
    assert player.last_block is False
    assert os.path.exists(result.audio_path)

