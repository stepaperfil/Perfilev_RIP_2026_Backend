# TCO API · Tauri и CLIP

Основа – версия dz-indexes. Используется та же база tco_indexes, Redis и MinIO. В новой версии порт API 8083. Старую ветку dz-indexes можно запускать отдельно на 8082.

## Обновление существующей базы

В PowerShell из папки tco-backend при запущенном Docker Desktop выполните

```powershell
docker start tco-postgres tco-redis tco-minio
$env:POSTGRES_DB = 'tco_indexes'
$env:PORT = '8083'
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Get-Content scripts/guest.sql -Raw -Encoding UTF8 | docker exec -i tco-postgres psql -U tco -d tco_indexes
go run ./cmd/tcoApp
```

Скрипт добавляет description_en VARCHAR(100) в life_cycle_stages и заполняет только пустые описания опубликованных этапов. При первичном развёртывании создайте базу, выполните миграции и seed-indexes.sql до guest.sql.

## API

GET /api/life_cycle_stages поддерживает max_price_per_unit, page, limit. В режиме clip=true отбор по цене выполняется до группировки, затем возвращается карточка с наименьшим id на каждое уникальное описание. Лимит страницы в этом режиме не применяется. На клиенте выполняется ранжирование по фото. GET /api/life_cycle_stages/feed?id=1 возвращает карточку. При публикации требуется description_en на английском языке длиной 50–100 символов.

План индексированного запроса можно проверить скриптом scripts/compare-stage-index.sql. Интерактивная документация доступна по пути /swagger/index.html.
