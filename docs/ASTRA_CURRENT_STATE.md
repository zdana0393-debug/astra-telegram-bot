# Состояние ветки 3.0 RC1

[План проверки и переноса](ASTRA_3_RELEASE.md) собран на базе 2.5.1, коммит 992da19. Подготовлены Worker, схема 0033, 359 объектов и контрольные запросы. Локально проверены SQLite и Miniflare с перехватом обращений к Telegram. Реальный Worker, D1, Stars и webhook не изменялись. Фактическую версию production нужно установить на стороне владельца.

## История предыдущих версий

---

# Фактическое состояние Astra

7 ноября 2026, Europe/Moscow. В `astra-2.4b-rewards-stars`, база `astra-2.4-economy` (готовая 2.4A), подготовлен **единый кандидат Astra2.4**. Отдельная установка 2.4A отменена решением владельца. Владелец сообщил, что staging2.3B работает, free/extended и health ready=true; Codex не проверял удалённо. Production/main/основной бот не изменялись.

Итоговый single-file `release/ASTRA_2_4_WORKER.js`: история/активность 2.4A, новая политика бонусов с будущей датой и stop, legacy/v2 реферальные договоры, XTR orders/receipts, возвраты и явный долг/погашения, support/Terms/privacy, сверка/retention. Новые бонусы и Stars по умолчанию отключены и нигде не активированы. Старые балансы/покупки/прогнозы не пересчитываются; старый канал+5 исключает новую 8; legacy-pending сохраняет 5, settled не получает 14.

0024 (4 шага) →0025 (9 шагов) → один общийJS с флагами OFF — единственный будущий порядок. 0025 заменяет старый реферальный триггер, поэтому rollback прежнимJS после неё запрещён/health503; maintenance или совместимая версия 2.4. Новые суммы идут отдельными claims+ledger, старый CHECK операций сохранён. Возврат снимает доступное, остаток становится долгом; покупки/материалы не отзываются. После /delete долг и раскрытые платёжные доказательства сохраняются. Обычные наградные права профиля сбрасываются: риск повторных регистраций описан и требует решения до активации бонусов.

Проверки и точные итоги — [ASTRA_2_4_TEST_REPORT.md](ASTRA_2_4_TEST_REPORT.md). Экономика 7/30/90, экранные ответы и местные метрики сгенерированы через fixtures, не реальных пользователей. Локальный SQLite/Node не доказывает D1 atomic behavior/квоты или Workers10msCPU. Доступ к официальным BotAPI pages из среды вернул 403; обязательна внешняя сверка и dedicated test buy/refund/recovery до Stars.

Владельцу: review, backup/restore rehearsal, ledger/legacy-pending, maintenance writer pause, Console migrations, одинJS/OFF, smoke, отдельное решение о бонусах, dedicated Telegram test environment отдельно от обычного staging, CPU/D1/1102, утверждение Terms/support/retention, затем отдельный production план. Никаких реальных счетов, remote SQL, deploy, изменений webhook/Cron/секретов или автоматического merge Codex не выполнял.


Финальный release-hardening PR#6: **511 node:test +210 legacy assertions**,0fail/skip,Node24.22.1. Цены,0025 и удаление неизменны. Исправлены бюджет Cron55→35,лишние reads,checkout deadline со schemaReady,hash range и bounded purge;усилен recovery. Официальные исходники BotAPI/Cloudflare проверены на закреплённых коммитах. Лимит одной FreeD1 — **500MB**,не 5GB;5GB относится к аккаунту. Три экономики и прозрачные защиты регистрации лишь предложены. Готовность OFF описана в RELEASE_HARDENING_REPORT и RELEASE_CHECKLIST;реальные CPU/D1/Telegram test и backup/restore владельца ещё не пройдены. Полный review недоступен через API Forbidden;обработаны семь пунктов явного запроса.
