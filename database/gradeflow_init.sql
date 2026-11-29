-- ============================================================================
-- GradeFlow 班级成绩管理系统 · MySQL 8 初始化脚本
--
-- 隔离策略：
--   1. 使用独立数据库 gradeflow_db；
--   2. 所有表统一使用 gf_ 前缀；
--   3. 应用使用独立数据库账号 gradeflow_local_app，只拥有本库的 DML 权限。
--
-- 适用环境：MySQL 8.0.16+（CHECK 约束需要 8.0.16 及以上）
-- 执行方式：mysql --default-character-set=utf8mb4 -u root -p < gradeflow_init.sql
-- 注意：脚本只创建/初始化自己的数据库和 gf_ 表，不删除、不修改其他数据库。
-- ============================================================================

SET NAMES utf8mb4;
SET time_zone = '+08:00';

CREATE DATABASE IF NOT EXISTS gradeflow_db
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE gradeflow_db;

-- --------------------------------------------------------------------------
-- 班级：当前系统服务于一个班级，同时为以后扩展多班级保留外键关系。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_classes (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    school_name VARCHAR(80) NOT NULL,
    class_name VARCHAR(80) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_classes_name (school_name, class_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 考试：term_name 保存学年/学期，is_current 标记当前展示的考试。
-- 本项目读取 class_id 下 is_current = 1 的考试；当前只有一个演示班级，
-- 因此初始化数据中只保留一场当前考试。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_exams (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    class_id INT UNSIGNED NOT NULL,
    name VARCHAR(80) NOT NULL,
    term_name VARCHAR(80) NOT NULL,
    is_current TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_exams_class_name (class_id, name, term_name),
    KEY idx_gf_exams_class_current (class_id, is_current),
    CONSTRAINT fk_gf_exams_class
        FOREIGN KEY (class_id) REFERENCES gf_classes (id)
        ON DELETE CASCADE,
    CONSTRAINT chk_gf_exams_current CHECK (is_current IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 科目：统一六科，sort_order 控制页面展示顺序，tone 控制前端的科目颜色。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_subjects (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(40) NOT NULL,
    full_score SMALLINT UNSIGNED NOT NULL DEFAULT 100,
    tone VARCHAR(20) NOT NULL DEFAULT 'indigo',
    sort_order SMALLINT UNSIGNED NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_subjects_code (code),
    CONSTRAINT chk_gf_subjects_full_score CHECK (full_score > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 学生：student_no 同时作为学生登录账号，因此全局唯一。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_students (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    class_id INT UNSIGNED NOT NULL,
    student_no VARCHAR(20) NOT NULL,
    name VARCHAR(40) NOT NULL,
    gender CHAR(1) NOT NULL,
    status VARCHAR(12) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_students_no (student_no),
    KEY idx_gf_students_class (class_id),
    CONSTRAINT fk_gf_students_class
        FOREIGN KEY (class_id) REFERENCES gf_classes (id)
        ON DELETE CASCADE,
    CONSTRAINT chk_gf_students_gender CHECK (gender IN ('男', '女')),
    CONSTRAINT chk_gf_students_status CHECK (status IN ('ACTIVE', 'INACTIVE'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 登录账号：教师 student_id 为空；学生的账号通过 student_id 唯一关联。
-- 删除学生时，其账号随之删除。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_users (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    username VARCHAR(40) NOT NULL,
    password_hash VARCHAR(128) NOT NULL,
    password_salt VARCHAR(64) NOT NULL,
    role VARCHAR(16) NOT NULL,
    display_name VARCHAR(40) NOT NULL,
    student_id INT UNSIGNED NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_users_username (username),
    UNIQUE KEY uk_gf_users_student (student_id),
    CONSTRAINT fk_gf_users_student
        FOREIGN KEY (student_id) REFERENCES gf_students (id)
        ON DELETE CASCADE,
    CONSTRAINT chk_gf_users_role CHECK (role IN ('TEACHER', 'STUDENT'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 成绩：一名学生、一场考试、一个科目最多一条记录。
-- 0–100 分的业务范围同时由数据库 CHECK 约束兜底。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_scores (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    exam_id INT UNSIGNED NOT NULL,
    student_id INT UNSIGNED NOT NULL,
    subject_id INT UNSIGNED NOT NULL,
    score DECIMAL(5, 1) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uk_gf_scores_exam_student_subject (exam_id, student_id, subject_id),
    KEY idx_gf_scores_student (student_id),
    KEY idx_gf_scores_exam_subject (exam_id, subject_id),
    CONSTRAINT fk_gf_scores_exam
        FOREIGN KEY (exam_id) REFERENCES gf_exams (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_gf_scores_student
        FOREIGN KEY (student_id) REFERENCES gf_students (id)
        ON DELETE CASCADE,
    CONSTRAINT fk_gf_scores_subject
        FOREIGN KEY (subject_id) REFERENCES gf_subjects (id)
        ON DELETE RESTRICT,
    CONSTRAINT chk_gf_scores_range CHECK (score >= 0 AND score <= 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- --------------------------------------------------------------------------
-- 操作日志：不绑定用户外键，用户删除后历史记录仍可保留。
-- --------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS gf_activity_logs (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    actor VARCHAR(40) NOT NULL,
    action VARCHAR(80) NOT NULL,
    detail VARCHAR(255) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    PRIMARY KEY (id),
    KEY idx_gf_activity_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ============================================================================
-- 初始演示数据（INSERT IGNORE 使脚本可重复执行，不会覆盖已有业务数据）
-- ============================================================================

INSERT IGNORE INTO gf_classes (id, school_name, class_name)
VALUES (1, '明德中学', '高一（3）班');

INSERT IGNORE INTO gf_exams (id, class_id, name, term_name, is_current)
VALUES (1, 1, '综合测评', '2026—2027 学年 · 第一学期', 1);

INSERT IGNORE INTO gf_subjects (id, code, name, full_score, tone, sort_order) VALUES
    (1, 'chinese',   '语文', 100, 'indigo', 1),
    (2, 'math',      '数学', 100, 'mint',   2),
    (3, 'english',   '英语', 100, 'amber',  3),
    (4, 'physics',   '物理', 100, 'violet', 4),
    (5, 'chemistry', '化学', 100, 'sky',    5),
    (6, 'biology',   '生物', 100, 'coral',  6);

INSERT IGNORE INTO gf_students (id, class_id, student_no, name, gender, status) VALUES
    (1,  1, '20250101', '陈星野', '男', 'ACTIVE'),
    (2,  1, '20250102', '林知夏', '女', 'ACTIVE'),
    (3,  1, '20250103', '周屿',   '男', 'ACTIVE'),
    (4,  1, '20250104', '苏晚晴', '女', 'ACTIVE'),
    (5,  1, '20250105', '顾南川', '男', 'ACTIVE'),
    (6,  1, '20250106', '江一帆', '男', 'ACTIVE'),
    (7,  1, '20250107', '沈书宜', '女', 'ACTIVE'),
    (8,  1, '20250108', '陆子昂', '男', 'ACTIVE'),
    (9,  1, '20250109', '唐可欣', '女', 'ACTIVE'),
    (10, 1, '20250110', '叶青',   '男', 'ACTIVE'),
    (11, 1, '20250111', '温以宁', '女', 'ACTIVE'),
    (12, 1, '20250112', '程亦辰', '男', 'ACTIVE');

-- 默认密码均为 123456，使用 PBKDF2-HMAC-SHA256 独立盐值保存。
INSERT IGNORE INTO gf_users
    (id, username, password_hash, password_salt, role, display_name, student_id)
VALUES
    (1, 'teacher', 'tEBg0YdtHApME0jhu9xrWr+p4afoR5Q6/2ZCI7WFdS8=', 'PHK7I9N4HAotqxRuxWNfjw==', 'TEACHER', '林老师', NULL),
    (2, '20250101', 'I2GEg8PEcMGu9lh0aBL4okGcJejjjUZESiES9CXL6Zc=', 'nVobeEfNqpdfBi/COuGSZg==', 'STUDENT', '陈星野', 1),
    (3, '20250102', 'N0zsm2zyZaOfIyiLWhAGHEJTn+XEHoNMGcEPAdSup7I=', 'TFSXc3wLye4LYXyihAD8cg==', 'STUDENT', '林知夏', 2),
    (4, '20250103', 'iaTwPXAeXbIbjfTRrShQ2mWFXLGvQjKshjsihbCqArQ=', 'Qnnb2OwbwYB4jCwGYcnJ4w==', 'STUDENT', '周屿', 3),
    (5, '20250104', 'PvdnHWNa20HpR9lPx2fEmyEfDWh8GCJ7e8qOjNa6jTQ=', 'YRCEEe3v3C4szkhvP1BLOQ==', 'STUDENT', '苏晚晴', 4),
    (6, '20250105', '4MAKCheTCGMNOIKe4ExPTPVsd07UD1hcgPRieuvc0lc=', 'wAiFH81Lu7S7LhGAngr0Cw==', 'STUDENT', '顾南川', 5),
    (7, '20250106', '+vErIpJOC8uycH+JW0+wx9rZsOKAUmJP7Vdqa7BrFQE=', 'P15yedoEAy2JUAbK2tmJVw==', 'STUDENT', '江一帆', 6),
    (8, '20250107', 'M9TolntMg49EZU3NwED3S88xwQmipWh07n9dQe4FU4g=', 'K1O6dqvULZ6yjte+xEwYEw==', 'STUDENT', '沈书宜', 7),
    (9, '20250108', 'J+PhU57vPWJDaOdQJZDXpbf8YLbmVK/7ql7n1UDNd0w=', 'ACoyekRmA2nU4MlM/OV8Zw==', 'STUDENT', '陆子昂', 8),
    (10, '20250109', 'M0uwHoNIlZeNBA85kxIkV0G+qA+nyr/Juc5+SWHWNt4=', '64tmGMuXGx181v8m2qgRoA==', 'STUDENT', '唐可欣', 9),
    (11, '20250110', 'VgZZe39OSI5KXIPZbI8HuoW86SQds0dC49s131HMyV8=', 'UczXcseKWZ4yfLyjMDGQSQ==', 'STUDENT', '叶青', 10),
    (12, '20250111', 'G8O0P8n87a4uvOr+z3r29qhIWZwV4KmxoxZvNSOT69o=', 'PK5Qmka9QGZOVxopWQwc5w==', 'STUDENT', '温以宁', 11),
    (13, '20250112', 'Jny6qFPHiXp0VxN1YXBoJSvcOrL09kOsTmor4TYXMzc=', 'khFfLMp+PPZzTBdSC6K3Rg==', 'STUDENT', '程亦辰', 12);

INSERT IGNORE INTO gf_scores (exam_id, student_id, subject_id, score) VALUES
    (1, 1, 1, 86.0), (1, 1, 2, 95.0), (1, 1, 3, 92.0), (1, 1, 4, 88.0), (1, 1, 5, 84.0), (1, 1, 6, 90.0),
    (1, 2, 1, 94.0), (1, 2, 2, 88.0), (1, 2, 3, 96.0), (1, 2, 4, 90.0), (1, 2, 5, 89.0), (1, 2, 6, 93.0),
    (1, 3, 1, 78.0), (1, 3, 2, 82.0), (1, 3, 3, 74.0), (1, 3, 4, 68.0), (1, 3, 5, 72.0), (1, 3, 6, 80.0),
    (1, 4, 1, 92.0), (1, 4, 2, 76.0), (1, 4, 3, 89.0), (1, 4, 4, 85.0), (1, 4, 5, 83.0), (1, 4, 6, 87.0),
    (1, 5, 1, 65.0), (1, 5, 2, 58.0), (1, 5, 3, 72.0), (1, 5, 4, 61.0), (1, 5, 5, 55.0), (1, 5, 6, 68.0),
    (1, 6, 1, 74.0), (1, 6, 2, 81.0), (1, 6, 3, 69.0), (1, 6, 4, 77.0), (1, 6, 5, 73.0), (1, 6, 6, 76.0),
    (1, 7, 1, 88.0), (1, 7, 2, 91.0), (1, 7, 3, 85.0), (1, 7, 4, 82.0), (1, 7, 5, 86.0), (1, 7, 6, 84.0),
    (1, 8, 1, 56.0), (1, 8, 2, 49.0), (1, 8, 3, 62.0), (1, 8, 4, 53.0), (1, 8, 5, 58.0), (1, 8, 6, 47.0),
    (1, 9, 1, 96.0), (1, 9, 2, 93.0), (1, 9, 3, 98.0), (1, 9, 4, 91.0), (1, 9, 5, 94.0), (1, 9, 6, 92.0),
    (1, 10, 1, 83.0), (1, 10, 2, 72.0), (1, 10, 3, 80.0), (1, 10, 4, 75.0), (1, 10, 5, 78.0), (1, 10, 6, 81.0),
    (1, 11, 1, 89.0), (1, 11, 2, 86.0), (1, 11, 3, 84.0), (1, 11, 4, 88.0), (1, 11, 5, 90.0), (1, 11, 6, 85.0),
    (1, 12, 1, 61.0), (1, 12, 2, 66.0), (1, 12, 3, 58.0), (1, 12, 4, 72.0), (1, 12, 5, 64.0), (1, 12, 6, 70.0);

INSERT IGNORE INTO gf_activity_logs (id, actor, action, detail, created_at) VALUES
    (1, '系统', '创建班级空间', '高一（3）班 · 12 名学生', NOW() - INTERVAL 1 DAY),
    (2, '系统', '导入本学期成绩', '6 个科目 · 72 条成绩已就绪', NOW() - INTERVAL 2 HOUR);

-- ============================================================================
-- 独立应用账号（只授予本库 DML 权限，不触碰其他数据库）
-- 默认密码：GradeFlow2026App
-- 如部署到其他电脑，可修改此密码，并同步修改 Database.java 或环境变量。
-- ============================================================================
CREATE USER IF NOT EXISTS 'gradeflow_local_app'@'localhost' IDENTIFIED BY 'GradeFlow2026App';
CREATE USER IF NOT EXISTS 'gradeflow_local_app'@'127.0.0.1' IDENTIFIED BY 'GradeFlow2026App';
ALTER USER 'gradeflow_local_app'@'localhost' IDENTIFIED BY 'GradeFlow2026App';
ALTER USER 'gradeflow_local_app'@'127.0.0.1' IDENTIFIED BY 'GradeFlow2026App';
GRANT SELECT, INSERT, UPDATE, DELETE ON gradeflow_db.* TO 'gradeflow_local_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON gradeflow_db.* TO 'gradeflow_local_app'@'127.0.0.1';
FLUSH PRIVILEGES;
