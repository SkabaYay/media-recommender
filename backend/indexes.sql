-- Indexes for the genre/tag link tables.
-- Without these, every lookup of an album's genres or tags reads ~3M rows.
-- Safe to run more than once.

-- "Which genres/tags does album X have?"  (genre/tag lists, metadata endpoint)
CREATE INDEX IF NOT EXISTS idx_rgg_rg_genre ON release_group_genres (release_group_id, genre_id);
CREATE INDEX IF NOT EXISTS idx_rgt_rg_tag   ON release_group_tags   (release_group_id, tag_id);

-- "Which albums have genre/tag Y?"  (candidate scoring in /get-recommendations)
CREATE INDEX IF NOT EXISTS idx_rgg_genre_rg ON release_group_genres (genre_id, release_group_id);
CREATE INDEX IF NOT EXISTS idx_rgt_tag_rg   ON release_group_tags   (tag_id, release_group_id);

-- Refresh planner statistics so Postgres uses the new indexes
ANALYZE release_group_genres;
ANALYZE release_group_tags;
