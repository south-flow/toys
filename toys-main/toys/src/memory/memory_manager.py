from __future__ import annotations

import json
import re
from dataclasses import dataclass
from typing import Any, Dict, List, Optional, Tuple


@dataclass
class PromptTemplateRecord:
    template_id: int
    template_name: str
    template_type: str
    scene_mode: str
    system_template: str
    user_template: str
    version: int


class MemoryManager:
    def __init__(
        self,
        host: str,
        port: int,
        user: str,
        password: str,
        database: str,
        charset: str = "utf8mb4",
        connect_timeout: int = 5,
        enabled: bool = True,
    ):
        self.enabled = enabled
        self._conn = None
        self._connect_error: Optional[str] = None
        if not enabled:
            return
        try:
            import pymysql

            self._conn = pymysql.connect(
                host=host,
                port=port,
                user=user,
                password=password,
                database=database,
                charset=charset,
                autocommit=True,
                connect_timeout=connect_timeout,
                cursorclass=pymysql.cursors.DictCursor,
            )
        except Exception as e:
            self._connect_error = str(e)
            self.enabled = False

    @property
    def available(self) -> bool:
        return self.enabled and self._conn is not None

    @property
    def connect_error(self) -> Optional[str]:
        return self._connect_error

    def close(self) -> None:
        if self._conn:
            self._conn.close()
            self._conn = None

    def ensure_session(self, session_id: str, role_name: str, personality: str, story_mode: bool, scene_mode: str = "default") -> None:
        if not self.available:
            return
        role_id = self._ensure_role(role_name, personality)
        self._execute(
            """
            INSERT INTO conversation_sessions (session_id, role_id, story_mode, scene_mode, status)
            VALUES (%s,%s,%s,%s,'active')
            ON DUPLICATE KEY UPDATE
              role_id=VALUES(role_id), story_mode=VALUES(story_mode), scene_mode=VALUES(scene_mode),
              last_active_at=NOW(), status='active'
            """,
            (session_id, role_id, int(story_mode), scene_mode),
        )

    def add_turn(
        self,
        session_id: str,
        turn_role: str,
        content_text: str,
        visual_desc: Optional[str] = None,
        prompt_template_id: Optional[int] = None,
        prompt_snapshot_system: Optional[str] = None,
        prompt_snapshot_user: Optional[str] = None,
        content_json: Optional[Dict[str, Any]] = None,
    ) -> Optional[int]:
        if not self.available or not content_text:
            return None
        rows = self._query("SELECT COALESCE(MAX(turn_index),0) AS max_idx FROM conversation_turns WHERE session_id=%s", (session_id,))
        next_idx = int(rows[0]["max_idx"]) + 1 if rows else 1
        self._execute(
            """
            INSERT INTO conversation_turns (
              session_id,turn_index,turn_role,content_text,content_json,
              visual_desc,prompt_template_id,prompt_snapshot_system,prompt_snapshot_user
            ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)
            """,
            (
                session_id,
                next_idx,
                turn_role,
                content_text,
                json.dumps(content_json, ensure_ascii=False) if content_json else None,
                visual_desc,
                prompt_template_id,
                prompt_snapshot_system,
                prompt_snapshot_user,
            ),
        )
        row = self._query("SELECT LAST_INSERT_ID() AS id")
        return int(row[0]["id"]) if row else None

    def touch_session(self, session_id: str) -> None:
        if self.available:
            self._execute("UPDATE conversation_sessions SET last_active_at=NOW() WHERE session_id=%s", (session_id,))

    def get_prompt_template(self, template_type: str, scene_mode: str) -> Optional[PromptTemplateRecord]:
        if not self.available:
            return None
        rows = self._query(
            """
            SELECT id,template_name,template_type,scene_mode,system_template,user_template,version
            FROM prompt_templates
            WHERE template_type=%s AND is_active=1 AND (scene_mode=%s OR scene_mode='default')
            ORDER BY (scene_mode=%s) DESC, version DESC
            LIMIT 1
            """,
            (template_type, scene_mode, scene_mode),
        )
        if not rows:
            return None
        r = rows[0]
        return PromptTemplateRecord(
            template_id=int(r["id"]),
            template_name=r["template_name"],
            template_type=r["template_type"],
            scene_mode=r["scene_mode"],
            system_template=r["system_template"],
            user_template=r["user_template"],
            version=int(r["version"]),
        )

    def get_recent_turns(self, session_id: str, limit: int = 8) -> List[Dict[str, Any]]:
        if not self.available:
            return []
        return self._query(
            """
            SELECT id,turn_index,turn_role,content_text,visual_desc,created_at
            FROM conversation_turns
            WHERE session_id=%s
            ORDER BY turn_index DESC
            LIMIT %s
            """,
            (session_id, limit),
        )

    def get_turns(self, session_id: str, limit: int = 50, offset: int = 0) -> List[Dict[str, Any]]:
        if not self.available:
            return []
        return self._query(
            """
            SELECT id,turn_index,turn_role,content_text,visual_desc,created_at
            FROM conversation_turns
            WHERE session_id=%s
            ORDER BY turn_index ASC
            LIMIT %s OFFSET %s
            """,
            (session_id, limit, offset),
        )

    def count_turns(self, session_id: str) -> int:
        if not self.available:
            return 0
        rows = self._query("SELECT COUNT(*) AS cnt FROM conversation_turns WHERE session_id=%s", (session_id,))
        return int(rows[0]["cnt"]) if rows else 0

    def recall_memories(self, session_id: str, limit: int = 6) -> List[Dict[str, Any]]:
        if not self.available:
            return []
        return self._query(
            """
            SELECT id,scope_type,scope_id,memory_type,title,memory_text,importance,confidence,freshness,
              (importance * 0.45 + confidence * 0.30 + freshness * 0.20 + LEAST(access_count / 20.0, 1.0) * 0.05) AS recall_score
            FROM memory_items
            WHERE is_active=1
              AND (expires_at IS NULL OR expires_at > NOW())
              AND ((scope_type='session' AND scope_id=%s) OR (scope_type='global' AND scope_id='global'))
            ORDER BY (scope_type='session') DESC, recall_score DESC, updated_at DESC
            LIMIT %s
            """,
            (session_id, limit),
        )

    def build_context(self, session_id: str, scene_mode: str, story_mode: bool, recent_turn_limit: int = 8, memory_limit: int = 6) -> Dict[str, Any]:
        template = self.get_prompt_template("story" if story_mode else "role_chat", scene_mode)
        turns = self.get_recent_turns(session_id, recent_turn_limit)
        memories = self.recall_memories(session_id, memory_limit)
        return {"template": template, "recent_turns": list(reversed(turns)), "memories": memories}

    def add_memory(
        self,
        scope_type: str,
        scope_id: str,
        memory_type: str,
        memory_text: str,
        title: Optional[str] = None,
        source_turn_id: Optional[int] = None,
        importance: float = 0.6,
        confidence: float = 0.7,
        freshness: float = 1.0,
        keywords: Optional[List[str]] = None,
    ) -> Optional[int]:
        if not self.available or not memory_text:
            return None
        self._execute(
            """
            INSERT INTO memory_items (
              scope_type,scope_id,memory_type,title,memory_text,
              keywords,source_turn_id,importance,confidence,freshness,is_active
            ) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,1)
            """,
            (
                scope_type,
                scope_id,
                memory_type,
                title,
                memory_text,
                json.dumps(keywords, ensure_ascii=False) if keywords else None,
                source_turn_id,
                float(importance),
                float(confidence),
                float(freshness),
            ),
        )
        row = self._query("SELECT LAST_INSERT_ID() AS id")
        return int(row[0]["id"]) if row else None

    def save_prompt_memory(self, session_id: str, prompt_text: str, source_turn_id: Optional[int] = None) -> None:
        if prompt_text:
            self.add_memory("session", session_id, "prompt", prompt_text[:1500], "prompt_snapshot", source_turn_id, 0.35, 0.95, 1.0)

    def extract_and_store_memories(self, session_id: str, user_text: Optional[str], assistant_text: Optional[str], source_turn_id: Optional[int]) -> None:
        if not self.available:
            return
        if user_text:
            for memory_type, mem_text in self._extract_from_text(user_text):
                self.add_memory(
                    scope_type="session",
                    scope_id=session_id,
                    memory_type=memory_type,
                    title="auto_extract",
                    memory_text=mem_text,
                    source_turn_id=source_turn_id,
                    importance=0.72 if memory_type == "preference" else 0.68,
                    confidence=0.75,
                )
        if assistant_text and ("不能" in assistant_text or "不可以" in assistant_text):
            self.add_memory("session", session_id, "constraint", assistant_text[:300], "assistant_safety_constraint", source_turn_id, 0.62, 0.7, 1.0)

    def render_history_text(self, recent_turns: List[Dict[str, Any]]) -> str:
        lines: List[str] = []
        for t in recent_turns:
            content = str(t.get("content_text", "") or "").strip()
            if not content:
                continue
            role = t.get("turn_role", "user")
            speaker = "用户" if role == "user" else ("系统" if role == "system" else "玩偶")
            lines.append(f"{speaker}：{content}")
        return "\n".join(lines[-10:])

    def render_memory_text(self, memories: List[Dict[str, Any]]) -> str:
        if not memories:
            return "（暂无可用记忆）"
        lines = []
        for m in memories[:8]:
            txt = str(m.get("memory_text", "")).strip()
            if txt:
                lines.append(f"- [{m.get('memory_type', 'memory')}] {txt}")
        return "\n".join(lines) if lines else "（暂无可用记忆）"

    def _ensure_role(self, role_name: str, personality: str) -> int:
        rows = self._query("SELECT id FROM roles WHERE role_name=%s LIMIT 1", (role_name,))
        if rows:
            rid = int(rows[0]["id"])
            self._execute("UPDATE roles SET personality=%s, updated_at=NOW() WHERE id=%s", (personality, rid))
            return rid
        self._execute("INSERT INTO roles (role_name, personality, is_default) VALUES (%s,%s,0)", (role_name, personality))
        row = self._query("SELECT LAST_INSERT_ID() AS id")
        return int(row[0]["id"])

    def _extract_from_text(self, text: str) -> List[Tuple[str, str]]:
        s = text.strip()
        if not s:
            return []
        results: List[Tuple[str, str]] = []
        for p in [r"我喜欢(.+)", r"我最喜欢(.+)", r"我想要(.+)"]:
            m = re.search(p, s)
            if m:
                obj = m.group(1).strip("，。！？!?, ")
                if obj:
                    results.append(("preference", f"用户偏好：{obj}"))
        for p in [r"不要(.+)", r"别(.+)", r"不能(.+)"]:
            m = re.search(p, s)
            if m:
                obj = m.group(1).strip("，。！？!?, ")
                if obj:
                    results.append(("constraint", f"用户约束：{obj}"))
        if not results and len(s) >= 8:
            results.append(("episode", f"对话片段：{s[:80]}"))
        return list(dict.fromkeys(results))[:3]

    def _execute(self, sql: str, params: Optional[tuple] = None) -> None:
        if self._conn:
            with self._conn.cursor() as cur:
                cur.execute(sql, params or ())

    def _query(self, sql: str, params: Optional[tuple] = None) -> List[Dict[str, Any]]:
        if not self._conn:
            return []
        with self._conn.cursor() as cur:
            cur.execute(sql, params or ())
            return list(cur.fetchall())
