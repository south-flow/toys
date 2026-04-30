"""
异步流水线模块 - 降低延迟，支持持续对话
"""

import asyncio
import time
import uuid
from dataclasses import dataclass
from typing import Optional, List, Callable, Dict, Any
import numpy as np
from concurrent.futures import ThreadPoolExecutor

from vision.detector import BaseDetector, DetectionResult
from vision.scene_describer import BaseSceneDescriber
from language.llm_client import BaseLLMClient
from language.prompt_builder import PromptBuilder
from audio.tts_engine import BaseTTSEngine
from audio.player import BaseAudioPlayer
from memory.memory_manager import MemoryManager


@dataclass
class StreamingConfig:
    enable_frame_skip: bool = True
    frame_skip_interval: float = 2.0
    enable_scene_diff: bool = True
    scene_change_threshold: float = 0.3
    enable_streaming_tts: bool = True
    max_concurrent_tasks: int = 3


class AsyncToyAIPipeline:
    def __init__(
        self,
        detector: BaseDetector,
        describer: BaseSceneDescriber,
        llm_client: BaseLLMClient,
        tts_engine: BaseTTSEngine,
        audio_player: BaseAudioPlayer,
        prompt_builder: PromptBuilder,
        role_name: str = "小玩偶",
        personality: str = "活泼可爱",
        config: Optional[StreamingConfig] = None,
        memory_manager: Optional[MemoryManager] = None,
        session_id: Optional[str] = None,
        scene_mode: str = "default",
        story_mode: bool = False,
        story_setting: str = "一个温暖的儿童房间",
    ):
        self.detector = detector
        self.describer = describer
        self.llm_client = llm_client
        self.tts_engine = tts_engine
        self.audio_player = audio_player
        self.prompt_builder = prompt_builder
        self.role_name = role_name
        self.personality = personality
        self.config = config or StreamingConfig()

        self.scene_mode = scene_mode
        self.story_mode = story_mode
        self.story_setting = story_setting

        self.last_process_time = 0
        self.last_detections: List[DetectionResult] = []
        self.chat_history: List[str] = []
        self.is_processing = False

        self.executor = ThreadPoolExecutor(max_workers=self.config.max_concurrent_tasks)
        self._audio_play_lock = asyncio.Lock()
        # 音频播放队列：串行播放，防止多条回复同时输出
        self._audio_queue: asyncio.Queue = asyncio.Queue(maxsize=1)
        self._audio_worker_task: Optional[asyncio.Task] = None

        self.memory_manager = memory_manager
        self.session_id = session_id or str(uuid.uuid4())
        if self.memory_manager and self.memory_manager.available:
            self.memory_manager.ensure_session(
                session_id=self.session_id,
                role_name=self.role_name,
                personality=self.personality,
                story_mode=self.story_mode,
                scene_mode=self.scene_mode,
            )

    async def process_frame_async(
        self,
        frame: np.ndarray,
        user_utterance: Optional[str] = None,
        force_process: bool = False,
    ) -> Optional[dict]:
        if not force_process and self.config.enable_frame_skip:
            current_time = time.time()
            if current_time - self.last_process_time < self.config.frame_skip_interval:
                return None
            self.last_process_time = current_time

        if self.is_processing:
            return None
        self.is_processing = True

        try:
            loop = asyncio.get_event_loop()
            detections = await loop.run_in_executor(self.executor, self.detector.detect, frame)

            if self.config.enable_scene_diff and not force_process:
                if not self._is_scene_changed(detections):
                    self.is_processing = False
                    return None

            visual_desc = await loop.run_in_executor(self.executor, self.describer.describe, detections)

            prompt = self._build_prompt(visual_desc, user_utterance)
            llm_response = await loop.run_in_executor(self.executor, self.llm_client.generate, prompt)

            from language.response_parser import clean_response, extract_first_sentence
            final_text = extract_first_sentence(clean_response(llm_response))

            audio_path = await loop.run_in_executor(self.executor, self.tts_engine.synthesize, final_text)
            # 启动音频播放 worker（如果还没启动）
            if self._audio_worker_task is None or self._audio_worker_task.done():
                self._audio_worker_task = asyncio.create_task(self._audio_queue_worker())
            # 丢弃上一条未播放的消息，只保留最新
            if self._audio_queue.full():
                try:
                    self._audio_queue.get_nowait()
                except Exception:
                    pass
            try:
                self._audio_queue.put_nowait(audio_path)
            except Exception:
                pass

            self.last_detections = detections
            self._update_history(user_utterance, final_text)
            self._persist_memory(user_utterance=user_utterance, visual_desc=visual_desc, prompt=prompt, final_text=final_text)

            return {
                "visual_desc": visual_desc,
                "response": final_text,
                "audio_path": audio_path,
                "detections": detections,
            }

        finally:
            self.is_processing = False

    async def _play_audio_async(self, audio_path: str):
        """直接播放一个音频（带锁，防止并发）"""
        async with self._audio_play_lock:
            loop = asyncio.get_event_loop()
            await loop.run_in_executor(self.executor, self.audio_player.play, audio_path, True)

    async def _audio_queue_worker(self):
        """串行消费音频队列，确保每次只播放一条回复，不重叠"""
        while True:
            try:
                audio_path = await asyncio.wait_for(self._audio_queue.get(), timeout=30.0)
            except asyncio.TimeoutError:
                break
            except Exception:
                break
            try:
                loop = asyncio.get_event_loop()
                await loop.run_in_executor(self.executor, self.audio_player.play, audio_path, True)
            except Exception as e:
                print(f"[Audio Worker] 播放失败: {e}")

    def _is_scene_changed(self, new_detections: List[DetectionResult]) -> bool:
        if not self.last_detections:
            return True

        old_classes = set(d.class_name for d in self.last_detections)
        new_classes = set(d.class_name for d in new_detections)

        if not old_classes and not new_classes:
            return False
        if not old_classes or not new_classes:
            return True

        intersection = len(old_classes & new_classes)
        union = len(old_classes | new_classes)
        similarity = intersection / union if union > 0 else 0

        return similarity < (1 - self.config.scene_change_threshold)

    def _build_prompt(self, visual_desc: str, user_utterance: Optional[str]) -> str:
        if self.story_mode:
            return self.prompt_builder.build_story_prompt(
                protagonist=self.role_name,
                setting=self.story_setting,
                visual_desc=visual_desc,
                story_so_far=None,
                output_json=False,
                session_id=self.session_id,
            )

        history = list(self.chat_history)
        if user_utterance:
            history.append(f"用户：{user_utterance}")

        return self.prompt_builder.build_role_prompt(
            role_name=self.role_name,
            personality=self.personality,
            visual_desc=visual_desc,
            history=history,
            scene_mode=self.scene_mode,
            output_json=False,
            session_id=self.session_id,
        )

    def _update_history(self, user_utterance: Optional[str], toy_reply: str):
        if user_utterance:
            self.chat_history.append(f"用户：{user_utterance}")
        self.chat_history.append(f"{self.role_name}：{toy_reply}")
        if len(self.chat_history) > 20:
            self.chat_history = self.chat_history[-20:]

    def _persist_memory(
        self,
        user_utterance: Optional[str],
        visual_desc: str,
        prompt: str,
        final_text: str,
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

    async def continuous_conversation_loop(
        self,
        frame_generator: Callable[[], np.ndarray],
        speech_input_queue: asyncio.Queue,
        stop_event: asyncio.Event,
    ):
        while not stop_event.is_set():
            try:
                frame = frame_generator()
                user_utterance = None
                try:
                    user_utterance = speech_input_queue.get_nowait()
                except asyncio.QueueEmpty:
                    pass

                result = await self.process_frame_async(
                    frame,
                    user_utterance=user_utterance,
                    force_process=(user_utterance is not None)
                )
                if result:
                    print(f"[{self.role_name}] {result['response']}")
                await asyncio.sleep(0.1)
            except Exception as e:
                print(f"处理错误: {e}")
                await asyncio.sleep(1)

    def cleanup(self):
        if self._audio_worker_task and not self._audio_worker_task.done():
            self._audio_worker_task.cancel()
        self.executor.shutdown(wait=True)


class FrameBuffer:
    def __init__(self, buffer_size: int = 30, sample_rate: int = 5):
        self.buffer_size = buffer_size
        self.sample_rate = sample_rate
        self.frame_count = 0
        self.last_keyframe: Optional[np.ndarray] = None

    def should_process(self, frame: np.ndarray) -> bool:
        self.frame_count += 1
        if self.frame_count % self.sample_rate == 0:
            self.last_keyframe = frame.copy()
            return True
        return False

    def get_keyframe(self) -> Optional[np.ndarray]:
        return self.last_keyframe


class StreamingTTSWrapper:
    def __init__(self, tts_engine: BaseTTSEngine, audio_player: BaseAudioPlayer):
        self.tts_engine = tts_engine
        self.audio_player = audio_player

    async def synthesize_and_play_streaming(self, text: str):
        sentences = self._split_sentences(text)
        for sentence in sentences:
            if not sentence.strip():
                continue
            loop = asyncio.get_event_loop()
            audio_path = await loop.run_in_executor(None, self.tts_engine.synthesize, sentence)
            await loop.run_in_executor(None, self.audio_player.play, audio_path, True)

    def _split_sentences(self, text: str) -> List[str]:
        import re
        sentences = re.split(r'([。！？!?])', text)
        result = []
        for i in range(0, len(sentences) - 1, 2):
            result.append(sentences[i] + sentences[i + 1])
        if len(sentences) % 2 == 1:
            result.append(sentences[-1])
        return result
