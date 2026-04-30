-- =========================================================
-- 企业级关系型数据库架构设计 (SQL DDL)
-- Toys AI Story Platform - 核心业务表
-- MySQL 8.0+
-- =========================================================

CREATE DATABASE IF NOT EXISTS toy_story_platform
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE toy_story_platform;

-- =========================================================
-- 1. 角色与权限系统 (RBAC)
-- =========================================================

-- 1.1 角色表
CREATE TABLE `roles` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `role_name` VARCHAR(50) NOT NULL UNIQUE COMMENT '角色名称(如: admin, parent, child)',
    `description` VARCHAR(255) COMMENT '角色描述',
    `is_deleted` BOOLEAN DEFAULT FALSE COMMENT '软删除标记',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='系统角色表';

-- 1.2 用户表 (区分家长主账户和儿童子账户)
CREATE TABLE `users` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `username` VARCHAR(50) NOT NULL UNIQUE,
    `password_hash` VARCHAR(255) NOT NULL,
    `email` VARCHAR(100) COMMENT '邮箱地址',
    `phone` VARCHAR(20) COMMENT '手机号码',
    `nickname` VARCHAR(50) COMMENT '昵称',
    `avatar_url` VARCHAR(512) COMMENT '头像URL',
    `parent_id` BIGINT DEFAULT NULL COMMENT '如果是儿童账户，关联其家长账户ID',
    `is_active` BOOLEAN DEFAULT TRUE,
    `is_deleted` BOOLEAN DEFAULT FALSE COMMENT '软删除标记',
    `last_login_at` TIMESTAMP NULL COMMENT '最后登录时间',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_parent_id` FOREIGN KEY (`parent_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户核心表';

-- 1.3 用户-角色关联表 (多对多关系映射)
CREATE TABLE `user_roles` (
    `user_id` BIGINT NOT NULL,
    `role_id` INT NOT NULL,
    `assigned_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '角色分配时间',
    `assigned_by` BIGINT COMMENT '分配者ID',
    PRIMARY KEY (`user_id`, `role_id`),
    CONSTRAINT `fk_ur_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_ur_role` FOREIGN KEY (`role_id`) REFERENCES `roles`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_ur_assigned_by` FOREIGN KEY (`assigned_by`) REFERENCES `users`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户角色关联表';

-- =========================================================
-- 2. 多分支互动故事树 (核心业务复杂度)
-- =========================================================

-- 2.1 玩具图鉴表 (YOLO识别的实体基础)
CREATE TABLE `toys_dictionary` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `toy_code` VARCHAR(50) NOT NULL UNIQUE COMMENT '玩具唯一标识(如: ultraman, spongebob)',
    `toy_name` VARCHAR(100) NOT NULL COMMENT '显示名称',
    `toy_category` VARCHAR(50) COMMENT '玩具分类(如: 卡通人物, 动物, 交通工具)',
    `base_prompt` TEXT COMMENT '给大模型的基础设定提示词',
    `image_url` VARCHAR(512) COMMENT '玩具示例图片URL',
    `is_active` BOOLEAN DEFAULT TRUE COMMENT '是否启用',
    `is_deleted` BOOLEAN DEFAULT FALSE COMMENT '软删除标记',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AI识别玩具基础字典';

-- 2.2 故事主表
CREATE TABLE `stories` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `author_id` BIGINT NOT NULL COMMENT '创建该故事的用户(儿童)ID',
    `primary_toy_id` INT NOT NULL COMMENT '故事围绕的核心玩具',
    `title` VARCHAR(255) NOT NULL,
    `description` TEXT COMMENT '故事简介',
    `cover_image_url` VARCHAR(512) COMMENT 'AI生成的封面图URL',
    `status` ENUM('draft', 'ongoing', 'completed', 'archived') DEFAULT 'ongoing' COMMENT '故事状态',
    `view_count` INT DEFAULT 0 COMMENT '浏览次数',
    `is_public` BOOLEAN DEFAULT TRUE COMMENT '是否公开',
    `is_deleted` BOOLEAN DEFAULT FALSE COMMENT '软删除标记',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_story_author` FOREIGN KEY (`author_id`) REFERENCES `users`(`id`),
    CONSTRAINT `fk_story_toy` FOREIGN KEY (`primary_toy_id`) REFERENCES `toys_dictionary`(`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生成故事主表';

-- 2.3 故事节点表 (邻接表设计模式)
CREATE TABLE `story_nodes` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `story_id` BIGINT NOT NULL,
    `parent_node_id` BIGINT DEFAULT NULL COMMENT '父节点ID(用于快速遍历)',
    `node_order` INT DEFAULT 0 COMMENT '节点顺序',
    `node_content` TEXT NOT NULL COMMENT '大模型生成的当前节点故事文本',
    `image_prompt` TEXT COMMENT '该节点用于生成插图的提示词',
    `image_url` VARCHAR(512) COMMENT '生成的插图URL',
    `audio_url` VARCHAR(512) COMMENT '生成的音频URL',
    `is_ending` BOOLEAN DEFAULT FALSE COMMENT '是否为结局节点',
    `is_start` BOOLEAN DEFAULT FALSE COMMENT '是否为起始节点',
    `is_deleted` BOOLEAN DEFAULT FALSE COMMENT '软删除标记',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT `fk_node_story` FOREIGN KEY (`story_id`) REFERENCES `stories`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_node_parent` FOREIGN KEY (`parent_node_id`) REFERENCES `story_nodes`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='分支故事节点表';

-- 2.4 故事连线表 (记录用户的分支选择)
CREATE TABLE `story_edges` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `story_id` BIGINT NOT NULL,
    `from_node_id` BIGINT NOT NULL,
    `to_node_id` BIGINT NOT NULL,
    `choice_text` VARCHAR(255) NOT NULL COMMENT '用户做出的选择(如: "让奥特曼飞上天")',
    `choice_order` INT DEFAULT 0 COMMENT '选项顺序(同一节点多个选项时)',
    `is_selected` BOOLEAN DEFAULT FALSE COMMENT '是否被选中(用于回溯)',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT `fk_edge_story` FOREIGN KEY (`story_id`) REFERENCES `stories`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_edge_from` FOREIGN KEY (`from_node_id`) REFERENCES `story_nodes`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_edge_to` FOREIGN KEY (`to_node_id`) REFERENCES `story_nodes`(`id`) ON DELETE CASCADE,
    UNIQUE KEY `uk_edge_choice` (`from_node_id`, `choice_text`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='故事节点选择路径表';

-- 2.5 故事参与玩具表 (一个故事可能涉及多个玩具)
CREATE TABLE `story_toys` (
    `story_id` BIGINT NOT NULL,
    `toy_id` INT NOT NULL,
    `role_name` VARCHAR(100) COMMENT '玩具在故事中的角色名',
    `is_primary` BOOLEAN DEFAULT FALSE COMMENT '是否为主角',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`story_id`, `toy_id`),
    CONSTRAINT `fk_st_story` FOREIGN KEY (`story_id`) REFERENCES `stories`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_st_toy` FOREIGN KEY (`toy_id`) REFERENCES `toys_dictionary`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='故事参与玩具关联表';

-- =========================================================
-- 3. 数据埋点与性能优化
-- =========================================================

-- 3.1 用户行为日志表 (供家长中心分析使用)
CREATE TABLE `interaction_logs` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `session_id` CHAR(36) COMMENT '会话ID',
    `action_type` VARCHAR(50) NOT NULL COMMENT '动作类型(如: CAMERA_SCAN, STORY_GENERATE)',
    `action_category` VARCHAR(50) COMMENT '动作分类(如: STORY, TOY, USER)',
    `resource_type` VARCHAR(50) COMMENT '资源类型(如: story, node, toy)',
    `resource_id` BIGINT COMMENT '资源ID',
    `metadata` JSON COMMENT '扩展数据(如: 识别置信度，耗时等)',
    `ip_address` VARCHAR(45) COMMENT 'IP地址',
    `user_agent` VARCHAR(512) COMMENT '用户代理',
    `duration_ms` INT COMMENT '操作耗时(毫秒)',
    `is_success` BOOLEAN DEFAULT TRUE COMMENT '操作是否成功',
    `error_message` TEXT COMMENT '错误信息',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT `fk_log_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户行为埋点日志';

-- 3.2 家长监控统计表 (按日聚合)
CREATE TABLE `parent_stats_daily` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL COMMENT '儿童用户ID',
    `parent_id` BIGINT NOT NULL COMMENT '家长用户ID',
    `stat_date` DATE NOT NULL COMMENT '统计日期',
    `total_story_count` INT DEFAULT 0 COMMENT '创建故事总数',
    `total_node_count` INT DEFAULT 0 COMMENT '故事节点总数',
    `total_scan_count` INT DEFAULT 0 COMMENT '扫描次数',
    `total_duration_seconds` INT DEFAULT 0 COMMENT '总使用时长(秒)',
    `avg_session_duration` DECIMAL(10,2) COMMENT '平均会话时长',
    `most_used_toy_id` INT COMMENT '最常用玩具ID',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_date` (`user_id`, `stat_date`),
    CONSTRAINT `fk_psd_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_psd_parent` FOREIGN KEY (`parent_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
    CONSTRAINT `fk_psd_toy` FOREIGN KEY (`most_used_toy_id`) REFERENCES `toys_dictionary`(`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='家长监控每日统计表';

-- =========================================================
-- 4. 创建高频查询索引
-- =========================================================

-- 用户表索引
CREATE INDEX `idx_users_parent` ON `users`(`parent_id`);
CREATE INDEX `idx_users_active` ON `users`(`is_active`, `is_deleted`);
CREATE INDEX `idx_users_username` ON `users`(`username`);

-- 故事表索引
CREATE INDEX `idx_stories_author` ON `stories`(`author_id`);
CREATE INDEX `idx_stories_toy` ON `stories`(`primary_toy_id`);
CREATE INDEX `idx_stories_status` ON `stories`(`status`, `is_deleted`);
CREATE INDEX `idx_stories_created` ON `stories`(`created_at` DESC);

-- 故事节点表索引
CREATE INDEX `idx_nodes_story` ON `story_nodes`(`story_id`);
CREATE INDEX `idx_nodes_parent` ON `story_nodes`(`parent_node_id`);
CREATE INDEX `idx_nodes_ending` ON `story_nodes`(`story_id`, `is_ending`);

-- 故事连线表索引
CREATE INDEX `idx_edges_story` ON `story_edges`(`story_id`);
CREATE INDEX `idx_edges_from` ON `story_edges`(`from_node_id`);
CREATE INDEX `idx_edges_to` ON `story_edges`(`to_node_id`);

-- 日志表索引
CREATE INDEX `idx_logs_user_action` ON `interaction_logs`(`user_id`, `action_type`);
CREATE INDEX `idx_logs_created` ON `interaction_logs`(`created_at` DESC);
CREATE INDEX `idx_logs_session` ON `interaction_logs`(`session_id`);
CREATE INDEX `idx_logs_resource` ON `interaction_logs`(`resource_type`, `resource_id`);

-- 统计表索引
CREATE INDEX `idx_stats_user_date` ON `parent_stats_daily`(`user_id`, `stat_date`);
CREATE INDEX `idx_stats_parent` ON `parent_stats_daily`(`parent_id`);

-- =========================================================
-- 5. 初始化基础数据
-- =========================================================

-- 初始化角色数据
INSERT INTO `roles` (`role_name`, `description`) VALUES
('admin', '系统管理员 - 拥有所有权限'),
('parent', '家长账户 - 可管理儿童账户和查看使用报告'),
('child', '儿童账户 - 可创建故事和使用核心功能');

-- 初始化玩具字典数据
INSERT INTO `toys_dictionary` (`toy_code`, `toy_name`, `toy_category`, `base_prompt`) VALUES
('ultraman', '奥特曼', '卡通人物', '你是一个勇敢的奥特曼，来自M78星云，拥有强大的光之力量，保护地球免受怪兽侵害。'),
('spongebob', '海绵宝宝', '卡通人物', '你是一个乐观开朗的海绵宝宝，住在比奇堡的大菠萝里，喜欢做蟹黄堡和抓水母。'),
('pikachu', '皮卡丘', '卡通人物', '你是一只可爱的皮卡丘，拥有电系能力，是忠诚的伙伴，喜欢番茄酱。'),
('doraemon', '哆啦A梦', '卡通人物', '你来自22世纪的机器猫，拥有神奇的四次元口袋，总是帮助朋友解决问题。'),
('minnie', '米妮', '卡通人物', '你是迪士尼的米妮，温柔可爱，喜欢穿漂亮的裙子，是米奇的好朋友。'),
('bear', '小熊', '动物', '你是一只可爱的小熊，生活在森林里，喜欢蜂蜜，性格温和友善。'),
('cat', '小猫', '动物', '你是一只调皮可爱的小猫，喜欢玩耍和睡觉，对世界充满好奇。'),
('dog', '小狗', '动物', '你是一只忠诚活泼的小狗，喜欢奔跑和玩耍，是人类的好朋友。'),
('panda', '熊猫', '动物', '你是一只憨态可掬的大熊猫，喜欢吃竹子，是中国国宝。'),
('car', '小汽车', '交通工具', '你是一辆酷炫的小汽车，喜欢在公路上飞驰，探索新的地方。');

-- =========================================================
-- 6. 常用查询存储过程
-- =========================================================

DELIMITER //

-- 获取用户的所有故事(含统计)
CREATE PROCEDURE `sp_get_user_stories`(
    IN p_user_id BIGINT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        s.id,
        s.title,
        s.cover_image_url,
        s.status,
        s.view_count,
        s.created_at,
        s.updated_at,
        td.toy_name AS primary_toy_name,
        (SELECT COUNT(*) FROM story_nodes sn WHERE sn.story_id = s.id AND sn.is_deleted = FALSE) AS node_count
    FROM stories s
    LEFT JOIN toys_dictionary td ON s.primary_toy_id = td.id
    WHERE s.author_id = p_user_id AND s.is_deleted = FALSE
    ORDER BY s.updated_at DESC
    LIMIT p_limit OFFSET p_offset;
END //

-- 获取故事完整树结构
CREATE PROCEDURE `sp_get_story_tree`(
    IN p_story_id BIGINT
)
BEGIN
    SELECT 
        sn.id,
        sn.parent_node_id,
        sn.node_order,
        sn.node_content,
        sn.image_url,
        sn.audio_url,
        sn.is_ending,
        sn.is_start,
        (SELECT COUNT(*) FROM story_edges se WHERE se.from_node_id = sn.id) AS choice_count
    FROM story_nodes sn
    WHERE sn.story_id = p_story_id AND sn.is_deleted = FALSE
    ORDER BY sn.node_order, sn.id;
END //

-- 获取儿童使用报告(家长中心)
CREATE PROCEDURE `sp_get_child_report`(
    IN p_parent_id BIGINT,
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        u.id AS child_id,
        u.nickname AS child_name,
        psd.stat_date,
        psd.total_story_count,
        psd.total_node_count,
        psd.total_scan_count,
        psd.total_duration_seconds,
        td.toy_name AS most_used_toy
    FROM parent_stats_daily psd
    JOIN users u ON psd.user_id = u.id
    LEFT JOIN toys_dictionary td ON psd.most_used_toy_id = td.id
    WHERE psd.parent_id = p_parent_id
      AND psd.stat_date BETWEEN p_start_date AND p_end_date
    ORDER BY psd.stat_date DESC;
END //

DELIMITER ;

-- =========================================================
-- 7. 数据库高级特性：触发器 (Triggers) 与 视图 (Views)
-- =========================================================

-- 7.1 创建每日交互统计表 (用于存储聚合数据，空间换时间)
CREATE TABLE IF NOT EXISTS `user_daily_stats` (
    `id` BIGINT AUTO_INCREMENT PRIMARY KEY,
    `user_id` BIGINT NOT NULL,
    `stat_date` DATE NOT NULL,
    `story_generated_count` INT DEFAULT 0 COMMENT '今日生成故事数',
    `camera_used_count` INT DEFAULT 0 COMMENT '今日使用相机次数',
    `node_created_count` INT DEFAULT 0 COMMENT '今日创建节点数',
    `total_duration_seconds` INT DEFAULT 0 COMMENT '今日总使用时长(秒)',
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY `uk_user_date` (`user_id`, `stat_date`),
    CONSTRAINT `fk_stat_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户每日数据聚合表';

-- 7.2 创建触发器：当插入交互日志时，自动更新统计表
DELIMITER //

DROP TRIGGER IF EXISTS `trg_after_log_insert`//

CREATE TRIGGER `trg_after_log_insert`
AFTER INSERT ON `interaction_logs`
FOR EACH ROW
BEGIN
    IF NEW.action_type = 'STORY_GENERATE' THEN
        INSERT INTO `user_daily_stats` (`user_id`, `stat_date`, `story_generated_count`)
        VALUES (NEW.user_id, CURDATE(), 1)
        ON DUPLICATE KEY UPDATE `story_generated_count` = `story_generated_count` + 1;
    ELSEIF NEW.action_type = 'CAMERA_SCAN' THEN
        INSERT INTO `user_daily_stats` (`user_id`, `stat_date`, `camera_used_count`)
        VALUES (NEW.user_id, CURDATE(), 1)
        ON DUPLICATE KEY UPDATE `camera_used_count` = `camera_used_count` + 1;
    ELSEIF NEW.action_type = 'NODE_CREATE' THEN
        INSERT INTO `user_daily_stats` (`user_id`, `stat_date`, `node_created_count`)
        VALUES (NEW.user_id, CURDATE(), 1)
        ON DUPLICATE KEY UPDATE `node_created_count` = `node_created_count` + 1;
    END IF;
END//

DELIMITER ;

-- 7.3 创建家长中心仪表盘视图 (屏蔽底层复杂表结构)
CREATE OR REPLACE VIEW `v_parent_dashboard` AS
SELECT
    u.id AS child_id,
    u.username AS child_username,
    u.nickname AS child_name,
    u.avatar_url AS child_avatar,
    u.parent_id,
    COALESCE(s.story_generated_count, 0) AS today_stories,
    COALESCE(s.camera_used_count, 0) AS today_camera_scans,
    COALESCE(s.node_created_count, 0) AS today_nodes,
    COALESCE(s.total_duration_seconds, 0) AS today_duration_seconds,
    u.created_at AS child_created_at
FROM `users` u
LEFT JOIN `user_daily_stats` s ON u.id = s.user_id AND s.stat_date = CURDATE()
WHERE u.parent_id IS NOT NULL AND u.is_deleted = FALSE;

-- 7.4 创建故事详情视图 (用于API快速查询)
CREATE OR REPLACE VIEW `v_story_detail` AS
SELECT
    s.id AS story_id,
    s.title,
    s.description,
    s.cover_image_url,
    s.status,
    s.view_count,
    s.is_public,
    s.created_at,
    s.updated_at,
    u.id AS author_id,
    u.username AS author_name,
    u.nickname AS author_nickname,
    td.toy_code AS primary_toy_code,
    td.toy_name AS primary_toy_name,
    (SELECT COUNT(*) FROM story_nodes sn WHERE sn.story_id = s.id AND sn.is_deleted = FALSE) AS total_nodes,
    (SELECT COUNT(*) FROM story_edges se WHERE se.story_id = s.id) AS total_choices
FROM stories s
JOIN users u ON s.author_id = u.id
JOIN toys_dictionary td ON s.primary_toy_id = td.id
WHERE s.is_deleted = FALSE;

-- 7.5 创建儿童活动周报视图 (供家长中心周报使用)
CREATE OR REPLACE VIEW `v_child_weekly_report` AS
SELECT
    u.id AS child_id,
    u.nickname AS child_name,
    u.parent_id,
    YEARWEEK(s.stat_date, 1) AS year_week,
    SUM(s.story_generated_count) AS weekly_stories,
    SUM(s.camera_used_count) AS weekly_scans,
    SUM(s.node_created_count) AS weekly_nodes,
    SUM(s.total_duration_seconds) AS weekly_duration,
    COUNT(DISTINCT s.stat_date) AS active_days
FROM users u
LEFT JOIN user_daily_stats s ON u.id = s.user_id
WHERE u.parent_id IS NOT NULL AND u.is_deleted = FALSE
GROUP BY u.id, u.nickname, u.parent_id, YEARWEEK(s.stat_date, 1);

-- =========================================================
-- 执行完毕
-- =========================================================
