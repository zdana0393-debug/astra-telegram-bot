# Астра 3.0 · кандидат RC1

Telegram-бот на Cloudflare Workers и D1. В этой ветке собраны прогноз дня, Луна, Таро, личные анкеты, натальная карта, коллекция и экономика пыли.

**[Ежедневный подарок 5–6 ✨ · схема 0037](docs/ASTRA_3_ECONOMY.md)** · [Worker 0037](release/ASTRA_3_DAILY.js) · [Контрольные суммы](release/ASTRA_3_DAILY.json). Устанавливается поверх 0036. Сумма видна в «Баланс и бонусы» → «Подарок дня».

**[Подарки, новые пакеты Stars и цены · схема 0036](docs/ASTRA_3_ECONOMY.md)** · [Worker 0036](release/ASTRA_3_REWARDS.js) · [Контрольные суммы](release/ASTRA_3_REWARDS.json). Устанавливается поверх 0035. Клавиатуру можно обновить командой `/start`.

[Предыдущая схема 0035](docs/ASTRA_3_ECONOMY.md#переход-с-0034-на-0035) · [Worker 0035](release/ASTRA_3_FRIENDLY.js) · [Контрольные суммы](release/ASTRA_3_FRIENDLY.json). Обновляет только 0034.

**[Шифрование личных данных, ключ и возврат к предыдущей версии](docs/ASTRA_3_VAULT.md)** · [Worker для схемы 0034](release/ASTRA_3_VAULT.js) · [Контрольная сумма](release/ASTRA_3_VAULT.json). Для перехода с 0033 нужны отдельный секрет и перенос записей. Сборки для разных схем невзаимозаменяемы.

**[Начните с инструкции по проверке и обновлению](docs/ASTRA_3_RELEASE.md)** · [Worker для схемы 0033](release/ASTRA_3_WORKER.js) · [Контрольные суммы](release/ASTRA_3_MANIFEST.json) · [Паспорт проекта](docs/ASTRA_3_0_SPEC_v0_2.md)

Обновление рассчитано на полную схему 2.5.1. Для ранних версий нужен промежуточный переход. Отдельно описаны [личные данные](docs/ASTRA_3_STORAGE.md), [астрономические расчёты](docs/ASTRA_3_SKY.md) и [изображения](docs/ASTRA_3_ART.md).

## Архив заметок 2.x

---

> Текущие локальные исправления Astra 2.5.1 / PR №8: [инструкция Windows](review/astra251/README.md) · [проверки и ограничения](review/astra251/REPORT.md). Production и реальные Stars этим пакетом не изменяются.

# Astra 2.1 — подготовка обновления (без деплоя)

**Это рабочая копия кода Astra 2.0 для подготовки безопасного обновления 2.1. Она не связана автоматически с рабочим Cloudflare Worker.**

## В каком порядке читать

1. `00_НАЧНИ_ЗДЕСЬ.md` — базовая инструкция.
2. `01_CODEX_ЗАДАНИЕ_ASTRA_2_1.md` — полный запрос для Codex. Использовать целиком.
3. `docs/ASTRA_2_1_АУДИТ_И_ПЛАН.md` — известные проблемы текущей версии.
4. `src/01_ASTRA_V2.js` — существующий исходник, с которого начинаем.
5. `docs/ASTRA_3_0_SPEC_v0_2.md` — задумка будущих версий, **не** уже готовые функции.

## Локальные тесты

С Node.js 22+ выполнить из корня репозитория:

```bash
node --experimental-sqlite src/03_LOCAL_TEST.mjs
```

Для этой задачи достаточно локальных тестов. Токены, D1 и интернет-доступ к Telegram **не нужны**. Codex создаёт новую схему и проверяет её на локальных фиктивных данных.

## Правила безопасности

- **Никакого деплоя, миграций на живой D1, вызовов `setWebhook`, реальных платежей или доступа к живому боту.**
- Не записывать секреты в GitHub, документацию, скриншоты или сообщения чата.
- Настоящие `ASTRA_BOT_TOKEN`, `ASTRA_WEBHOOK_SECRET`, `ASTRA_ADMIN_KEY` остаются в Cloudflare Workers Secrets.
- Binding `DB` — привязка D1 в Cloudflare, а не переменная для Codex.
- Не создавать здесь публичных `.env` с реальными значениями, даже если GitHub-репозиторий приватный.
- Использовать ветку / pull request для правок Codex; проверять diff и тесты до объединения.

## Кандидат Astra 2.1

Локальная реализация: `release/ASTRA_2_1_WORKER.js`. Исходный `src/` сохранён как снимок 2.0. Полный запуск тестов: `sh scripts/test.sh` (Node.js 22+).

Перед любым будущим внедрением прочитать:

- [Аудит](docs/ASTRA_2_1_AUDIT.md)
- [Миграция, staging и откат](docs/ASTRA_2_1_MIGRATION.md)
- [Порядок ручного внедрения](docs/ASTRA_2_1_DEPLOY_FOR_BEGINNER.md)
- [Release notes](docs/ASTRA_2_1_RELEASE_NOTES.md)
- [Фактическое локальное состояние](docs/ASTRA_CURRENT_STATE.md)

Это кандидат для ревью, не опубликованная версия. `/activate` в кандидате отключён; webhook сохраняется. Старый Worker 2.0 нельзя запускать поверх новых триггеров: безопасная пауза/откат — `release/ASTRA_2_1_MAINTENANCE.js`. Миграция только после backup и остановки writers.

## Astra 2.2 — оболочка только для staging

Готовый single-file: `release/ASTRA_2_2_WORKER.js`, база — кандидат 2.1. Тестовая цель: **astra-staging-21-worker**, binding **DB → astra-staging-21**. Production Astra 2.0 не менять. Запуск всех прежних и новых тестов: `sh scripts/test-2.2.sh` (Node.js 22+; проверено на 24.22.1).

- [Архитектура и инварианты](docs/ASTRA_2_2_ARCHITECTURE.md)
- [Что изменилось](docs/ASTRA_2_2_CHANGELOG.md)
- [Установка через Dashboard, SQL-шаги и откат на staging](docs/ASTRA_2_2_STAGING_GUIDE.md)
- [Тестовый отчёт и ограничения](docs/ASTRA_2_2_TEST_REPORT.md)

Миграция `migrations/0022_shell.sql` идёт только поверх полной 2.1. Для D1 Console подготовлены четыре небольших файла `migrations/0022_steps/`. Применение выполняет владелец после backup/ревью. Код не деплоился и не меняет webhook. На тестовом Worker задать **Text BOT_USERNAME** — фактический username тестового бота без @. Новая оболочка не меняет цены/бонусы и бесплатное число дня; будущие сервисы показаны как «в подготовке».

## Astra 2.3, этап A — редактура для ревью

Новый самостоятельный файл: `release/ASTRA_2_3_EDITORIAL_WORKER.js`. Он основан на 2.2 и меняет пользовательскую прозу, не SQL, callback_data, денежные операции или алгоритм числа дня. Миграций нет; уже сохранённые расклады не переписываются. Версия 2.2 сохранена.

- [Редакционное ревью: прежде → после, все разделы и FAQ](docs/ASTRA_2_3_EDITORIAL_REVIEW.md)
- [Тестовый отчёт](docs/ASTRA_2_3_EDITORIAL_TEST_REPORT.md)
- [Проверка и возможная ручная установка только на staging](docs/ASTRA_2_3_EDITORIAL_STAGING.md)

Полный локальный запуск: `sh scripts/test-2.3-editorial.sh` (Node.js 22+; проверено на 24.22.1). Сначала выполняется прежняя регрессия 2.2, затем тот же набор на editorial Worker и новые текстовые проверки. Никакого автоматического деплоя, миграции, изменения webhook/Cron или публикации production. Полный движок прогнозов и новые платные функции — отдельные последующие задачи после утверждения стиля.

## Astra 2.3B — полный дневной движок, кандидат для staging

Готовый один файл: `release/ASTRA_2_3B_WORKER.js`. Поддерживаемые исходники: `data/forecast/catalog.v1.json`, `src/forecast/`; сборка Node core: `node scripts/build-2.3b.mjs`. Полная локальная проверка: `sh scripts/test-2.3b.sh` (Node 22+, проверено на 24.22.1).

- [Архитектура, каталог, D1-инварианты и оценка хранения](docs/ASTRA_2_3B_ARCHITECTURE.md)
- [Реальные 12+4+2 образца](docs/ASTRA_2_3B_EDITORIAL_SAMPLES.md)
- [Тесты, сравнение с e9cff2b и ограничения повторяемости](docs/ASTRA_2_3B_TEST_REPORT.md)
- [Пошаговая инструкция только для тестового Cloudflare](docs/ASTRA_2_3B_STAGING_GUIDE.md)

Бесплатный прогноз полный; единый расширенный пакет стоит 4 ✨ на профиль и московскую дату. Число дня/прежние цены и бонусы сохранены. Кэш и оплаченные снимки не перегенерируются после обновления версии. Для будущей ручной проверки подготовлены `migrations/0023_forecast.sql`, семь небольших файлов `migrations/0023_steps/` и `scripts/check_integrity_2_3b.sql`; Codex не применял их на Cloudflare. Новая обычная Text variable `ASTRA_FORECAST_START_DAY` должна задавать следующую московскую дату, иначе health/webhook намеренно дают 503. Не запускать миграции/деплой и не менять webhook автоматически. Production и main не затрагивать.

Редакционный hardening PR #4 заменяет 144 универсальных блока на 192 трактовки стихий, 216 ракурсов знаков и 54 модальностей. Версии, платёж 4 ✨, SQL 0023 и кэш сохранены. Аудит сравнивает абзацы, окна 30/90 дней и лексическую близость с e9cff2b; сокращение точных повторов не означает отсутствия смысловых повторов. Локальные тесты не подтверждают CPU Workers Free или D1-квоты. До повторного ревью не развёртывать даже staging.

## Astra 2.4A — история пыли и активные дни, кандидат для review

Ветка `astra-2.4-economy`, база 2.3B. Готовый single-file **release/ASTRA_2_4A_WORKER.js**; поддерживаемые модули `src/economy/`, сборка `node scripts/build-2.4a.mjs`. Полная регрессия **sh scripts/test-2.4a.sh** (Node 22+, проверено на 24.22.1): вся 2.0–2.3B и новые проверки, 331 node:test + 180 legacy assertions.

- [Архитектура, финансовые инварианты и будущая 2.4B](docs/ASTRA_2_4A_ARCHITECTURE.md)
- [Экранные примеры и 24 финансовые записи](docs/ASTRA_2_4A_HISTORY_EXAMPLES.md)
- [Тестовый отчёт, D1/CPU оценки и ограничения](docs/ASTRA_2_4A_TEST_REPORT.md)
- [Порядок будущей ручной установки и отката](docs/ASTRA_2_4A_STAGING_GUIDE.md)

12 записей на страницу, безопасное листание собственного ledger и экономическое досье. Активные даты/серии/этапы 3/7/30 не дают новых наград. Текущие цены/бонусы и версии/снимки прогнозов сохранены. `migrations/0024_activity_history.sql`, четыре файла `migrations/0024_steps/` и `scripts/check_integrity_2_4a.sql` подготовлены локально, на D1 не выполнялись. Stars и новая экономика не включены.

Владелец подтвердил работающую staging 2.3B, free/extended и ready=true. Перед 2.4A остаются review, backup/restore и ledger/реальные CPU/D1 измерения. Новых переменных/секретов не требуется, действующий ASTRA_FORECAST_START_DAY не менять. Codex не выполняет Deploy/remote SQL/webhook/Cron/production изменения; main автоматически не объединять.

## Astra 2.4 — единый кандидат 2.4A + 2.4B

**2.4A отдельно не устанавливается.** Рабочая ветка `astra-2.4b-rewards-stars`, база `astra-2.4-economy`. Общий [release/ASTRA_2_4_WORKER.js](release/ASTRA_2_4_WORKER.js) собирается `node scripts/build-2.4.mjs`, полная локальная регрессия — `sh scripts/test-2.4.sh` (Node22+, проверено24.22.1). Источники добавлений: `src/rewards/`, `src/payments/`; 2.4A/2.3B остаются базовыми слоями сборки.

Подготовлены новая политика бонусов, договоры рефералов, магазин XTR, однократные receipts, возвраты/явный долг и сверка. **Новые бонусы и Stars OFF по умолчанию**; установка не пересчитывает старые балансы. Таро3/extended4/GPT6+5, бесплатный прогноз/число и сохранённые результаты остаются.

- [Архитектура и инварианты](docs/ASTRA_2_4_ARCHITECTURE.md)
- [Полный отчёт и оставшиеся ограничения](docs/ASTRA_2_4_TEST_REPORT.md)
- [Единая пошаговая инструкция staging → production](docs/ASTRA_2_4_STAGING_GUIDE.md)
- [Поддержка, возвраты и восстановление](docs/ASTRA_2_4_PAYMENT_RUNBOOK.md)
- [Симуляция7/30/90 и риск повторной регистрации](docs/ASTRA_2_4_ECONOMY_SIMULATION.md)
- [Прямые ответы Worker: экраны и чеки](docs/ASTRA_2_4_UI_EXAMPLES.md)

Миграции: прежняя0024 (4 Console-файла), затем [0025](migrations/0025_rewards_stars.sql) (9 файлов `migrations/0025_steps/`). Контроль — [read-only integrity SQL](scripts/check_integrity_2_4.sql). После0025 старый JS намеренно не готов: откат только maintenance/совместимое исправление2.4, не установка2.4A. Обычный staging-бот не является dedicated Telegram test environment и способен выставить реальные счета; реальные commerce/CPU/D1 проверки, Terms/support/retention и принятие риска /delete — отдельные gates владельца. В этой разработке не выполнялись remote SQL, deploy, invoices, webhook/секреты или merge.


Финальный release-hardening единой2.4: [отчёт](docs/ASTRA_2_4_RELEASE_HARDENING_REPORT.md), [checklist установки и восстановления](docs/ASTRA_2_4_RELEASE_CHECKLIST.md), [бюджет Free/протокол измерений](docs/ASTRA_2_4_PLATFORM_BUDGET.md), [три варианта экономики](docs/ASTRA_2_4_ECONOMY_OPTIONS.md), [повторная регистрация и прозрачные защиты](docs/ASTRA_2_4_REGISTRATION_ABUSE.md), [проверка официальных контрактов](docs/ASTRA_2_4_OFFICIAL_CONTRACT_AUDIT.md). Полная регрессия **511 node:test +210 legacy assertions**. Награды/StarsOFF,ставки и удаление не менялись; реальная платформенная приёмка ещё не выполнена. **500MB на одну FreeD1**,5GB на аккаунт; холодныйCron8знаков снижен55→35D1calls. Для аварийной паузы есть `release/ASTRA_2_4_MAINTENANCE.js`,а не rollback старым обычнымWorker.
