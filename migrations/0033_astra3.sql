-- Astra 3.0, additive, apply once after 0032 while writers are stopped.
-- No data from an earlier version is copied, re-priced, credited or removed.
-- Check the full 0032 manifest before migration, the 3.0 manifest afterwards.
SELECT json_extract(CASE WHEN
 (SELECT count(*) FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' AND NOT (name='_cf_METADATA' AND type='table' AND sql='CREATE TABLE _cf_METADATA (
        key INTEGER PRIMARY KEY,
        value BLOB
      )'))=323
 AND EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version='storage251-v1')
 AND EXISTS(SELECT 1 FROM astra_owner251 WHERE singleton=1 AND version='owner251-v1')
 THEN '{"ok":1}' ELSE 'ASTRA3_EXPECTED_SCHEMA_0032' END,'$.ok') AS ready;

CREATE INDEX astra3_invites ON astra_bonus_referrals26(inviter,inviter_generation,status);
CREATE TABLE astra3_zones(
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE,
 zone TEXT NOT NULL CHECK(length(zone) BETWEEN 3 AND 64 AND zone NOT GLOB '*[^a-zA-Z0-9_+/-]*'),
 changed_at INTEGER NOT NULL DEFAULT(unixepoch())
);
CREATE TRIGGER astra3_zone_guard BEFORE INSERT ON astra3_zones BEGIN
 SELECT CASE WHEN NEW.changed_at<>unixepoch() OR NOT EXISTS(
  SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation
 ) THEN RAISE(ABORT,'ASTRA3_STALE') END;
END;
CREATE TRIGGER astra3_zone_change BEFORE UPDATE ON astra3_zones BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation
  OR NEW.changed_at<>unixepoch() OR OLD.changed_at+604800>unixepoch() OR NEW.zone=OLD.zone
  THEN RAISE(ABORT,'ASTRA3_ZONE_COOLDOWN') END;
END;
CREATE TRIGGER astra3_zone_keep BEFORE DELETE ON astra3_zones
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_ZONE_REQUIRED'); END;

-- A domain-separated key check, not a key or a personal identifier. The
-- first confirmed result pins it in the same transaction as the snapshot.
CREATE TABLE astra3_result_key(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),
 tag TEXT NOT NULL CHECK(length(tag)=64 AND tag NOT GLOB '*[^a-f0-9]*')
);
CREATE TRIGGER astra3_key_pin BEFORE INSERT ON astra3_result_key
 WHEN EXISTS(SELECT 1 FROM astra3_result_key)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_KEY_PINNED'); END;
CREATE TRIGGER astra3_key_update BEFORE UPDATE ON astra3_result_key
 BEGIN SELECT RAISE(ABORT,'ASTRA3_KEY_PINNED'); END;
CREATE TRIGGER astra3_key_keep BEFORE DELETE ON astra3_result_key
 BEGIN SELECT RAISE(ABORT,'ASTRA3_KEY_PINNED'); END;

-- One current questionnaire per profile. Sealing replaces the answers with the
-- quote's exact output, fingerprint and terms. No date/time input field.
CREATE TABLE astra3_drafts(
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 sign TEXT NOT NULL,
 id TEXT NOT NULL UNIQUE CHECK(length(id)=24 AND id NOT GLOB '*[^0-9a-f]*'),
 started_update INTEGER NOT NULL CHECK(typeof(started_update)='integer' AND started_update BETWEEN 0 AND 9007199254740991),
 kind TEXT NOT NULL CHECK(kind IN('portrait','pair','natal')),
 version INTEGER NOT NULL CHECK(typeof(version)='integer' AND version BETWEEN 0 AND 64),
 expires_at INTEGER NOT NULL CHECK(typeof(expires_at)='integer'),
 data TEXT NOT NULL CHECK(typeof(data)='text' AND length(CAST(data AS BLOB))<=2048 AND json_valid(data)),
 sealed INTEGER NOT NULL DEFAULT 0 CHECK(sealed IN(0,1)),
 extended INTEGER NOT NULL DEFAULT 0 CHECK(extended IN(0,1)),
 saved INTEGER NOT NULL DEFAULT 0 CHECK(saved IN(0,1)),
 price INTEGER NOT NULL DEFAULT 0 CHECK(price IN(0,8,12,14,22,55)),
 fingerprint TEXT, snapshot TEXT, correction_of TEXT, key_tag TEXT,
 CHECK((sealed=0 AND key_tag IS NULL) OR (sealed=1 AND typeof(key_tag)='text'
   AND length(key_tag)=64 AND key_tag NOT GLOB '*[^a-f0-9]*')),
 CHECK(correction_of IS NULL OR (kind='natal' AND length(correction_of)=24 AND price=0)),
 CHECK(kind<>'natal' OR extended=0),
 CHECK((sealed=0 AND extended=0 AND price=0 AND saved=0 AND fingerprint IS NULL AND snapshot IS NULL AND correction_of IS NULL)
    OR (sealed=1 AND data='{}' AND (kind='pair' OR saved=1) AND fingerprint IS NOT NULL
       AND length(fingerprint)=64 AND fingerprint NOT GLOB '*[^a-f0-9]*' AND typeof(snapshot)='text'
       AND length(snapshot) BETWEEN 1 AND 4000 AND length(CAST(snapshot AS BLOB))<=16000 AND instr(snapshot,char(0))=0))
);
CREATE INDEX astra3_draft_expiry ON astra3_drafts(expires_at);
CREATE TRIGGER astra3_draft_begin BEFORE INSERT ON astra3_drafts BEGIN
 SELECT CASE WHEN NEW.version<>0 OR NEW.sealed<>0 OR NEW.expires_at<>unixepoch()+1800
  OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
    WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign)
  THEN RAISE(ABORT,'ASTRA3_STALE') END;
 -- Commit this callback's update_id with the new draft. A failed Telegram
 -- response must not restart an answered, cancelled or completed form.
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_processed_updates WHERE update_id=NEW.started_update)
   OR EXISTS(SELECT 1 FROM astra3_drafts d WHERE d.telegram_id=NEW.telegram_id AND d.expires_at>unixepoch()
      AND d.started_update>=NEW.started_update)
   THEN RAISE(IGNORE) END;
 INSERT INTO astra_processed_updates(update_id) VALUES(NEW.started_update);
END;
CREATE TRIGGER astra3_draft_edit BEFORE UPDATE ON astra3_drafts BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation
  OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
    WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign)
  OR (NEW.sealed=1 AND EXISTS(SELECT 1 FROM astra3_result_key WHERE tag<>NEW.key_tag))
  OR NOT (
   (NEW.id<>OLD.id AND NEW.version=0 AND NEW.sealed=0 AND NEW.expires_at=unixepoch()+1800
       AND (NEW.started_update>OLD.started_update OR OLD.expires_at<=unixepoch())
       AND EXISTS(SELECT 1 FROM astra_processed_updates WHERE update_id=NEW.started_update))
   OR (NEW.id=OLD.id AND NEW.started_update=OLD.started_update AND NEW.sign=OLD.sign AND NEW.kind=OLD.kind AND OLD.sealed=0
       AND OLD.expires_at>unixepoch() AND NEW.expires_at=OLD.expires_at AND NEW.version=OLD.version+1)
  ) THEN RAISE(ABORT,'ASTRA3_STALE') END;
END;

-- The receipt itself is the purchase. A transient pair snapshot can be
-- redacted, but the HMAC and amount still prevent recharging the same inputs.
CREATE TABLE astra3_results(
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 id TEXT PRIMARY KEY NOT NULL,
 kind TEXT NOT NULL,
 version INTEGER NOT NULL,
 extended INTEGER NOT NULL,
 price INTEGER NOT NULL,
 fingerprint TEXT NOT NULL,
 snapshot TEXT,
 saved INTEGER NOT NULL CHECK(saved IN(0,1)),
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),
 expires_at INTEGER NOT NULL,
 correction_of TEXT UNIQUE,
 replay_id TEXT UNIQUE, replay_version INTEGER,
 UNIQUE(generation,kind,fingerprint,extended),
 CHECK((saved=1 AND expires_at=0 AND snapshot IS NOT NULL)
    OR (saved=0 AND kind='pair' AND expires_at>0))
);
CREATE INDEX astra3_history ON astra3_results(telegram_id,generation,created_at DESC,id DESC);
CREATE INDEX astra3_pair_expiry ON astra3_results(expires_at) WHERE saved=0 AND snapshot IS NOT NULL;

-- Read-only derivation for the current quote only. An expired correction is
-- invalid (-1), never silently converted into a full-price transaction.
CREATE VIEW astra3_quotes AS
 SELECT d.*, CASE
  WHEN d.correction_of IS NOT NULL THEN CASE WHEN d.kind='natal' AND EXISTS(
    SELECT 1 FROM astra3_results r WHERE r.id=d.correction_of AND r.generation=d.generation
     AND r.kind='natal' AND r.price=55 AND r.created_at+86400>unixepoch()
     AND r.fingerprint<>d.fingerprint AND NOT EXISTS(SELECT 1 FROM astra3_results WHERE correction_of=r.id)
   ) THEN 0 ELSE -1 END
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation AND r.kind=d.kind
      AND r.fingerprint=d.fingerprint AND r.extended=d.extended) THEN 0
  WHEN d.kind='portrait' THEN 12*d.extended
  WHEN d.kind='natal' THEN 55
  WHEN d.extended=1 THEN CASE WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=0 AND r.price=14) THEN 8 ELSE 22 END
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=1) THEN 0
  ELSE 14 END AS due
 FROM astra3_drafts d WHERE d.sealed=1 AND d.expires_at>unixepoch();

CREATE TRIGGER astra3_result_guard BEFORE INSERT ON astra3_results BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 s JOIN astra_tarot30_policy p USING(singleton)
   WHERE s.singleton=1 AND s.version='storage251-v1' AND s.used_bytes+s.overhead_bytes+65536<=p.soft_cap_bytes)
  THEN RAISE(ABORT,'ASTRA3_STORAGE') END;
 SELECT CASE WHEN NEW.created_at<>unixepoch() OR NEW.replay_id IS NOT NULL OR NEW.replay_version IS NOT NULL
  OR NEW.expires_at<>CASE WHEN NEW.saved=1 THEN 0 ELSE unixepoch()+86400 END
  OR NOT EXISTS(SELECT 1 FROM astra3_quotes q JOIN astra_users u USING(telegram_id)
   JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=q.generation
   WHERE q.telegram_id=NEW.telegram_id AND q.generation=NEW.generation AND q.sign=u.zodiac
    AND q.id=NEW.id AND q.version=NEW.version AND q.kind=NEW.kind AND q.extended=NEW.extended
    AND q.price=NEW.price AND q.due=NEW.price AND q.snapshot=NEW.snapshot
    AND q.fingerprint=NEW.fingerprint AND q.correction_of IS NEW.correction_of AND q.saved=NEW.saved)
  THEN RAISE(ABORT,'ASTRA3_STALE') END;
 INSERT INTO astra3_result_key(singleton,tag)
  SELECT 1,key_tag FROM astra3_drafts WHERE id=NEW.id AND NOT EXISTS(SELECT 1 FROM astra3_result_key)
   AND NOT EXISTS(SELECT 1 FROM astra3_results);
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra3_result_key k JOIN astra3_drafts d ON d.key_tag=k.tag
  WHERE k.singleton=1 AND d.id=NEW.id) THEN RAISE(ABORT,'ASTRA3_STALE') END;
 SELECT CASE WHEN NEW.price>0 AND (EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0)
  OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND typeof(balance)='integer' AND balance BETWEEN NEW.price AND 9007199254740991))
  THEN RAISE(ABORT,'ASTRA3_FUNDS') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra3_results WHERE generation=NEW.generation AND kind=NEW.kind
    AND fingerprint=NEW.fingerprint AND extended=NEW.extended)
  AND EXISTS(SELECT 1 FROM astra3_results WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation
    AND created_at>unixepoch()-86400 LIMIT 1 OFFSET 19)
  THEN RAISE(ABORT,'ASTRA3_LIMIT') END;
END;
CREATE TRIGGER astra3_result_post AFTER INSERT ON astra3_results BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE NEW.price>0 AND telegram_id=NEW.telegram_id AND balance>=NEW.price;
 SELECT CASE WHEN NEW.price>0 AND changes()<>1 THEN RAISE(ABORT,'ASTRA3_FUNDS') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
  SELECT 'v3:buy:'||NEW.id,NEW.telegram_id,-NEW.price,'v3:'||NEW.kind WHERE NEW.price>0;
 SELECT CASE WHEN NEW.price>0 AND changes()<>1 THEN RAISE(ABORT,'ASTRA3_LEDGER') END;
 DELETE FROM astra3_drafts WHERE telegram_id=NEW.telegram_id AND id=NEW.id;
END;
CREATE TRIGGER astra3_result_update BEFORE UPDATE ON astra3_results BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation OR NEW.id<>OLD.id
  OR NEW.kind<>OLD.kind OR NEW.version<>OLD.version OR NEW.extended<>OLD.extended
  OR NEW.price<>OLD.price OR NEW.fingerprint<>OLD.fingerprint OR NEW.created_at<>OLD.created_at
  OR NEW.correction_of IS NOT OLD.correction_of OR NOT coalesce((
   (NEW.saved=OLD.saved AND NEW.snapshot IS OLD.snapshot AND NEW.expires_at=OLD.expires_at)
   OR (OLD.saved=0 AND OLD.expires_at>unixepoch() AND NEW.saved=1 AND NEW.snapshot IS OLD.snapshot)
   OR (OLD.saved=0 AND OLD.expires_at<=unixepoch() AND NEW.saved=0 AND NEW.snapshot IS NULL AND NEW.expires_at=OLD.expires_at)
   OR (OLD.saved=0 AND OLD.expires_at<=unixepoch() AND EXISTS(
     SELECT 1 FROM astra3_quotes q WHERE q.generation=OLD.generation AND q.kind=OLD.kind
      AND q.fingerprint=OLD.fingerprint AND q.extended=OLD.extended AND q.due=0 AND q.price=0
      AND q.saved=NEW.saved AND q.snapshot=NEW.snapshot AND (NEW.saved=1 OR NEW.expires_at=unixepoch()+86400)))
  ),0) THEN RAISE(ABORT,'ASTRA3_IMMUTABLE') END;
 -- A repeat is an UPSERT, so AFTER INSERT will not consume its quote. Bind
 -- that exact alias to this result and delete only the matching draft. Saving
 -- a report or expiring its text must not cancel another open questionnaire.
 SELECT CASE WHEN (NEW.replay_id IS NOT OLD.replay_id OR NEW.replay_version IS NOT OLD.replay_version)
  AND NOT EXISTS(SELECT 1 FROM astra3_quotes q WHERE q.telegram_id=OLD.telegram_id
    AND q.generation=OLD.generation AND q.kind=OLD.kind AND q.extended=OLD.extended
    AND q.fingerprint=OLD.fingerprint AND q.id=NEW.replay_id AND q.version=NEW.replay_version
    AND q.price=0 AND q.due=0)
  THEN RAISE(ABORT,'ASTRA3_STALE') END;
 DELETE FROM astra3_drafts WHERE telegram_id=OLD.telegram_id AND generation=OLD.generation
  AND id=NEW.replay_id AND version=NEW.replay_version AND NEW.replay_id IS NOT OLD.replay_id;
END;
CREATE TRIGGER astra3_result_keep BEFORE DELETE ON astra3_results
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_RECEIPT_REQUIRED'); END;

-- Common entries are a short-lived anti-reroll cache only, excluded from the archive.
CREATE TABLE astra3_cards(
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, day TEXT NOT NULL CHECK(length(day)=10 AND date(day,'+0 days') IS day),
 rarity TEXT NOT NULL CHECK(rarity IN('common','rare','special')),
 card TEXT NOT NULL CHECK(typeof(card)='text' AND length(CAST(card AS BLOB))<=4096 AND json_valid(card)
   AND json_extract(card,'$.rarity') IS rarity),
 PRIMARY KEY(telegram_id,day)
);
CREATE INDEX astra3_common_cache ON astra3_cards(day) WHERE rarity='common';
CREATE TRIGGER astra3_card_guard BEFORE INSERT ON astra3_cards BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation)
  THEN RAISE(ABORT,'ASTRA3_STALE') END;
END;
CREATE TRIGGER astra3_card_update BEFORE UPDATE ON astra3_cards BEGIN SELECT RAISE(ABORT,'ASTRA3_IMMUTABLE'); END;
CREATE TRIGGER astra3_card_keep BEFORE DELETE ON astra3_cards
 WHEN (OLD.rarity<>'common' OR OLD.day>=date('now','-3 days')) AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_CARD_REQUIRED'); END;

-- Reuse the 30-day fence. The existing 'gpt6' purpose is namespaced by
-- reference, reserving 'once' exclusively for the historical secret.
CREATE TABLE astra3_secrets(
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 code TEXT NOT NULL, amount INTEGER NOT NULL,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),
 PRIMARY KEY(telegram_id,code),
 CHECK((code='orbit' AND amount=2) OR (code='meridian' AND amount=10))
);
CREATE TRIGGER astra3_secret_guard BEFORE INSERT ON astra3_secrets BEGIN
 SELECT CASE WHEN NEW.created_at<>unixepoch() OR NOT EXISTS(
   SELECT 1 FROM astra_users u JOIN astra_bonus_profiles26 b USING(telegram_id)
   JOIN astra_user_policy p USING(telegram_id) JOIN astra_patch26 s ON s.singleton=1
   JOIN astra_bonus_aliases26 a ON a.telegram_id=u.telegram_id AND a.key_id=s.active_key_id
   WHERE s.notice_approved=1 AND s.unsafe_until<=unixepoch() AND u.telegram_id=NEW.telegram_id
    AND b.seeded=1 AND p.generation=NEW.generation AND b.generation=NEW.generation AND u.zodiac IS NOT NULL
    AND typeof(u.balance)='integer' AND u.balance BETWEEN 0 AND 9007199254740991-NEW.amount)
  OR EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE NOT EXISTS(
   SELECT 1 FROM astra_bonus_aliases26 a WHERE a.telegram_id=NEW.telegram_id AND a.key_id=k.key_id)
   AND EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>unixepoch()))
  OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f JOIN astra_bonus_aliases26 a ON a.key_id=f.key_id AND f.subject_hash=a.owner_hash
    WHERE a.telegram_id=NEW.telegram_id AND f.purpose='gpt6' AND f.reference='v3:'||NEW.code AND f.expires_at>unixepoch())
  THEN RAISE(IGNORE) END;
END;
CREATE TRIGGER astra3_secret_post AFTER INSERT ON astra3_secrets BEGIN
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
  SELECT a.key_id,a.owner_hash,'gpt6','v3:'||NEW.code,NEW.created_at,NEW.created_at+2592000
   FROM astra_bonus_aliases26 a JOIN astra_patch26 p ON p.singleton=1 AND p.active_key_id=a.key_id
   WHERE a.telegram_id=NEW.telegram_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'ASTRA3_FENCE') END;
 UPDATE astra_users SET balance=balance+NEW.amount WHERE telegram_id=NEW.telegram_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'ASTRA3_FUNDS') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
  VALUES('v3:secret:'||NEW.generation||':'||NEW.code,NEW.telegram_id,NEW.amount,'v3:'||NEW.code);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'ASTRA3_LEDGER') END;
END;
CREATE TRIGGER astra3_secret_update BEFORE UPDATE ON astra3_secrets BEGIN SELECT RAISE(ABORT,'ASTRA3_IMMUTABLE'); END;
CREATE TRIGGER astra3_secret_keep BEFORE DELETE ON astra3_secrets
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_RECEIPT_REQUIRED'); END;

CREATE TRIGGER astra3_ledger_guard BEFORE INSERT ON astra_wallet_ledger
 WHEN NEW.idempotency_key LIKE 'v3:%' OR NEW.reason LIKE 'v3:%' BEGIN
 SELECT CASE WHEN NEW.operation_id IS NOT NULL
  OR EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key)
  OR NOT (EXISTS(SELECT 1 FROM astra3_results r WHERE r.telegram_id=NEW.telegram_id AND r.price>0
   AND NEW.idempotency_key='v3:buy:'||r.id AND NEW.reason='v3:'||r.kind AND NEW.delta=-r.price)
   OR EXISTS(SELECT 1 FROM astra3_secrets s WHERE s.telegram_id=NEW.telegram_id
    AND NEW.idempotency_key='v3:secret:'||s.generation||':'||s.code AND NEW.reason='v3:'||s.code AND NEW.delta=s.amount))
  THEN RAISE(ABORT,'ASTRA3_LEDGER') END;
END;
CREATE TRIGGER astra3_ledger_update BEFORE UPDATE ON astra_wallet_ledger
 WHEN OLD.idempotency_key LIKE 'v3:%' OR OLD.reason LIKE 'v3:%' OR NEW.idempotency_key LIKE 'v3:%' OR NEW.reason LIKE 'v3:%'
 BEGIN SELECT RAISE(ABORT,'ASTRA3_IMMUTABLE'); END;
CREATE TRIGGER astra3_ledger_keep BEFORE DELETE ON astra_wallet_ledger
 WHEN (OLD.idempotency_key LIKE 'v3:%' OR OLD.reason LIKE 'v3:%') AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,'ASTRA3_RECEIPT_REQUIRED'); END;
CREATE TRIGGER astra3_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra3_zones WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_drafts WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_results WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_cards WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_secrets WHERE telegram_id=OLD.telegram_id;
END;

-- The original forecast trigger debits once. This second trigger executes
-- in that same statement, so a failed collection write cannot lose a paid card.
CREATE TRIGGER astra3_archive_forecast AFTER INSERT ON astra_forecast_unlocks
 WHEN json_extract(NEW.source_tags,'$.astra3.version')=1 BEGIN
 INSERT INTO astra3_cards(telegram_id,generation,day,rarity,card)
  VALUES(NEW.telegram_id,(SELECT generation FROM astra_user_policy WHERE telegram_id=NEW.telegram_id),
    NEW.day,json_extract(NEW.source_tags,'$.astra3.card.rarity'),json_extract(NEW.source_tags,'$.astra3.card'));
END;
