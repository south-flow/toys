"""
音频播放模块

职责：
- 接收一个音频文件路径（通常来自 TTS 引擎生成的 mp3）
- 在前台或后台播放音频

当前实现：
- 使用 playsound 进行简单播放（跨平台、依赖少）

使用前请安装依赖：
    pip install playsound
"""

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import Optional
import os
import threading


class BaseAudioPlayer(ABC):
    """音频播放器抽象基类"""

    @abstractmethod
    def play(self, audio_path: str, block: bool = True) -> None:
        """
        播放指定音频文件

        :param audio_path: 音频文件路径（mp3/wav 等）
        :param block: 是否阻塞直到播放结束
        """
        raise NotImplementedError


class PlaysoundPlayer(BaseAudioPlayer):
    """
    基于 playsound 的简单播放器。

    特点：
    - 接口极简，适合 demo / 玩具项目
    - 支持 mp3/wav 等常见格式，底层依赖系统播放器
    """

    def __init__(self):
        # 提前检查依赖是否存在，给出更友好的报错
        try:
            import playsound  # noqa: F401
        except ImportError as e:
            raise ImportError("请先安装 playsound：pip install playsound") from e

    def _play_blocking(self, audio_path: str) -> None:
        from playsound import playsound

        playsound(audio_path)

    def play(self, audio_path: str, block: bool = True) -> None:
        if not audio_path:
            raise ValueError("audio_path 不能为空")
        if not os.path.exists(audio_path):
            raise FileNotFoundError(f"音频文件不存在: {audio_path}")

        if block:
            self._play_blocking(audio_path)
        else:
            # 后台播放：启动一个守护线程，不阻塞主线程
            t = threading.Thread(target=self._play_blocking, args=(audio_path,))
            t.daemon = True
            t.start()


def create_audio_player(player_type: str = "playsound", **kwargs) -> BaseAudioPlayer:
    """
    简单工厂函数，创建音频播放器实例。

    :param player_type: 当前支持 "playsound"
    :param kwargs: 预留扩展用
    """
    if player_type == "playsound":
        return PlaysoundPlayer(**kwargs)
    else:
        raise ValueError(f"不支持的播放器类型: {player_type}")

