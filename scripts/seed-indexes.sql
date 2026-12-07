\set ON_ERROR_STOP on
BEGIN;
SELECT pg_advisory_xact_lock(7568, 100500);

WITH media_pool AS MATERIALIZED (
    SELECT row_number() OVER (ORDER BY id) - 1 AS slot, image_key, video_key
    FROM life_cycle_stages
    WHERE status = 'опубликован' AND stage_position < 1000000 AND image_key <> '' AND video_key <> ''
    ORDER BY id LIMIT 5
)
INSERT INTO life_cycle_stages
    (title, description, status, image_key, video_key, price_per_unit, stage_position, created_at, formed_at, creator_id)
SELECT
    stage.name || ' №' || n,
    stage.description,
    'опубликован',
    COALESCE(media.image_key, ''),
    COALESCE(media.video_key, ''),
    20000 + (n::bigint * 16957 % 12000000),
    1000000 + n,
    CURRENT_TIMESTAMP,
    CURRENT_TIMESTAMP,
    (SELECT id FROM engineers ORDER BY (login = 'default.engineer') DESC, id LIMIT 1)
FROM generate_series(1, 100500) AS series(n)
CROSS JOIN LATERAL (
    VALUES (0, 'Плановое ТО', 'Операции регламентного обслуживания станка.'),
           (1, 'Замена комплектующих', 'Демонтаж изношенных деталей и установка новых.'),
           (2, 'Пусконаладка', 'Настройка и контрольный запуск оборудования.'),
           (3, 'Ремонт привода', 'Диагностика, восстановление и испытание привода.'),
           (4, 'Модернизация оснастки', 'Замена оснастки для новой серии изделий.')
) AS stage(kind, name, description)
LEFT JOIN media_pool AS media ON media.slot = n % 5
WHERE stage.kind = n % 5 AND NOT EXISTS (
    SELECT 1 FROM life_cycle_stages AS existing
    WHERE existing.stage_position = 1000000 + n
      AND existing.title = stage.name || ' №' || n
);
COMMIT;

ANALYZE life_cycle_stages;
SELECT count(*) AS published_stages FROM life_cycle_stages WHERE status = 'опубликован';
