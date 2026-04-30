"""
语音识别（ASR）模块 - 实现语音输入

支持的引擎：
1. FunASR（阿里达摩院）- 本地推理，低延迟
2. Whisper（OpenAI）- 高精度，支持本地和API
3. Azure Speech - 云端服务，实时流式识别

设计目标：
- 实时语音识别，支持持续对话
- VAD（语音活动检测）自动断句
- 降噪和回声消除
"""

from abc import ABC, abstractmethod
from typing import Optional, Callable, Generator
import numpy as np
import queue
import threading


class BaseASREngine(ABC):
    """语音识别引擎抽象基类"""

    @abstractmethod
    def recognize(self, audio_data: np.ndarray, sample_rate: int = 16000) -> str:
        """
        识别音频片段
        :param audio_data: 音频数据（numpy array，单声道）
        :param sample_rate: 采样率
        :return: 识别文本
        """
        pass

    @abstractmethod
    def start_streaming(self, callback: Callable[[str], None]):
        """
        启动流式识别
        :param callback: 识别结果回调函数
        """
        pass

    @abstractmethod
    def stop_streaming(self):
        """停止流式识别"""
        pass


class FunASREngine(BaseASREngine):
    """
    基于FunASR的本地语音识别引擎
    
    优点：
    - 完全本地运行，无需联网
    - 低延迟，适合实时对话
    - 支持中英文混合识别
    
    安装：
    pip install funasr modelscope
    """

    def __init__(self, model_name: str = "paraformer-zh", device: str = "cpu", use_vad: bool = True):
        """
        初始化FunASR引擎
        :param model_name: 模型名称
        :param device: 运行设备
        :param use_vad: 是否使用VAD（语音活动检测）
        """
        try:
            from funasr import AutoModel
        except ImportError:
            raise ImportError("请安装 funasr: pip install funasr modelscope")

        # 加载ASR模型
        self.asr_model = AutoModel(
            model=model_name,
            device=device,
            disable_pbar=True,
            disable_log=True,
        )

        # 加载VAD模型（用于断句）
        self.vad_model = None
        if use_vad:
            try:
                self.vad_model = AutoModel(
                    model="fsmn-vad",
                    device=device,
                    disable_pbar=True,
                    disable_log=True,
                )
            except Exception as e:
                print(f"VAD模型加载失败: {e}")

        self.is_streaming = False
        self.stream_thread = None

    def recognize(self, audio_data: np.ndarray, sample_rate: int = 16000) -> str:
        """识别音频片段"""
        # FunASR需要音频数据为float32格式
        if audio_data.dtype != np.float32:
            audio_data = audio_data.astype(np.float32) / 32768.0

        result = self.asr_model.generate(
            input=audio_data,
            batch_size=1,
        )

        if result and len(result) > 0:
            return result[0]["text"]
        return ""

    def start_streaming(self, callback: Callable[[str], None]):
        """启动流式识别"""
        if self.is_streaming:
            return

        self.is_streaming = True
        self.stream_thread = threading.Thread(
            target=self._streaming_worker,
            args=(callback,),
            daemon=True
        )
        self.stream_thread.start()

    def stop_streaming(self):
        """停止流式识别"""
        self.is_streaming = False
        if self.stream_thread:
            self.stream_thread.join(timeout=2)

    def _streaming_worker(self, callback: Callable[[str], None]):
        """流式识别工作线程"""
        import pyaudio

        # 音频参数
        CHUNK = 1024
        FORMAT = pyaudio.paInt16
        CHANNELS = 1
        RATE = 16000

        p = pyaudio.PyAudio()
        stream = p.open(
            format=FORMAT,
            channels=CHANNELS,
            rate=RATE,
            input=True,
            frames_per_buffer=CHUNK
        )

        print("开始监听语音输入...")
        audio_buffer = []

        try:
            while self.is_streaming:
                # 读取音频数据
                data = stream.read(CHUNK, exception_on_overflow=False)
                audio_chunk = np.frombuffer(data, dtype=np.int16)
                audio_buffer.append(audio_chunk)

                # 每累积1秒音频进行一次识别
                if len(audio_buffer) >= RATE // CHUNK:
                    audio_data = np.concatenate(audio_buffer)

                    # VAD检测是否有语音
                    if self.vad_model:
                        vad_result = self.vad_model.generate(
                            input=audio_data.astype(np.float32) / 32768.0
                        )
                        if not vad_result or not vad_result[0].get("value"):
                            audio_buffer = []
                            continue

                    # 识别
                    text = self.recognize(audio_data, RATE)
                    if text.strip():
                        callback(text)

                    audio_buffer = []

        except Exception as e:
            print(f"流式识别错误: {e}")
        finally:
            stream.stop_stream()
            stream.close()
            p.terminate()


class WhisperEngine(BaseASREngine):
    """
    基于OpenAI Whisper的语音识别引擎
    
    支持本地模型和API两种模式
    """

    def __init__(self, mode: str = "local", model_size: str = "base", api_key: Optional[str] = None):
        """
        初始化Whisper引擎
        :param mode: "local" 或 "api"
        :param model_size: 本地模型大小（tiny/base/small/medium/large）
        :param api_key: OpenAI API密钥（API模式需要）
        """
        self.mode = mode
        self.is_streaming = False

        if mode == "local":
            try:
                import whisper
            except ImportError:
                raise ImportError("请安装 whisper: pip install openai-whisper")
            self.model = whisper.load_model(model_size)
        elif mode == "api":
            if not api_key:
                import os
                api_key = os.getenv("OPENAI_API_KEY")
            if not api_key:
                raise ValueError("API模式需要提供api_key或设置OPENAI_API_KEY环境变量")
            self.api_key = api_key
        else:
            raise ValueError(f"不支持的模式: {mode}")

    def recognize(self, audio_data: np.ndarray, sample_rate: int = 16000) -> str:
        """识别音频片段"""
        if self.mode == "local":
            import whisper
            # Whisper需要float32格式，范围[-1, 1]
            if audio_data.dtype == np.int16:
                audio_data = audio_data.astype(np.float32) / 32768.0

            result = self.model.transcribe(
                audio_data,
                language="zh",
                fp16=False,
            )
            return result["text"]

        elif self.mode == "api":
            # 使用OpenAI API
            import tempfile
            import os
            from openai import OpenAI

            client = OpenAI(api_key=self.api_key)

            # 保存为临时文件
            with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
                import wave
                with wave.open(f.name, 'wb') as wf:
                    wf.setnchannels(1)
                    wf.setsampwidth(2)
                    wf.setframerate(sample_rate)
                    wf.writeframes(audio_data.tobytes())

                temp_path = f.name

            try:
                with open(temp_path, "rb") as audio_file:
                    transcript = client.audio.transcriptions.create(
                        model="whisper-1",
                        file=audio_file,
                        language="zh"
                    )
                return transcript.text
            finally:
                os.unlink(temp_path)

    def start_streaming(self, callback: Callable[[str], None]):
        """启动流式识别"""
        if self.is_streaming:
            return

        self.is_streaming = True
        self.stream_thread = threading.Thread(
            target=self._streaming_worker,
            args=(callback,),
            daemon=True
        )
        self.stream_thread.start()

    def stop_streaming(self):
        """停止流式识别"""
        self.is_streaming = False

    def _streaming_worker(self, callback: Callable[[str], None]):
        """流式识别工作线程"""
        import pyaudio

        CHUNK = 1024
        FORMAT = pyaudio.paInt16
        CHANNELS = 1
        RATE = 16000

        p = pyaudio.PyAudio()
        stream = p.open(
            format=FORMAT,
            channels=CHANNELS,
            rate=RATE,
            input=True,
            frames_per_buffer=CHUNK
        )

        print("开始监听语音输入...")
        audio_buffer = []

        try:
            while self.is_streaming:
                data = stream.read(CHUNK, exception_on_overflow=False)
                audio_chunk = np.frombuffer(data, dtype=np.int16)
                audio_buffer.append(audio_chunk)

                # 每2秒识别一次
                if len(audio_buffer) >= (RATE // CHUNK) * 2:
                    audio_data = np.concatenate(audio_buffer)

                    # 简单的能量检测（判断是否有声音）
                    energy = np.abs(audio_data).mean()
                    if energy > 100:  # 阈值可调
                        text = self.recognize(audio_data, RATE)
                        if text.strip():
                            callback(text)

                    audio_buffer = []

        except Exception as e:
            print(f"流式识别错误: {e}")
        finally:
            stream.stop_stream()
            stream.close()
            p.terminate()


class VADProcessor:
    """
    语音活动检测（Voice Activity Detection）处理器
    
    用于：
    - 检测语音开始和结束
    - 自动断句
    - 过滤静音片段
    """

    def __init__(self, threshold: float = 0.5, min_speech_duration: float = 0.3):
        """
        :param threshold: 语音检测阈值（0-1）
        :param min_speech_duration: 最小语音持续时间（秒）
        """
        try:
            import webrtcvad
        except ImportError:
            raise ImportError("请安装 webrtcvad: pip install webrtcvad")

        self.vad = webrtcvad.Vad(int(threshold * 3))  # 0-3的整数
        self.min_speech_duration = min_speech_duration

    def is_speech(self, audio_chunk: bytes, sample_rate: int = 16000) -> bool:
        """
        判断音频片段是否包含语音
        :param audio_chunk: 音频数据（bytes，16bit PCM）
        :param sample_rate: 采样率（8000/16000/32000/48000）
        :return: True表示有语音
        """
        # WebRTC VAD要求音频长度为10/20/30ms
        return self.vad.is_speech(audio_chunk, sample_rate)

    def segment_audio(self, audio_data: np.ndarray, sample_rate: int = 16000) -> Generator:
        """
        将音频分割为语音片段
        :param audio_data: 音频数据（int16）
        :param sample_rate: 采样率
        :yield: 语音片段
        """
        frame_duration = 30  # ms
        frame_size = int(sample_rate * frame_duration / 1000)

        is_speaking = False
        speech_buffer = []

        for i in range(0, len(audio_data), frame_size):
            frame = audio_data[i:i + frame_size]
            if len(frame) < frame_size:
                break

            frame_bytes = frame.tobytes()

            if self.is_speech(frame_bytes, sample_rate):
                is_speaking = True
                speech_buffer.append(frame)
            else:
                if is_speaking and len(speech_buffer) > 0:
                    # 语音结束，输出片段
                    speech_segment = np.concatenate(speech_buffer)
                    duration = len(speech_segment) / sample_rate
                    if duration >= self.min_speech_duration:
                        yield speech_segment
                    speech_buffer = []
                    is_speaking = False

        # 处理剩余片段
        if speech_buffer:
            speech_segment = np.concatenate(speech_buffer)
            duration = len(speech_segment) / sample_rate
            if duration >= self.min_speech_duration:
                yield speech_segment


def create_asr_engine(engine_type: str = "funasr", **kwargs) -> BaseASREngine:
    """
    创建ASR引擎实例
    :param engine_type: "funasr" / "whisper"
    :param kwargs: 传递给具体引擎的参数
    """
    if engine_type == "funasr":
        return FunASREngine(**kwargs)
    elif engine_type == "whisper":
        return WhisperEngine(**kwargs)
    else:
        raise ValueError(f"不支持的ASR引擎: {engine_type}")
