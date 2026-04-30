import os
import sys


# 确保可以从 src 目录导入业务代码
ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "src"))
if ROOT_DIR not in sys.path:
    sys.path.insert(0, ROOT_DIR)

from audio.tts_engine import BaseTTSEngine, EdgeTTSEngine  # noqa: E402
from audio.player import BaseAudioPlayer  # noqa: E402


class DummyTTSEngine(BaseTTSEngine):
    """本地假的 TTS 实现，用于单元测试，不依赖 edge-tts。"""

    def __init__(self, output_dir: str):
        self.output_dir = output_dir
        self.last_text = None
        os.makedirs(self.output_dir, exist_ok=True)

    def synthesize(self, text: str, output_path: str | None = None) -> str:
        if not text:
            raise ValueError("text 不能为空")
        self.last_text = text

        path = output_path or os.path.join(self.output_dir, "dummy.mp3")
        path = os.path.abspath(path)
        with open(path, "wb") as f:
            f.write(b"")
        return path


class DummyPlayer(BaseAudioPlayer):
    """假的播放器，只记录参数，不真正播放。"""

    def __init__(self):
        self.play_calls: list[tuple[str, bool]] = []

    def play(self, audio_path: str, block: bool = True) -> None:
        self.play_calls.append((audio_path, block))


def test_dummy_tts_engine_writes_file(tmp_path):
    engine = DummyTTSEngine(output_dir=str(tmp_path))
    text = "测试语音内容"
    audio_path = engine.synthesize(text)

    assert engine.last_text == text
    assert os.path.exists(audio_path)


def test_edge_tts_engine_default_config(tmp_path):
    """EdgeTTSEngine 的初始化不应抛异常，且应使用默认参数。"""
    engine = EdgeTTSEngine(output_dir=str(tmp_path))
    assert engine.voice.startswith("zh-CN")
    assert engine.output_dir == os.path.abspath(str(tmp_path))


def test_dummy_player_records_calls():
    player = DummyPlayer()
    player.play("a.mp3", block=True)
    player.play("b.mp3", block=False)

    assert player.play_calls == [("a.mp3", True), ("b.mp3", False)]

