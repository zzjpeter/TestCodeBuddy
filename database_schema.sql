-- database_schema.sql
-- 数据库表结构和优化脚本

-- ============================================
-- 1. 创建content_items表
-- ============================================

CREATE TABLE IF NOT EXISTS content_items (
    id VARCHAR(36) PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    
    -- 约束
    CONSTRAINT chk_title_length CHECK (LENGTH(title) <= 200),
    CONSTRAINT chk_description_length CHECK (description IS NULL OR LENGTH(description) <= 1000)
);

-- ============================================
-- 2. 创建索引以优化搜索性能
-- ============================================

-- 在title字段上创建B-tree索引（用于精确匹配和前缀搜索）
CREATE INDEX idx_title ON content_items(title);

-- 在description字段上创建B-tree索引
CREATE INDEX idx_description ON content_items(description(255));

-- 创建全文索引（用于模糊搜索）- MySQL/MariaDB
CREATE FULLTEXT INDEX idx_fulltext_title ON content_items(title);
CREATE FULLTEXT INDEX idx_fulltext_description ON content_items(description);
CREATE FULLTEXT INDEX idx_fulltext_title_description ON content_items(title, description);

-- 在created_at字段上创建索引（用于按时间排序）
CREATE INDEX idx_created_at ON content_items(created_at DESC);

-- 在updated_at字段上创建索引
CREATE INDEX idx_updated_at ON content_items(updated_at DESC);

-- 复合索引（用于多条件查询）
CREATE INDEX idx_title_created ON content_items(title, created_at DESC);

-- ============================================
-- 3. 优化的搜索查询示例
-- ============================================

-- 3.1 使用LIKE进行模糊搜索（适用于小数据量）
-- 注意：使用前缀匹配可以利用索引
SELECT id, title, description, created_at, updated_at
FROM content_items
WHERE title LIKE 'Swift%'  -- 前缀匹配，可以使用索引
   OR description LIKE 'Swift%'
ORDER BY created_at DESC
LIMIT 20 OFFSET 0;

-- 3.2 使用全文搜索（推荐，性能更好）- MySQL/MariaDB
SELECT id, title, description, created_at, updated_at,
       MATCH(title, description) AGAINST('Swift' IN NATURAL LANGUAGE MODE) AS relevance
FROM content_items
WHERE MATCH(title, description) AGAINST('Swift' IN NATURAL LANGUAGE MODE)
ORDER BY relevance DESC, created_at DESC
LIMIT 20 OFFSET 0;

-- 3.3 使用布尔模式的全文搜索（支持多关键字）
SELECT id, title, description, created_at, updated_at,
       MATCH(title, description) AGAINST('+Swift +编程' IN BOOLEAN MODE) AS relevance
FROM content_items
WHERE MATCH(title, description) AGAINST('+Swift +编程' IN BOOLEAN MODE)
ORDER BY relevance DESC
LIMIT 20 OFFSET 0;

-- 3.4 不区分大小写的搜索（使用LOWER函数）
SELECT id, title, description, created_at, updated_at
FROM content_items
WHERE LOWER(title) LIKE LOWER('%swift%')
   OR LOWER(description) LIKE LOWER('%swift%')
ORDER BY created_at DESC
LIMIT 20 OFFSET 0;

-- ============================================
-- 4. 查询性能分析
-- ============================================

-- 分析查询执行计划
EXPLAIN SELECT id, title, description
FROM content_items
WHERE MATCH(title, description) AGAINST('Swift' IN NATURAL LANGUAGE MODE);

-- 查看索引使用情况
SHOW INDEX FROM content_items;

-- ============================================
-- 5. 插入测试数据
-- ============================================

INSERT INTO content_items (id, title, description) VALUES
('1', 'Swift编程指南', '学习Swift语言的基础知识和高级特性'),
('2', 'Objective-C开发教程', '深入理解Objective-C的运行时机制'),
('3', 'macOS应用开发', '使用Cocoa框架构建原生macOS应用'),
('4', 'iOS界面设计', '创建美观且易用的iOS用户界面'),
('5', '数据库优化技巧', '提升数据库查询性能的最佳实践'),
('6', 'React Native跨平台开发', '使用React Native构建iOS和Android应用'),
('7', 'Python数据分析', '使用Python进行数据处理和可视化'),
('8', 'Docker容器化部署', '学习Docker容器技术和微服务架构'),
('9', 'Git版本控制', '掌握Git的基本操作和高级技巧'),
('10', 'TypeScript类型系统', '深入理解TypeScript的类型系统和泛型');

-- ============================================
-- 6. 性能优化建议
-- ============================================

-- 6.1 定期分析和优化表
ANALYZE TABLE content_items;
OPTIMIZE TABLE content_items;

-- 6.2 更新表统计信息
-- MySQL 8.0+
ANALYZE TABLE content_items UPDATE HISTOGRAM ON title, description;

-- 6.3 设置查询超时（防止慢查询）
SET SESSION max_execution_time = 2000; -- 2秒超时

-- 6.4 使用查询缓存（MySQL 5.7及以下版本）
-- 注意：MySQL 8.0已移除查询缓存功能
SET GLOBAL query_cache_type = ON;
SET GLOBAL query_cache_size = 67108864; -- 64MB

-- ============================================
-- 7. SQLite版本（用于本地开发）
-- ============================================

-- SQLite不支持全文索引的CREATE FULLTEXT语法
-- 需要使用FTS5虚拟表

-- 创建FTS5虚拟表
CREATE VIRTUAL TABLE IF NOT EXISTS content_items_fts USING fts5(
    id UNINDEXED,
    title,
    description,
    content=content_items,
    content_rowid=rowid
);

-- 创建触发器保持FTS表同步
CREATE TRIGGER IF NOT EXISTS content_items_ai AFTER INSERT ON content_items BEGIN
    INSERT INTO content_items_fts(rowid, id, title, description)
    VALUES (new.rowid, new.id, new.title, new.description);
END;

CREATE TRIGGER IF NOT EXISTS content_items_ad AFTER DELETE ON content_items BEGIN
    DELETE FROM content_items_fts WHERE rowid = old.rowid;
END;

CREATE TRIGGER IF NOT EXISTS content_items_au AFTER UPDATE ON content_items BEGIN
    UPDATE content_items_fts
    SET title = new.title, description = new.description
    WHERE rowid = old.rowid;
END;

-- SQLite全文搜索查询
SELECT c.id, c.title, c.description, c.created_at, c.updated_at
FROM content_items c
JOIN content_items_fts fts ON c.rowid = fts.rowid
WHERE content_items_fts MATCH 'Swift'
ORDER BY rank
LIMIT 20 OFFSET 0;

-- ============================================
-- 8. 性能监控查询
-- ============================================

-- 查看慢查询日志（需要先启用）
-- SET GLOBAL slow_query_log = 'ON';
-- SET GLOBAL long_query_time = 1; -- 超过1秒的查询记录为慢查询

-- 查看当前运行的查询
SHOW PROCESSLIST;

-- 查看表的大小和行数
SELECT 
    table_name,
    table_rows,
    ROUND(((data_length + index_length) / 1024 / 1024), 2) AS size_mb
FROM information_schema.TABLES
WHERE table_schema = DATABASE()
  AND table_name = 'content_items';
