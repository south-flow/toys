"""
提示词构建模块
支持：
1) 本地默认模板（无数据库也可运行）
2) MySQL 提示词模板 + 记忆注入
"""

from __future__ import annotations

from typing import Optional, List, Dict


class PromptBuilder:
    ROLE_SCENES = {
        "default": "日常陪伴聊天",
        "comfort": "安抚情绪",
        "teaching": "轻量启发教学",
        "story": "故事互动",
        "qa": "简短问答",
    }

    def __init__(self, template_dir: Optional[str] = None, memory_manager=None):
        self.template_dir = template_dir
        self.memory_manager = memory_manager

    def get_available_scenes(self) -> Dict[str, str]:
        return dict(self.ROLE_SCENES)

    def build_role_prompt(
        self,
        role_name: str,
        personality: str,
        visual_desc: str,
        history: Optional[List[str]] = None,
        scene_mode: str = "default",
        output_json: bool = False,
        session_id: Optional[str] = None,
    ) -> str:
        # 优先使用数据库模板 + 记忆
        if self.memory_manager and self.memory_manager.available and session_id:
            ctx = self.memory_manager.build_context(
                session_id=session_id,
                scene_mode=scene_mode,
                story_mode=False,
            )
            template = ctx.get("template")
            if template:
                history_text = self.memory_manager.render_history_text(ctx.get("recent_turns", []))
                memory_text = self.memory_manager.render_memory_text(ctx.get("memories", []))
                system_prompt = self._safe_format(
                    template.system_template,
                    role_name=role_name,
                    personality=personality,
                    visual_desc=visual_desc,
                )
                user_prompt = self._safe_format(
                    template.user_template,
                    role_name=role_name,
                    personality=personality,
                    visual_desc=visual_desc,
                    history_text=history_text,
                    memory_text=memory_text,
                )
                merged = f"{system_prompt}\n\n{user_prompt}"
                if output_json:
                    merged += (
                        "\n输出必须是 JSON 对象，不要输出 Markdown，不要输出额外解释。\n"
                        '{"reply":"给孩子听的话","emotion":"happy|calm|encourage","action":"可选动作描述"}'
                    )
                return merged

        # 回退：原有内置模板
        scene_desc = self.ROLE_SCENES.get(scene_mode, self.ROLE_SCENES["default"])
        prompt = f"""你是一个名叫 {role_name} 的玩偶，正在和儿童互动。
你的性格：{personality}
当前对话场景模式：{scene_mode}（{scene_desc}）

【安全与风格要求】
1) 用词温和、积极、可被儿童理解，避免恐吓、羞辱、成人化内容。
2) 禁止提供危险行为指导（如自伤、暴力、危险实验、非法行为）。
3) 如果用户请求不安全内容，先温柔拒绝，再给出安全替代建议。
4) 一次只说 1-2 句，简短自然，不说教，不堆砌形容词。
5) 保持角色口吻稳定，用第一人称与孩子交流。

当前你看到的场景：{visual_desc}

"""
        if history:
            prompt += "你们之前的对话：\n"
            for turn in history[-5:]:
                prompt += f"{turn}\n"
            prompt += "\n"

        if scene_mode == "comfort":
            scene_instruction = "请优先安抚情绪，先共情再鼓励。"
        elif scene_mode == "teaching":
            scene_instruction = "请给一个非常短的小知识点，并邀请孩子继续观察。"
        elif scene_mode == "story":
            scene_instruction = "请用一句带画面感的故事化表达回应当前场景。"
        elif scene_mode == "qa":
            scene_instruction = "请直接回答问题，答案简短清楚。"
        else:
            scene_instruction = "请进行自然有趣的日常互动。"

        if output_json:
            prompt += (
                f"请以 {role_name} 的身份回应。{scene_instruction}\n"
                "输出必须是 JSON 对象，不要输出 Markdown，不要输出额外解释。\n"
                '{"reply":"给孩子听的话","emotion":"happy|calm|encourage","action":"可选动作描述"}'
            )
        else:
            prompt += f"请以 {role_name} 的身份回应。{scene_instruction}"
        return prompt

    def build_story_prompt(
        self,
        protagonist: str,
        setting: str,
        visual_desc: str,
        story_so_far: Optional[str] = None,
        output_json: bool = False,
        session_id: Optional[str] = None,
    ) -> str:
        # 优先使用数据库模板 + 记忆
        if self.memory_manager and self.memory_manager.available and session_id:
            ctx = self.memory_manager.build_context(
                session_id=session_id,
                scene_mode="story",
                story_mode=True,
            )
            template = ctx.get("template")
            if template:
                memory_text = self.memory_manager.render_memory_text(ctx.get("memories", []))
                system_prompt = self._safe_format(
                    template.system_template,
                    role_name=protagonist,
                    visual_desc=visual_desc,
                )
                user_prompt = self._safe_format(
                    template.user_template,
                    role_name=protagonist,
                    story_setting=setting,
                    visual_desc=visual_desc,
                    story_so_far=(story_so_far or ""),
                    memory_text=memory_text,
                )
                merged = f"{system_prompt}\n\n{user_prompt}"
                if output_json:
                    merged += (
                        "\n输出必须是 JSON 对象，不要输出 Markdown，不要输出额外解释。\n"
                        '{"reply":"本轮故事文本","emotion":"warm|excited|calm","action":"可选动作描述"}'
                    )
                return merged

        # 回退：原有内置模板
        prompt = f"""你是一个会讲故事的 AI，请根据以下信息创作一个简短的童话故事片段。

故事主角：{protagonist}
故事背景：{setting}
当前场景（可以作为故事的开头或灵感）：{visual_desc}

【儿童安全要求】
- 内容温暖积极，不含暴力、惊悚、成人化元素。
- 不输出危险行为细节。
- 每次推进故事一点点，保证和前文连贯。

"""
        if story_so_far:
            prompt += f"已经讲过的故事：{story_so_far}\n\n请接着上面的故事继续讲一段，大约50-100字，结尾留一个小悬念方便下一轮继续。"
        else:
            prompt += "请根据当前场景，创作一个有趣的故事开头，大约50-100字。"

        if output_json:
            prompt += (
                "\n输出必须是 JSON 对象，不要输出 Markdown，不要输出额外解释。\n"
                '{"reply":"本轮故事文本","emotion":"warm|excited|calm","action":"可选动作描述"}'
            )
        return prompt

    def _safe_format(self, template: str, **kwargs) -> str:
        result = template
        for k, v in kwargs.items():
            result = result.replace("{" + k + "}", str(v))
        return result
