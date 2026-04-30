"""
文本转语音（TTS）模块

设计思路：
- 提供抽象基类，方便以后切换到不同 TTS 服务（如 Qwen / Azure / 本地 TTS）。
- 当前默认实现使用 edge-tts（微软 Edge 在线 TTS，中文音质较好，Windows 友好）。

使用前请安装依赖：
    pip install edge-tts
"""

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import Optional, Dict
import asyncio
import os
import hashlib
import shutil
from datetime import datetime


class BaseTTSEngine(ABC):
    """TTS 抽象基类"""

    @abstractmethod
    def synthesize(self, text: str, output_path: Optional[str] = None) -> str:
        """
        将文本合成为语音文件

        :param text: 要朗读的文本（要求为已处理好的中文/英文等）
        :param output_path: 输出文件路径（如 mp3）。如果为 None，则自动在默认目录生成。
        :return: 实际保存的音频文件绝对路径
        """
        raise NotImplementedError


class EdgeTTSEngine(BaseTTSEngine):
    """
    基于 edge-tts 的 TTS 实现。

    优点：
    - 语音自然，支持多种中文/英文角色
    - 不需要额外的云账户（使用微软公共接口）

    注意：
    - 需要提前安装 edge-tts：pip install edge-tts
    """

    # 常用中文/英文音色预设，键为业务可读名称
    VOICE_PRESETS: Dict[str, str] = {
        "xiaoyi_girl": "zh-CN-XiaoyiNeural",
        "xiaoxiao_girl": "zh-CN-XiaoxiaoNeural",
        "yunxi_boy": "zh-CN-YunxiNeural",
        "yunyang_boy": "zh-CN-YunyangNeural",
        "en_jenny_female": "en-US-JennyNeural",
        "en_guy_male": "en-US-GuyNeural",
    }

    def __init__(
        self,
        voice: Optional[str] = None,
        voice_preset: str = "xiaoyi_girl",
        rate: str = "+0%",
        volume: str = "+0%",
        output_dir: str = "outputs/audio",
    ):
        self.voice = self._resolve_voice(voice=voice, voice_preset=voice_preset)
        self.rate = rate
        self.volume = volume
        self.voice_preset = voice_preset
        self.output_dir = output_dir
        os.makedirs(self.output_dir, exist_ok=True)
        self.output_dir = os.path.abspath(self.output_dir)
        self._cache: Dict[str, str] = {}

    @classmethod
    def get_voice_presets(cls) -> Dict[str, str]:
        """返回可用音色预设（preset_name -> edge voice id）"""
        return dict(cls.VOICE_PRESETS)

    def set_voice(self, voice: Optional[str] = None, voice_preset: Optional[str] = None) -> None:
        """
        动态切换音色。
        - voice: 直接传 edge voice id
        - voice_preset: 传预设名（如 xiaoxiao_girl）
        """
        if voice_preset:
            self.voice_preset = voice_preset
        self.voice = self._resolve_voice(voice=voice, voice_preset=voice_preset or self.voice_preset)

    def _resolve_voice(self, voice: Optional[str], voice_preset: Optional[str]) -> str:
        if voice:
            return voice
        if voice_preset:
            if voice_preset not in self.VOICE_PRESETS:
                supported = ", ".join(sorted(self.VOICE_PRESETS.keys()))
                raise ValueError(f"不支持的 voice_preset: {voice_preset}。可选: {supported}")
            return self.VOICE_PRESETS[voice_preset]
        return self.VOICE_PRESETS["xiaoyi_girl"]

    async def _synthesize_async(self, text: str, output_path: str) -> None:
        import edge_tts

        try:
            communicate = edge_tts.Communicate(
                text=text,
                voice=self.voice,
                rate=self.rate,
                volume=self.volume,
            )
            await communicate.save(output_path)
        except edge_tts.exceptions.NoAudioReceived as e:
            supported = ", ".join(sorted(self.VOICE_PRESETS.keys()))
            raise RuntimeError(
                f"TTS 合成失败：音色 '{self.voice}' 可能不被支持。\n"
                f"支持的预设: {supported}\n"
                f"原始错误: {e}"
            ) from e

    def _ensure_output_path(self, output_path: Optional[str]) -> str:
        if output_path:
            return os.path.abspath(output_path)
        filename = datetime.now().strftime("%Y%m%d-%H%M%S-%f") + ".mp3"
        return os.path.abspath(os.path.join(self.output_dir, filename))

    def _build_cache_key(self, text: str) -> str:
        raw = f"{self.voice}|{self.rate}|{self.volume}|{text}".encode("utf-8")
        return hashlib.sha256(raw).hexdigest()

    def synthesize(
        self,
        text: str,
        output_path: Optional[str] = None,
        voice: Optional[str] = None,
        voice_preset: Optional[str] = None,
    ) -> str:
        if not text or not text.strip():
            raise ValueError("TTS 文本不能为空")

        # 允许单次合成临时指定音色
        if voice is not None or voice_preset is not None:
            self.set_voice(voice=voice, voice_preset=voice_preset)

        real_path = self._ensure_output_path(output_path)
        cache_key = self._build_cache_key(text)

        cached_path = self._cache.get(cache_key)
        if cached_path and os.path.exists(cached_path):
            if os.path.abspath(cached_path) != os.path.abspath(real_path):
                shutil.copyfile(cached_path, real_path)
            return real_path

        try:
            loop = asyncio.get_event_loop()
            if loop.is_running():
                new_loop = asyncio.new_event_loop()
                try:
                    new_loop.run_until_complete(self._synthesize_async(text, real_path))
                finally:
                    new_loop.close()
            else:
                loop.run_until_complete(self._synthesize_async(text, real_path))
        except RuntimeError:
            asyncio.run(self._synthesize_async(text, real_path))

        self._cache[cache_key] = real_path
        return real_path


def create_tts_engine(engine_type: str = "edge", **kwargs) -> BaseTTSEngine:
    """
    简单工厂函数，创建 TTS 引擎实例。

    :param engine_type: 当前支持 "edge" 一种类型，后续可扩展。
    :param kwargs: 传递给具体引擎的参数（如 voice、voice_preset、rate 等）
    """
    if engine_type == "edge":
        return EdgeTTSEngine(**kwargs)
    else:
        raise ValueError(f"不支持的 TTS 引擎类型: {engine_type}")
