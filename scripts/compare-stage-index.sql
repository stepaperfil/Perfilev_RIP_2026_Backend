\set ON_ERROR_STOP on
\echo С индексом цены
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, title, price_per_unit FROM life_cycle_stages
WHERE status = 'опубликован' AND price_per_unit <= 60000
ORDER BY stage_position, id LIMIT 24 OFFSET 24;

BEGIN;
DROP INDEX idx_tco_published_stage_price;
\echo Без индекса цены
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, title, price_per_unit FROM life_cycle_stages
WHERE status = 'опубликован' AND price_per_unit <= 60000
ORDER BY stage_position, id LIMIT 24 OFFSET 24;
ROLLBACK;
