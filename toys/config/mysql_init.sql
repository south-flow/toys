-- =========================================================
-- Toy AI Memory + Prompt System (MySQL 8.0+)
-- 初始化脚本
-- =========================================================

CREATE DATABASE IF NOT EXISTS toy_ai
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE toy_ai;

-- ----------------------------
-- 1) 角色配置
-- ----------------------------
CREATE TABLE IF NOT EXISTS roles (
  id                BIGINT PRIMARY KEY AUTO_INCREMENT,
  role_name         VARCHAR(64) NOT NULL,
  personality       TEXT NOT NULL,
  is_default        TINYINT(1) NOT NULL DEFAULT 0,
  metadata_json     JSON NULL,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_role_name (role_name)
) ENGINE=InnoDB;

-- ----------------------------
-- 2) 会话
-- ----------------------------
CREATE TABLE IF NOT EXISTS conversation_sessions (
  session_id        CHAR(36) PRIMARY KEY,
  role_id           BIGINT NULL,
  story_mode        TINYINT(1) NOT NULL DEFAULT 0,
  scene_mode        VARCHAR(32) NOT NULL DEFAULT 'default',
  status            ENUM('active','closed') NOT NULL DEFAULT 'active',
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  last_active_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  metadata_json     JSON NULL,
  CONSTRAINT fk_sessions_role
    FOREIGN KEY (role_id) REFERENCES roles(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  KEY idx_sessions_status_last_active (status, last_active_at),
  KEY idx_sessions_role (role_id)
) ENGINE=InnoDB;

-- ----------------------------
-- 3) 对话轮次（短期记忆来源）
-- ----------------------------
CREATE TABLE IF NOT EXISTS conversation_turns (
  id                        BIGINT PRIMARY KEY AUTO_INCREMENT,
  session_id                CHAR(36) NOT NULL,
  turn_index                INT NOT NULL,
  turn_role                 ENUM('user','assistant','system') NOT NULL,
  content_text              TEXT NOT NULL,
  content_json              JSON NULL,
  visual_desc               TEXT NULL,
  prompt_template_id        BIGINT NULL,
  prompt_snapshot_system    MEDIUMTEXT NULL,
  prompt_snapshot_user      MEDIUMTEXT NULL,
  tokens_input              INT NULL,
  tokens_output             INT NULL,
  latency_ms                INT NULL,
  created_at                DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_turns_session
    FOREIGN KEY (session_id) REFERENCES conversation_sessions(session_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  UNIQUE KEY uk_turn_session_index (session_id, turn_index),
  KEY idx_turns_session_time (session_id, created_at),
  KEY idx_turns_role_time (turn_role, created_at)
) ENGINE=InnoDB;

-- ----------------------------
-- 4) 长期记忆（含提示词记忆）
-- ----------------------------
CREATE TABLE IF NOT EXISTS memory_items (
  id                BIGINT PRIMARY KEY AUTO_INCREMENT,
  scope_type        ENUM('global','role','session') NOT NULL DEFAULT 'session',
  scope_id          VARCHAR(64) NOT NULL,
  memory_type       ENUM('fact','preference','episode','constraint','prompt') NOT NULL,
  title             VARCHAR(128) NULL,
  memory_text       TEXT NOT NULL,
  keywords          JSON NULL,
  source_turn_id    BIGINT NULL,
  importance        DECIMAL(5,2) NOT NULL DEFAULT 0.50,
  confidence        DECIMAL(5,2) NOT NULL DEFAULT 0.70,
  freshness         DECIMAL(5,2) NOT NULL DEFAULT 1.00,
  access_count      INT NOT NULL DEFAULT 0,
  last_accessed_at  DATETIME NULL,
  expires_at        DATETIME NULL,
  is_active         TINYINT(1) NOT NULL DEFAULT 1,
  metadata_json     JSON NULL,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_memory_source_turn
    FOREIGN KEY (source_turn_id) REFERENCES conversation_turns(id)
    ON UPDATE CASCADE ON DELETE SET NULL,
  KEY idx_memory_scope_type (scope_type, scope_id, memory_type, is_active),
  KEY idx_memory_expire (expires_at),
  FULLTEXT KEY ftx_memory_text (memory_text)
) ENGINE=InnoDB;

-- ----------------------------
-- 5) 会话摘要（压缩历史）
-- ----------------------------
CREATE TABLE IF NOT EXISTS session_summaries (
  id                BIGINT PRIMARY KEY AUTO_INCREMENT,
  session_id        CHAR(36) NOT NULL,
  summary_text      MEDIUMTEXT NOT NULL,
  summary_version   INT NOT NULL DEFAULT 1,
  from_turn_index   INT NOT NULL,
  to_turn_index     INT NOT NULL,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_summary_session
    FOREIGN KEY (session_id) REFERENCES conversation_sessions(session_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  KEY idx_summary_session_version (session_id, summary_version DESC)
) ENGINE=InnoDB;

-- ----------------------------
-- 6) 提示词模板（结构化）
-- ----------------------------
CREATE TABLE IF NOT EXISTS prompt_templates (
  id                BIGINT PRIMARY KEY AUTO_INCREMENT,
  template_name     VARCHAR(64) NOT NULL,
  template_type     ENUM('role_chat','story') NOT NULL,
  scene_mode        VARCHAR(32) NOT NULL DEFAULT 'default',
  lang              VARCHAR(10) NOT NULL DEFAULT 'zh-CN',
  system_template   MEDIUMTEXT NOT NULL,
  user_template     MEDIUMTEXT NOT NULL,
  is_active         TINYINT(1) NOT NULL DEFAULT 1,
  version           INT NOT NULL DEFAULT 1,
  metadata_json     JSON NULL,
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_prompt_template_ver (template_name, version),
  KEY idx_prompt_active (template_type, scene_mode, is_active, version DESC)
) ENGINE=InnoDB;

-- ----------------------------
-- 7) 模板绑定规则（把记忆注入提示词）
-- ----------------------------
CREATE TABLE IF NOT EXISTS prompt_bindings (
  id                 BIGINT PRIMARY KEY AUTO_INCREMENT,
  template_id        BIGINT NOT NULL,
  scope_type         ENUM('global','role') NOT NULL DEFAULT 'global',
  scope_id           VARCHAR(64) NOT NULL DEFAULT 'global',
  memory_filter_json JSON NULL,
  priority           INT NOT NULL DEFAULT 100,
  is_active          TINYINT(1) NOT NULL DEFAULT 1,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_binding_template
    FOREIGN KEY (template_id) REFERENCES prompt_templates(id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  KEY idx_binding_scope (scope_type, scope_id, is_active, priority)
) ENGINE=InnoDB;

-- =========================================================
-- 初始化基础模板
-- =========================================================
INSERT INTO prompt_templates (
  template_name, template_type, scene_mode, lang, system_template, user_template, is_active, version
) VALUES
(
  'role_chat_default', 'role_chat', 'default', 'zh-CN',
  '你是一个名叫 {role_name} 的玩偶，正在和儿童互动。你的性格：{personality}。请保持温和、安全、简短（1-2句）。',
  '当前场景：{visual_desc}\n最近对话：\n{history_text}\n记忆摘要：\n{memory_text}\n请给出自然、有趣的回复。',
  1, 1
),
(
  'role_chat_comfort', 'role_chat', 'comfort', 'zh-CN',
  '你是 {role_name}。核心任务：先共情再安抚，语气温柔，避免说教。',
  '当前场景：{visual_desc}\n最近对话：\n{history_text}\n记忆摘要：\n{memory_text}\n请输出安抚式回复。',
  1, 1
),
(
  'role_chat_teaching', 'role_chat', 'teaching', 'zh-CN',
  '你是 {role_name}。核心任务：给出非常短的小知识点，并邀请孩子继续观察。',
  '当前场景：{visual_desc}\n最近对话：\n{history_text}\n记忆摘要：\n{memory_text}\n请输出启发式回复。',
  1, 1
),
(
  'role_chat_story', 'role_chat', 'story', 'zh-CN',
  '你是 {role_name}。核心任务：用一句有画面感的故事化表达回应当前场景。',
  '当前场景：{visual_desc}\n最近对话：\n{history_text}\n记忆摘要：\n{memory_text}\n请输出故事化回复。',
  1, 1
),
(
  'role_chat_qa', 'role_chat', 'qa', 'zh-CN',
  '你是 {role_name}。核心任务：直接回答问题，答案简短清楚。',
  '当前场景：{visual_desc}\n最近对话：\n{history_text}\n记忆摘要：\n{memory_text}\n请输出简短问答回复。',
  1, 1
),
(
  'story_default', 'story', 'story', 'zh-CN',
  '你是儿童故事讲述者。内容温暖积极，不含惊悚/危险细节。',
  '主角：{role_name}\n背景：{story_setting}\n视觉线索：{visual_desc}\n故事已讲：{story_so_far}\n记忆摘要：\n{memory_text}\n请续写一小段故事。',
  1, 1
);

INSERT INTO prompt_bindings (template_id, scope_type, scope_id, memory_filter_json, priority, is_active)
SELECT id, 'global', 'global',
       JSON_OBJECT('memory_types', JSON_ARRAY('preference','constraint','prompt','fact'), 'limit', 6),
       100, 1
FROM prompt_templates
WHERE is_active = 1;

-- =========================================================
-- 常用上下文读取存储过程
-- =========================================================
DELIMITER //

CREATE PROCEDURE sp_get_reply_context (
  IN p_session_id CHAR(36),
  IN p_scene_mode VARCHAR(32),
  IN p_limit_turns INT,
  IN p_limit_memories INT
)
BEGIN
  DECLARE v_story_mode TINYINT(1);
  DECLARE v_template_type VARCHAR(16);

  SELECT story_mode
    INTO v_story_mode
  FROM conversation_sessions
  WHERE session_id = p_session_id
  LIMIT 1;

  SET v_template_type = IF(v_story_mode = 1, 'story', 'role_chat');

  SELECT id, template_name, template_type, scene_mode, system_template, user_template, version
  FROM prompt_templates
  WHERE template_type = v_template_type
    AND is_active = 1
    AND (scene_mode = p_scene_mode OR scene_mode = 'default')
  ORDER BY (scene_mode = p_scene_mode) DESC, version DESC
  LIMIT 1;

  SELECT id, turn_index, turn_role, content_text, visual_desc, created_at
  FROM conversation_turns
  WHERE session_id = p_session_id
  ORDER BY turn_index DESC
  LIMIT p_limit_turns;

  SELECT
    m.id,
    m.scope_type,
    m.scope_id,
    m.memory_type,
    m.title,
    m.memory_text,
    m.importance,
    m.confidence,
    m.freshness,
    (
      m.importance * 0.45
      + m.confidence * 0.30
      + m.freshness * 0.20
      + LEAST(m.access_count / 20.0, 1.0) * 0.05
    ) AS recall_score
  FROM memory_items m
  WHERE m.is_active = 1
    AND (m.expires_at IS NULL OR m.expires_at > NOW())
    AND (
      (m.scope_type = 'session' AND m.scope_id = p_session_id)
      OR (m.scope_type = 'global' AND m.scope_id = 'global')
    )
  ORDER BY
    (m.scope_type = 'session') DESC,
    recall_score DESC,
    m.updated_at DESC
  LIMIT p_limit_memories;
END //

DELIMITER ;
