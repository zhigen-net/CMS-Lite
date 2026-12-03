-- 热门标签按预先维护的关联数排序，避免每次渲染重新扫描 content_tags。
CREATE TABLE IF NOT EXISTS tag_content_counts (
  tag_id TEXT PRIMARY KEY NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
  count INTEGER NOT NULL CHECK (count > 0)
);

CREATE INDEX IF NOT EXISTS idx_tag_content_counts_rank
  ON tag_content_counts (count DESC, tag_id);

INSERT OR REPLACE INTO tag_content_counts (tag_id, count)
SELECT tag_id, COUNT(*) FROM content_tags GROUP BY tag_id;

CREATE TRIGGER IF NOT EXISTS content_tags_count_insert
AFTER INSERT ON content_tags
BEGIN
  INSERT INTO tag_content_counts (tag_id, count) VALUES (NEW.tag_id, 1)
  ON CONFLICT (tag_id) DO UPDATE SET count = count + 1;
END;

CREATE TRIGGER IF NOT EXISTS content_tags_count_delete
AFTER DELETE ON content_tags
BEGIN
  DELETE FROM tag_content_counts WHERE tag_id = OLD.tag_id AND count = 1;
  UPDATE tag_content_counts SET count = count - 1 WHERE tag_id = OLD.tag_id;
END;

CREATE TRIGGER IF NOT EXISTS content_tags_count_update
AFTER UPDATE OF tag_id ON content_tags
WHEN OLD.tag_id <> NEW.tag_id
BEGIN
  DELETE FROM tag_content_counts WHERE tag_id = OLD.tag_id AND count = 1;
  UPDATE tag_content_counts SET count = count - 1 WHERE tag_id = OLD.tag_id;
  INSERT INTO tag_content_counts (tag_id, count) VALUES (NEW.tag_id, 1)
  ON CONFLICT (tag_id) DO UPDATE SET count = count + 1;
END;

INSERT OR IGNORE INTO migrations (version, name) VALUES (14, '0014_tag_content_counts');
