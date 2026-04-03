"""
主业务流水线（pipeline）模块

职责：把视觉、语言和语音三个子系统串联起来，让玩具变成"会看、会想、会说"的角色。
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import List, Optional, Dict, Any
import time
import threading
from queue import Queue
import uuid

import numpy as np

from vision.detector import create_detector, BaseDetector, DetectionResult
from vision.scene_describer import create_describer, BaseSceneDescriber
from language.prompt_builder import PromptBuilder
from language.llm_client import create_llm_client, BaseLLMClient
from language.response_parser import clean_response, extract_first_sentence, parse_structured_response
from audio.tts_engine import create_tts_engine, BaseTTSEngine
from audio.player import create_audio_player, BaseAudioPlayer
from memory.memory_manager import MemoryManager


@dataclass
class PipelineConfig:
    """玩具角色相关的高层配置"""

    role_name: str = "小玩偶"
    personality: str = "温柔、耐心、喜欢和小朋友聊天"
    story_mode: bool = False
    story_setting: str = "一个温暖的儿童房间"

    # LLM 相关
    llm_client_type: str = "api"
    llm_model: str = "qwen-plus"

    # 视觉相关
    detector_type: str = "yolo"
    describer_type: str = "template"

    # 音频相关
    tts_type: str = "edge"
    audio_player_type: str = "playsound"

    # 其它
    use_first_sentence_only: bool = True
    prompt_scene_mode: str = "default"   # default / comfort / teaching / story / qa
    use_structured_output: bool = False   # 是否要求 LLM 输出 JSON
    llm_generation_kwargs: Optional[Dict[str, Any]] = None


@dataclass
class PipelineResult:
    """每一帧处理后的中间结果（便于调试或 UI 展示）"""

    detections: List[DetectionResult]
    visual_desc: str
    prompt: str
    raw_response: str
    final_text: str
    audio_path: Optional[str] = None
    structured_data: Optional[Dict[str, Any]] = None
    timings_ms: Optional[Dict[str, float]] = None


class ToyAIPipeline:
    """
    将视觉 + LLM + TTS + 播放器串起来的高层封装。
    """

    def __init__(
        self,
        role_name: str = "小玩偶",
        personality: str = "温柔、耐心、喜欢和小朋友聊天",
        story_mode: bool = False,
        config: Optional[PipelineConfig] = None,
        detector: Optional[BaseDetector] = None,
        describer: Optional[BaseSceneDescriber] = None,
        prompt_builder: Optional[PromptBuilder] = None,
        llm_client: Optional[BaseLLMClient] = None,
        tts_engine: Optional[BaseTTSEngine] = None,
        audio_player: Optional[BaseAudioPlayer] = None,
        memory_manager: Optional[MemoryManager] = None,
        session_id: Optional[str] = None,
    ):
        self.config = config or PipelineConfig(
            role_name=role_name,
            personality=personality,
            story_mode=story_mode,
        )

        self.detector: BaseDetector = detector or create_detector(
            detector_type=self.config.detector_type
        )
        self.describer: BaseSceneDescriber = describer or create_describer(
            describer_type=self.config.describer_type
        )
        self.prompt_builder: PromptBuilder = prompt_builder or PromptBuilder()
        self.llm_client: BaseLLMClient = llm_client or create_llm_client(
            client_type=self.config.llm_client_type,
            model=self.config.llm_model,
        )
        self.tts_engine: BaseTTSEngine = tts_engine or create_tts_engine(
            engine_type=self.config.tts_type
        )
        self.audio_player: BaseAudioPlayer = audio_player or create_audio_player(
            player_type=self.config.audio_player_type
        )

        self.memory_manager = memory_manager
        self.session_id = session_id or str(uuid.uuid4())
        if self.memory_manager and self.memory_manager.available:
            self.memory_manager.ensure_session(
                session_id=self.session_id,
                role_name=self.config.role_name,
                personality=self.config.personality,
                story_mode=self.config.story_mode,
                scene_mode=self.config.prompt_scene_mode,
            )

        # 后台 TTS 队列（异步合成，不阻塞摄像头循环）
        # maxsize=1 确保队列中最多保留1条待播放消息，旧的会被丢弃，避免堆积
        self._tts_queue: Queue = Queue(maxsize=1)
        self._tts_stop = False
        self._tts_busy = False  # 标记当前是否正在合成/播放
        self._tts_thread = threading.Thread(target=self._tts_worker, daemon=True)
        self._tts_thread.start()

        self.chat_history: List[str] = []
        self.story_so_far: str = ""

    def process_frame(
        self,
        frame_bgr: np.ndarray,
        user_utterance: Optional[str] = None,
        block_audio: bool = True,
        synthesize_audio: bool = True,
        play_audio: bool = True,
        llm_kwargs: Optional[Dict[str, Any]] = None,
    ) -> PipelineResult:
        """处理单帧图像并让玩具"说一句话"。"""
        t0 = time.perf_counter()
        timings_ms: Dict[str, float] = {}

        s = time.perf_counter()
        detections = self.detector.detect(frame_bgr)
        timings_ms["detect"] = (time.perf_counter() - s) * 1000

        s = time.perf_counter()
        visual_desc = self.describer.describe(detections)
        timings_ms["describe"] = (time.perf_counter() - s) * 1000

        s = time.perf_counter()
        if self.config.story_mode:
            prompt = self._build_story_prompt(visual_desc)
        else:
            prompt = self._build_role_prompt(visual_desc, user_utterance)
        timings_ms["prompt"] = (time.perf_counter() - s) * 1000

        s = time.perf_counter()
        merged_llm_kwargs: Dict[str, Any] = {}
        if self.config.llm_generation_kwargs:
            merged_llm_kwargs.update(self.config.llm_generation_kwargs)
        if llm_kwargs:
            merged_llm_kwargs.update(llm_kwargs)
        raw_response = self.llm_client.generate(prompt, **merged_llm_kwargs)
        timings_ms["llm"] = (time.perf_counter() - s) * 1000

        s = time.perf_counter()
        structured_data: Optional[Dict[str, Any]] = None
        model_text = raw_response
        if self.config.use_structured_output:
            structured_data = parse_structured_response(raw_response)
            model_text = str(structured_data.get("reply", "")).strip() or raw_response

        cleaned = clean_response(model_text)
        final_text = extract_first_sentence(cleaned) if self.config.use_first_sentence_only else cleaned
        timings_ms["postprocess"] = (time.perf_counter() - s) * 1000

        audio_path: Optional[str] = None
        if synthesize_audio:
            s = time.perf_counter()
            if not block_audio:
                if not self._tts_busy:
                    # 清空旧的待处理消息，只保留最新的
                    while not self._tts_queue.empty():
                        try:
                            self._tts_queue.get_nowait()
                        except Exception:
                            break
                    try:
                        self._tts_queue.put_nowait((final_text, play_audio))
                    except Exception:
                        pass
                # 若当前仍在播放，则直接丢弃本次响应，避免堆积
                timings_ms["tts"] = (time.perf_counter() - s) * 1000
            else:
                audio_path = self.tts_engine.synthesize(final_text)
                timings_ms["tts"] = (time.perf_counter() - s) * 1000
                if play_audio:
                    s = time.perf_counter()
                    self.audio_player.play(audio_path, block=block_audio)
                    timings_ms["play"] = (time.perf_counter() - s) * 1000
        else:
            timings_ms["tts"] = 0.0

        self._update_history(user_utterance, final_text)
        self._persist_memory(
            user_utterance=user_utterance,
            visual_desc=visual_desc,
            prompt=prompt,
            final_text=final_text,
            structured_data=structured_data,
        )
        timings_ms["total"] = (time.perf_counter() - t0) * 1000

        return PipelineResult(
            detections=detections,
            visual_desc=visual_desc,
            prompt=prompt,
            raw_response=raw_response,
            final_text=final_text,
            audio_path=audio_path,
            structured_data=structured_data,
            timings_ms=timings_ms,
        )

    def _build_role_prompt(self, visual_desc: str, user_utterance: Optional[str]) -> str:
        history: List[str] = list(self.chat_history)
        if user_utterance:
            history.append(f"用户：{user_utterance}")
        return self.prompt_builder.build_role_prompt(
            role_name=self.config.role_name,
            personality=self.config.personality,
            visual_desc=visual_desc,
            history=history,
            scene_mode=self.config.prompt_scene_mode,
            output_json=self.config.use_structured_output,
            session_id=self.session_id,
        )

    def _build_story_prompt(self, visual_desc: str) -> str:
        return self.prompt_builder.build_story_prompt(
            protagonist=self.config.role_name,
            setting=self.config.story_setting,
            visual_desc=visual_desc,
            story_so_far=self.story_so_far or None,
            output_json=self.config.use_structured_output,
            session_id=self.session_id,
        )

    def _update_history(self, user_utterance: Optional[str], toy_reply: str) -> None:
        if self.config.story_mode:
            self.story_so_far = (self.story_so_far + "\n" + toy_reply).strip() if self.story_so_far else toy_reply
        else:
            if user_utterance:
                self.chat_history.append(f"用户：{user_utterance}")
            self.chat_history.append(f"{self.config.role_name}：{toy_reply}")
            max_turns = 10
            if len(self.chat_history) > max_turns * 2:
                self.chat_history = self.chat_history[-max_turns * 2:]

    def _persist_memory(
        self,
        user_utterance: Optional[str],
        visual_desc: str,
        prompt: str,
        final_text: str,
        structured_data: Optional[Dict[str, Any]],
    ) -> None:
        if not self.memory_manager or not self.memory_manager.available:
            return
        try:
            if user_utterance:
                self.memory_manager.add_turn(
                    session_id=self.session_id,
                    turn_role="user",
                    content_text=user_utterance,
                    visual_desc=visual_desc,
                )

            assistant_turn_id = self.memory_manager.add_turn(
                session_id=self.session_id,
                turn_role="assistant",
                content_text=final_text,
                visual_desc=visual_desc,
                prompt_snapshot_user=prompt,
                content_json=structured_data,
            )
            self.memory_manager.save_prompt_memory(self.session_id, prompt, source_turn_id=assistant_turn_id)
            self.memory_manager.extract_and_store_memories(
                session_id=self.session_id,
                user_text=user_utterance,
                assistant_text=final_text,
                source_turn_id=assistant_turn_id,
            )
            self.memory_manager.touch_session(self.session_id)
        except Exception as e:
            print(f"[Memory] 持久化失败: {e}")

    def _tts_worker(self) -> None:
        """后台线程：异步处理 TTS 合成和播放（串行，防止对话重叠）"""
        while not self._tts_stop:
            try:
                text, play_audio = self._tts_queue.get(timeout=0.5)
                self._tts_busy = True
                try:
                    audio_path = self.tts_engine.synthesize(text)
                    if play_audio:
                        # block=True：等待当前音频播放完毕再处理下一条
                        self.audio_player.play(audio_path, block=True)
                except Exception as e:
                    print(f"[TTS 后台错误] {e}")
                finally:
                    self._tts_busy = False
            except Exception:
                pass


def create_default_pipeline(**kwargs: Any) -> ToyAIPipeline:
    """快捷工厂：创建一个默认配置的玩具 AI pipeline。"""
    return ToyAIPipeline(**kwargs)


__all__ = [
    "PipelineConfig",
    "PipelineResult",
    "ToyAIPipeline",
    "create_default_pipeline",
]
