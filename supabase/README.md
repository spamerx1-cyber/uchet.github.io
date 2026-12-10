# Supabase для Стройучёта

- `schema.sql` — полный снимок схемы базы (таблицы, ключи, индексы, триггеры, RLS, realtime, бакет `reports`) по состоянию на 2026-12-10, после `migration-v11`. Им можно поднять чистый проект Supabase с той же структурой.
- `functions/max-auth` — вход из мини-приложения MAX по подписанным данным запуска.
- `functions/low-stock-notify` — сообщение в MAX, когда остаток после списания опустился до минимума.

## Деплой функций

Имя (slug) функции должно совпадать с тем, как её вызывает `index.html`:

| Папка | Slug | verify_jwt | Секреты |
|---|---|---|---|
| `functions/max-auth` | `max-auth` | `false` (вызывается до входа, с публичным ключом) | `MAX_BOT_TOKEN` |
| `functions/low-stock-notify` | `low-stock-notify` | `true` | `MAX_BOT_TOKEN`, по желанию `MAX_API_HOST` |

Через CLI:

```
supabase functions deploy max-auth --no-verify-jwt --project-ref ghrxfvqqqwkeigivohoy
supabase functions deploy low-stock-notify --project-ref ghrxfvqqqwkeigivohoy
```

MAX id пользователя хранится в `app_metadata.max_id`. Её пишет только `max-auth` на сервере, а пользователь сам изменить её не может.
