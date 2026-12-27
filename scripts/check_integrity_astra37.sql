-- READ ONLY. Aggregate counts only; no tokens, Telegram IDs or file_ids.
SELECT 'schema3/count' check_name,abs((SELECT count(*)FROM sqlite_master WHERE sql IS NOT NULL AND name NOT GLOB 'sqlite_*' AND name<>'_cf_KV' AND NOT (name='_cf_METADATA' AND type='table' AND sql='CREATE TABLE _cf_METADATA (
        key INTEGER PRIMARY KEY,
        value BLOB
      )'))-383) violations;
SELECT 'schema3/ddl/1' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra3_archive_forecast','trigger','CREATE TRIGGER astra3_archive_forecast AFTER INSERT ON astra_forecast_unlocks
 WHEN json_extract(NEW.source_tags,''$.astra3.version'')=1 BEGIN
 INSERT INTO astra3_cards(telegram_id,generation,day,rarity,card)
  VALUES(NEW.telegram_id,(SELECT generation FROM astra_user_policy WHERE telegram_id=NEW.telegram_id),
    NEW.day,json_extract(NEW.source_tags,''$.astra3.card.rarity''),json_extract(NEW.source_tags,''$.astra3.card''));
END'),('astra3_boost_award35','trigger','CREATE TRIGGER astra3_boost_award35 BEFORE DELETE ON astra_bonus_awards26
WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END'),('astra3_boost_delete35','trigger','CREATE TRIGGER astra3_boost_delete35 BEFORE DELETE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END'),('astra3_boost_guard35','trigger','CREATE TRIGGER astra3_boost_guard35 BEFORE INSERT ON astra_wallet_ledger WHEN (NEW.idempotency_key GLOB ''boost35:*'' OR NEW.reason GLOB ''reward:boost35:*'')
BEGIN
 SELECT CASE WHEN NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation AND b.seeded=1
 JOIN astra_bonus_aliases26 h ON h.telegram_id=a.telegram_id AND h.key_id=a.key_id
 JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.awarded_at=a.awarded_at
   AND f.subject_hash=CASE a.kind WHEN ''invitee'' THEN h.invitee_hash ELSE h.owner_hash END
   AND f.purpose=CASE a.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily''
     WHEN ''invitee'' THEN ''invitee_welcome'' ELSE a.kind END
   AND f.reference=CASE WHEN a.kind IN(''daily'',''legacy_daily'',''weekly'') THEN a.day ELSE ''once'' END
 WHERE a.award_id=substr(NEW.idempotency_key,9)
 AND NEW.idempotency_key=''boost35:''||a.award_id AND NEW.operation_id IS NULL
 AND NEW.telegram_id=a.telegram_id AND NEW.reason=''reward:boost35:''||a.kind
 AND NEW.delta>0 AND NEW.delta=(CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN(''legacy_daily'',''daily'') THEN 3 ELSE 0 END)
 AND a.award_id=''grant26:''||a.generation||'':''||a.kind||'':''||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation
 AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key IN(
   a.award_id,NEW.idempotency_key,''debt:''||a.generation||'':''||a.award_id,''debt:''||a.generation||'':''||NEW.idempotency_key))
 AND NOT EXISTS(SELECT 1 FROM astra_debt_repayments WHERE credit_key IN(
   a.generation||'':''||a.award_id,a.generation||'':''||NEW.idempotency_key)))
 THEN RAISE(ABORT,''BOOST35_SOURCE'') END;
END'),('astra3_boost_post35','trigger','CREATE TRIGGER astra3_boost_post35 BEFORE INSERT ON astra_wallet_ledger
WHEN NEW.idempotency_key GLOB ''grant26:*'' AND EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key AND ((CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN(''legacy_daily'',''daily'') THEN 3 ELSE 0 END))>0)
BEGIN
 UPDATE astra_users SET balance=balance+(SELECT (CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN(''legacy_daily'',''daily'') THEN 3 ELSE 0 END) FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 WHERE telegram_id=NEW.telegram_id AND typeof(balance)=''integer'' AND balance>=NEW.delta
 AND balance<=9007199254740991-(SELECT (CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN(''legacy_daily'',''daily'') THEN 3 ELSE 0 END) FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 AND NEW.operation_id IS NULL AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a
   WHERE a.award_id=NEW.idempotency_key AND a.telegram_id=NEW.telegram_id
   AND NEW.reason=''reward:v3:''||a.kind AND NEW.delta=a.amount);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''BOOST35_BALANCE'') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''boost35:''||a.award_id,a.telegram_id,(CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN(''legacy_daily'',''daily'') THEN 3 ELSE 0 END),''reward:boost35:''||a.kind
 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''BOOST35_POST'') END;
 SELECT CASE WHEN EXISTS(
   SELECT 1 FROM astra_refund_accounts r JOIN astra_user_policy p ON p.telegram_id=r.payer_id
   JOIN astra_wallet_ledger l ON l.idempotency_key=''boost35:''||NEW.idempotency_key
   LEFT JOIN astra_debt_repayments d ON d.credit_key=p.generation||'':''||l.idempotency_key
   WHERE r.payer_id=NEW.telegram_id AND ((r.debt>0 AND d.amount IS NOT l.delta)
     OR (d.amount IS NOT NULL AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger debit
       WHERE debit.idempotency_key=''debt:''||d.credit_key AND debit.telegram_id=r.payer_id
       AND debit.delta=-d.amount AND debit.reason=''refund:repayment'' AND debit.operation_id IS NULL))))
 THEN RAISE(ABORT,''BOOST35_REPAYMENT'') END;
END'),('astra3_boost_update35','trigger','CREATE TRIGGER astra3_boost_update35 BEFORE UPDATE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') OR ((NEW.idempotency_key GLOB ''boost35:*'' OR NEW.reason GLOB ''reward:boost35:*'') OR NEW.idempotency_key GLOB ''grant26:*'')
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END'),('astra3_card_guard','trigger','CREATE TRIGGER astra3_card_guard BEFORE INSERT ON astra3_cards BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation)
  THEN RAISE(ABORT,''ASTRA3_STALE'') END;
END'),('astra3_card_keep','trigger','CREATE TRIGGER astra3_card_keep BEFORE DELETE ON astra3_cards
 WHEN (OLD.rarity<>''common'' OR OLD.day>=date(''now'',''-3 days'')) AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_CARD_REQUIRED''); END'),('astra3_card_update','trigger','CREATE TRIGGER astra3_card_update BEFORE UPDATE ON astra3_cards BEGIN SELECT RAISE(ABORT,''ASTRA3_IMMUTABLE''); END'),('astra3_cards','table','CREATE TABLE astra3_cards(
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS day),
 rarity TEXT NOT NULL CHECK(rarity IN(''common'',''rare'',''special'')),
 card TEXT NOT NULL CHECK(typeof(card)=''text'' AND length(CAST(card AS BLOB))<=4096 AND json_valid(card)
   AND json_extract(card,''$.rarity'') IS rarity),
 PRIMARY KEY(telegram_id,day)
)'),('astra3_common_cache','index','CREATE INDEX astra3_common_cache ON astra3_cards(day) WHERE rarity=''common'''),('astra3_draft_begin','trigger','CREATE TRIGGER astra3_draft_begin BEFORE INSERT ON astra3_drafts BEGIN
 SELECT CASE WHEN NEW.version<>0 OR NEW.sealed<>0 OR NEW.expires_at<>unixepoch()+1800
  OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id)
    WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign)
  THEN RAISE(ABORT,''ASTRA3_STALE'') END;
 -- Commit this callback''s update_id with the new draft. A failed Telegram
 -- response must not restart an answered, cancelled or completed form.
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_processed_updates WHERE update_id=NEW.started_update)
   OR EXISTS(SELECT 1 FROM astra3_drafts d WHERE d.telegram_id=NEW.telegram_id AND d.expires_at>unixepoch()
      AND d.started_update>=NEW.started_update)
   THEN RAISE(IGNORE) END;
 INSERT INTO astra_processed_updates(update_id) VALUES(NEW.started_update);
END'),('astra3_draft_edit','trigger','CREATE TRIGGER astra3_draft_edit BEFORE UPDATE ON astra3_drafts BEGIN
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
  ) THEN RAISE(ABORT,''ASTRA3_STALE'') END;
END'),('astra3_draft_expiry','index','CREATE INDEX astra3_draft_expiry ON astra3_drafts(expires_at)'),('astra3_drafts','table','CREATE TABLE astra3_drafts(
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 sign TEXT NOT NULL CHECK(length(sign)=64 AND sign GLOB ''enc1.*''),
 id TEXT NOT NULL UNIQUE CHECK(length(id)=24 AND id NOT GLOB ''*[^0-9a-f]*''),
 started_update INTEGER NOT NULL CHECK(typeof(started_update)=''integer'' AND started_update BETWEEN 0 AND 9007199254740991),
 kind TEXT NOT NULL CHECK(kind IN(''portrait'',''pair'',''natal'')),
 version INTEGER NOT NULL CHECK(typeof(version)=''integer'' AND version BETWEEN 0 AND 64),
 expires_at INTEGER NOT NULL CHECK(typeof(expires_at)=''integer''),
 data TEXT NOT NULL CHECK(typeof(data)=''text'' AND length(CAST(data AS BLOB))<=4096 AND json_valid(data) AND (sealed=1 OR (json_type(data)=''text'' AND json_extract(data,''$'') GLOB ''enc1.*''))),
 sealed INTEGER NOT NULL DEFAULT 0 CHECK(sealed IN(0,1)),
 extended INTEGER NOT NULL DEFAULT 0 CHECK(extended IN(0,1)),
 saved INTEGER NOT NULL DEFAULT 0 CHECK(saved IN(0,1)),
 price INTEGER NOT NULL DEFAULT 0 CHECK(price IN(0,4,6,7,8,9,10,11,12,14,18,20,22,43,49,55)),
 fingerprint TEXT, snapshot TEXT, correction_of TEXT, key_tag TEXT,
 CHECK((sealed=0 AND key_tag IS NULL) OR (sealed=1 AND typeof(key_tag)=''text''
   AND length(key_tag)=64 AND key_tag NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(correction_of IS NULL OR (kind=''natal'' AND length(correction_of)=24 AND price=0)),
 CHECK(kind<>''natal'' OR extended=0),
 CHECK((sealed=0 AND extended=0 AND price=0 AND saved=0 AND fingerprint IS NULL AND snapshot IS NULL AND correction_of IS NULL)
    OR (sealed=1 AND data=''{}'' AND (kind=''pair'' OR saved=1) AND fingerprint IS NOT NULL
       AND length(fingerprint)=64 AND fingerprint NOT GLOB ''*[^a-f0-9]*'' AND typeof(snapshot)=''text''
       AND snapshot GLOB ''enc1.*'' AND length(CAST(snapshot AS BLOB)) BETWEEN 43 AND 24000 AND instr(snapshot,char(0))=0))
)'),('astra3_erase','trigger','CREATE TRIGGER astra3_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra3_zones WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_drafts WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_results WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_cards WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra3_secrets WHERE telegram_id=OLD.telegram_id;
END'),('astra3_history','index','CREATE INDEX astra3_history ON astra3_results(telegram_id,generation,created_at DESC,id DESC)'),('astra3_invites','index','CREATE INDEX astra3_invites ON astra_bonus_referrals26(inviter,inviter_generation,status)'),('astra3_key_keep','trigger','CREATE TRIGGER astra3_key_keep BEFORE DELETE ON astra3_result_key
 BEGIN SELECT RAISE(ABORT,''ASTRA3_KEY_PINNED''); END'),('astra3_key_pin','trigger','CREATE TRIGGER astra3_key_pin BEFORE INSERT ON astra3_result_key
 WHEN EXISTS(SELECT 1 FROM astra3_result_key)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_KEY_PINNED''); END'),('astra3_key_update','trigger','CREATE TRIGGER astra3_key_update BEFORE UPDATE ON astra3_result_key
 BEGIN SELECT RAISE(ABORT,''ASTRA3_KEY_PINNED''); END'),('astra3_ledger_guard','trigger','CREATE TRIGGER astra3_ledger_guard BEFORE INSERT ON astra_wallet_ledger
 WHEN NEW.idempotency_key LIKE ''v3:%'' OR NEW.reason LIKE ''v3:%'' BEGIN
 SELECT CASE WHEN NEW.operation_id IS NOT NULL
  OR EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key)
  OR NOT (EXISTS(SELECT 1 FROM astra3_results r WHERE r.telegram_id=NEW.telegram_id AND r.price>0
   AND NEW.idempotency_key=''v3:buy:''||r.id AND NEW.reason=''v3:''||r.kind AND NEW.delta=-r.price)
   OR EXISTS(SELECT 1 FROM astra3_secrets s WHERE s.telegram_id=NEW.telegram_id
    AND NEW.idempotency_key=''v3:secret:''||s.generation||'':''||s.code AND NEW.reason=''v3:''||s.code AND NEW.delta=s.amount))
  THEN RAISE(ABORT,''ASTRA3_LEDGER'') END;
END'),('astra3_ledger_keep','trigger','CREATE TRIGGER astra3_ledger_keep BEFORE DELETE ON astra_wallet_ledger
 WHEN (OLD.idempotency_key LIKE ''v3:%'' OR OLD.reason LIKE ''v3:%'') AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_RECEIPT_REQUIRED''); END'),('astra3_ledger_update','trigger','CREATE TRIGGER astra3_ledger_update BEFORE UPDATE ON astra_wallet_ledger
 WHEN OLD.idempotency_key LIKE ''v3:%'' OR OLD.reason LIKE ''v3:%'' OR NEW.idempotency_key LIKE ''v3:%'' OR NEW.reason LIKE ''v3:%''
 BEGIN SELECT RAISE(ABORT,''ASTRA3_IMMUTABLE''); END'),('astra3_pair_expiry','index','CREATE INDEX astra3_pair_expiry ON astra3_results(expires_at) WHERE saved=0 AND snapshot IS NOT NULL'),('astra3_pin_delete','trigger','CREATE TRIGGER astra3_pin_delete BEFORE DELETE ON astra3_vault BEGIN SELECT RAISE(ABORT,''VAULT_PIN''); END'),('astra3_pin_insert','trigger','CREATE TRIGGER astra3_pin_insert BEFORE INSERT ON astra3_vault WHEN EXISTS(SELECT 1 FROM astra3_vault) BEGIN SELECT RAISE(ABORT,''VAULT_PIN''); END'),('astra3_pin_update','trigger','CREATE TRIGGER astra3_pin_update BEFORE UPDATE ON astra3_vault BEGIN SELECT RAISE(ABORT,''VAULT_PIN''); END'),('astra3_quotes','view','CREATE VIEW astra3_quotes AS
 SELECT d.*, CASE
  WHEN d.correction_of IS NOT NULL THEN CASE WHEN d.kind=''natal'' AND EXISTS(
    SELECT 1 FROM astra3_results r WHERE r.id=d.correction_of AND r.generation=d.generation
     AND r.kind=''natal'' AND r.price IN(43,49,55) AND r.created_at+86400>unixepoch()
     AND r.fingerprint<>d.fingerprint AND NOT EXISTS(SELECT 1 FROM astra3_results WHERE correction_of=r.id)
   ) THEN 0 ELSE -1 END
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation AND r.kind=d.kind
      AND r.fingerprint=d.fingerprint AND r.extended=d.extended) THEN 0
  WHEN d.kind=''portrait'' THEN 9*d.extended
  WHEN d.kind=''natal'' THEN 43
  WHEN d.extended=1 THEN coalesce((SELECT CASE WHEN r.price IN(11,12,14) THEN 18-r.price ELSE -1 END
    FROM astra3_results r WHERE r.generation=d.generation
      AND r.kind=''pair'' AND r.fingerprint=d.fingerprint AND r.extended=0),18)
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind=''pair'' AND r.fingerprint=d.fingerprint AND r.extended=1) THEN 0
  ELSE 11 END AS due
 FROM astra3_drafts d WHERE d.sealed=1 AND d.expires_at>unixepoch()'),('astra3_result_guard','trigger','CREATE TRIGGER astra3_result_guard BEFORE INSERT ON astra3_results BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 s JOIN astra_tarot30_policy p USING(singleton)
   WHERE s.singleton=1 AND s.version=''storage251-v1'' AND s.used_bytes+s.overhead_bytes+65536<=p.soft_cap_bytes)
  THEN RAISE(ABORT,''ASTRA3_STORAGE'') END;
 SELECT CASE WHEN NEW.created_at<>unixepoch() OR NEW.replay_id IS NOT NULL OR NEW.replay_version IS NOT NULL
  OR NEW.expires_at<>CASE WHEN NEW.saved=1 THEN 0 ELSE unixepoch()+86400 END
  OR NOT EXISTS(SELECT 1 FROM astra3_quotes q JOIN astra_users u USING(telegram_id)
   JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=q.generation
   WHERE q.telegram_id=NEW.telegram_id AND q.generation=NEW.generation AND q.sign=u.zodiac
    AND q.id=NEW.id AND q.version=NEW.version AND q.kind=NEW.kind AND q.extended=NEW.extended
    AND q.price=NEW.price AND q.due=NEW.price AND q.snapshot=NEW.snapshot
    AND q.fingerprint=NEW.fingerprint AND q.correction_of IS NEW.correction_of AND q.saved=NEW.saved)
  THEN RAISE(ABORT,''ASTRA3_STALE'') END;
 INSERT INTO astra3_result_key(singleton,tag)
  SELECT 1,key_tag FROM astra3_drafts WHERE id=NEW.id AND NOT EXISTS(SELECT 1 FROM astra3_result_key)
   AND NOT EXISTS(SELECT 1 FROM astra3_results);
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra3_result_key k JOIN astra3_drafts d ON d.key_tag=k.tag
  WHERE k.singleton=1 AND d.id=NEW.id) THEN RAISE(ABORT,''ASTRA3_STALE'') END;
 SELECT CASE WHEN NEW.price>0 AND (EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0)
  OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND typeof(balance)=''integer'' AND balance BETWEEN NEW.price AND 9007199254740991))
  THEN RAISE(ABORT,''ASTRA3_FUNDS'') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra3_results WHERE generation=NEW.generation AND kind=NEW.kind
    AND fingerprint=NEW.fingerprint AND extended=NEW.extended)
  AND EXISTS(SELECT 1 FROM astra3_results WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation
    AND created_at>unixepoch()-86400 LIMIT 1 OFFSET 19)
  THEN RAISE(ABORT,''ASTRA3_LIMIT'') END;
END'),('astra3_result_keep','trigger','CREATE TRIGGER astra3_result_keep BEFORE DELETE ON astra3_results
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_RECEIPT_REQUIRED''); END'),('astra3_result_key','table','CREATE TABLE astra3_result_key(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),
 tag TEXT NOT NULL CHECK(length(tag)=64 AND tag NOT GLOB ''*[^a-f0-9]*'')
)'),('astra3_result_post','trigger','CREATE TRIGGER astra3_result_post AFTER INSERT ON astra3_results BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE NEW.price>0 AND telegram_id=NEW.telegram_id AND balance>=NEW.price;
 SELECT CASE WHEN NEW.price>0 AND changes()<>1 THEN RAISE(ABORT,''ASTRA3_FUNDS'') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
  SELECT ''v3:buy:''||NEW.id,NEW.telegram_id,-NEW.price,''v3:''||NEW.kind WHERE NEW.price>0;
 SELECT CASE WHEN NEW.price>0 AND changes()<>1 THEN RAISE(ABORT,''ASTRA3_LEDGER'') END;
 DELETE FROM astra3_drafts WHERE telegram_id=NEW.telegram_id AND id=NEW.id;
END'),('astra3_result_update','trigger','CREATE TRIGGER astra3_result_update BEFORE UPDATE ON astra3_results BEGIN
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
  ),0) THEN RAISE(ABORT,''ASTRA3_IMMUTABLE'') END;
 -- A repeat is an UPSERT, so AFTER INSERT will not consume its quote. Bind
 -- that exact alias to this result and delete only the matching draft. Saving
 -- a report or expiring its text must not cancel another open questionnaire.
 SELECT CASE WHEN (NEW.replay_id IS NOT OLD.replay_id OR NEW.replay_version IS NOT OLD.replay_version)
  AND NOT EXISTS(SELECT 1 FROM astra3_quotes q WHERE q.telegram_id=OLD.telegram_id
    AND q.generation=OLD.generation AND q.kind=OLD.kind AND q.extended=OLD.extended
    AND q.fingerprint=OLD.fingerprint AND q.id=NEW.replay_id AND q.version=NEW.replay_version
    AND q.price=0 AND q.due=0)
  THEN RAISE(ABORT,''ASTRA3_STALE'') END;
 DELETE FROM astra3_drafts WHERE telegram_id=OLD.telegram_id AND generation=OLD.generation
  AND id=NEW.replay_id AND version=NEW.replay_version AND NEW.replay_id IS NOT OLD.replay_id;
END'),('astra3_results','table','CREATE TABLE astra3_results(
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
    OR (saved=0 AND kind=''pair'' AND expires_at>0))
)'),('astra3_secret_guard','trigger','CREATE TRIGGER astra3_secret_guard BEFORE INSERT ON astra3_secrets BEGIN
 SELECT CASE WHEN NEW.created_at<>unixepoch() OR NOT EXISTS(
   SELECT 1 FROM astra_users u JOIN astra_bonus_profiles26 b USING(telegram_id)
   JOIN astra_user_policy p USING(telegram_id) JOIN astra_patch26 s ON s.singleton=1
   JOIN astra_bonus_aliases26 a ON a.telegram_id=u.telegram_id AND a.key_id=s.active_key_id
   WHERE s.notice_approved=1 AND s.unsafe_until<=unixepoch() AND u.telegram_id=NEW.telegram_id
    AND b.seeded=1 AND p.generation=NEW.generation AND b.generation=NEW.generation AND u.zodiac IS NOT NULL
    AND typeof(u.balance)=''integer'' AND u.balance BETWEEN 0 AND 9007199254740991-NEW.amount)
  OR EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE NOT EXISTS(
   SELECT 1 FROM astra_bonus_aliases26 a WHERE a.telegram_id=NEW.telegram_id AND a.key_id=k.key_id)
   AND EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>unixepoch()))
  OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f JOIN astra_bonus_aliases26 a ON a.key_id=f.key_id AND f.subject_hash=a.owner_hash
    WHERE a.telegram_id=NEW.telegram_id AND f.purpose=''gpt6'' AND f.reference=''v3:''||NEW.code AND f.expires_at>unixepoch())
  THEN RAISE(IGNORE) END;
END'),('astra3_secret_keep','trigger','CREATE TRIGGER astra3_secret_keep BEFORE DELETE ON astra3_secrets
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_RECEIPT_REQUIRED''); END'),('astra3_secret_post','trigger','CREATE TRIGGER astra3_secret_post AFTER INSERT ON astra3_secrets BEGIN
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
  SELECT a.key_id,a.owner_hash,''gpt6'',''v3:''||NEW.code,NEW.created_at,NEW.created_at+2592000
   FROM astra_bonus_aliases26 a JOIN astra_patch26 p ON p.singleton=1 AND p.active_key_id=a.key_id
   WHERE a.telegram_id=NEW.telegram_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''ASTRA3_FENCE'') END;
 UPDATE astra_users SET balance=balance+NEW.amount WHERE telegram_id=NEW.telegram_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''ASTRA3_FUNDS'') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
  VALUES(''v3:secret:''||NEW.generation||'':''||NEW.code,NEW.telegram_id,NEW.amount,''v3:''||NEW.code);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''ASTRA3_LEDGER'') END;
END'),('astra3_secret_update','trigger','CREATE TRIGGER astra3_secret_update BEFORE UPDATE ON astra3_secrets BEGIN SELECT RAISE(ABORT,''ASTRA3_IMMUTABLE''); END'),('astra3_secrets','table','CREATE TABLE astra3_secrets(
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 code TEXT NOT NULL, amount INTEGER NOT NULL,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),
 PRIMARY KEY(telegram_id,code),
 CHECK((code=''orbit'' AND amount=2) OR (code=''meridian'' AND amount=10))
)'),('astra3_vault','table','CREATE TABLE astra3_vault(singleton INTEGER PRIMARY KEY CHECK(singleton=1),pin TEXT NOT NULL CHECK(length(pin)=64 AND pin NOT GLOB ''*[^0-9a-f]*''))'),('astra3_zodiac_insert','trigger','CREATE TRIGGER astra3_zodiac_insert BEFORE INSERT ON astra_users WHEN NEW.zodiac IS NOT NULL AND (length(NEW.zodiac)<>64 OR NEW.zodiac NOT GLOB ''enc1.*'') BEGIN SELECT RAISE(ABORT,''VAULT_SIGN''); END'),('astra3_zodiac_update','trigger','CREATE TRIGGER astra3_zodiac_update BEFORE UPDATE OF zodiac ON astra_users WHEN NEW.zodiac IS NOT NULL AND (length(NEW.zodiac)<>64 OR NEW.zodiac NOT GLOB ''enc1.*'') BEGIN SELECT RAISE(ABORT,''VAULT_SIGN''); END'),('astra3_zone_change','trigger','CREATE TRIGGER astra3_zone_change BEFORE UPDATE ON astra3_zones BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation
  OR NEW.changed_at<>unixepoch() OR OLD.changed_at+604800>unixepoch() OR NEW.zone=OLD.zone
  THEN RAISE(ABORT,''ASTRA3_ZONE_COOLDOWN'') END;
END'),('astra3_zone_guard','trigger','CREATE TRIGGER astra3_zone_guard BEFORE INSERT ON astra3_zones BEGIN
 SELECT CASE WHEN NEW.changed_at<>unixepoch() OR NOT EXISTS(
  SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation
 ) THEN RAISE(ABORT,''ASTRA3_STALE'') END;
END'),('astra3_zone_keep','trigger','CREATE TRIGGER astra3_zone_keep BEFORE DELETE ON astra3_zones
 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
 BEGIN SELECT RAISE(ABORT,''ASTRA3_ZONE_REQUIRED''); END'),('astra3_zones','table','CREATE TABLE astra3_zones(
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE,
 zone TEXT NOT NULL CHECK(length(zone)=128 AND zone GLOB ''enc1.*''),
 changed_at INTEGER NOT NULL DEFAULT(unixepoch())
)'),('astra_activity_days','table','CREATE TABLE astra_activity_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND day GLOB ''[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'' AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 source TEXT NOT NULL CHECK(source IN (''message'',''callback'')),
 PRIMARY KEY(telegram_id,day)
)'),('astra_activity_erase','trigger','CREATE TRIGGER astra_activity_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_activity_days WHERE telegram_id=OLD.telegram_id;
END'),('astra_activity_guard','trigger','CREATE TRIGGER astra_activity_guard BEFORE INSERT ON astra_activity_days BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND length(zodiac)=64 AND zodiac GLOB ''enc1.*'')
 THEN RAISE(IGNORE) END;
END'),('astra_admin_erase251','trigger','CREATE TRIGGER astra_admin_erase251 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_admin_grants25 SET target_id=NULL WHERE target_id=OLD.telegram_id;
 UPDATE astra_admin_grants25 SET operator_id=NULL WHERE operator_id=OLD.telegram_id;
 UPDATE astra_owner251 SET owner_id=NULL WHERE owner_id=OLD.telegram_id;
END'),('astra_admin_grant_delete251','trigger','CREATE TRIGGER astra_admin_grant_delete251 BEFORE DELETE ON astra_admin_grants25 BEGIN SELECT RAISE(ABORT,''ADMIN_REPLAY_RECEIPT_REQUIRED'');END'),('astra_admin_grant_guard251','trigger','CREATE TRIGGER astra_admin_grant_guard251 BEFORE INSERT ON astra_admin_grants25 BEGIN
 SELECT CASE WHEN NEW.operator_id IS NULL OR NEW.target_id IS NULL OR NEW.created_at<>CURRENT_TIMESTAMP OR NOT EXISTS(SELECT 1 FROM astra_owner251 c JOIN astra_users u ON u.telegram_id=c.owner_id JOIN astra_user_policy g ON g.telegram_id=u.telegram_id WHERE c.singleton=1 AND c.state=''enrolled'' AND c.owner_id=NEW.operator_id AND c.owner_generation=NEW.operator_generation AND g.generation=c.owner_generation AND NEW.message_date>=c.claimed_at AND NEW.message_date<=unixepoch()+30)
 THEN RAISE(ABORT,''ADMIN_OWNER_AUTHORITY'')END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id)WHERE u.telegram_id=NEW.target_id AND g.generation=NEW.target_generation AND u.zodiac IS NOT NULL)THEN RAISE(ABORT,''ADMIN_TARGET_NOT_REGISTERED'')END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.target_id AND typeof(balance)=''integer'' AND balance>=0 AND balance<=9007199254740991-NEW.amount)THEN RAISE(ABORT,''ADMIN_BALANCE_RANGE'')END;
END'),('astra_admin_grant_immutable251','trigger','CREATE TRIGGER astra_admin_grant_immutable251 BEFORE UPDATE ON astra_admin_grants25 BEGIN
 SELECT CASE WHEN NEW.update_id IS NOT OLD.update_id OR NEW.operator_generation IS NOT OLD.operator_generation OR NEW.target_generation IS NOT OLD.target_generation OR NEW.amount IS NOT OLD.amount OR NEW.message_id IS NOT OLD.message_id OR NEW.message_date IS NOT OLD.message_date OR NEW.request_mac IS NOT OLD.request_mac OR NEW.created_at IS NOT OLD.created_at OR NOT(NEW.operator_id IS OLD.operator_id OR(OLD.operator_id IS NOT NULL AND NEW.operator_id IS NULL AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.operator_id))) OR NOT(NEW.target_id IS OLD.target_id OR(OLD.target_id IS NOT NULL AND NEW.target_id IS NULL AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.target_id)))THEN RAISE(ABORT,''ADMIN_RECEIPT_IMMUTABLE'')END;
END'),('astra_admin_grants25','table','CREATE TABLE astra_admin_grants25(
 update_id INTEGER PRIMARY KEY CHECK(typeof(update_id)=''integer'' AND update_id>=0),
 operator_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,operator_generation TEXT NOT NULL,
 target_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,target_generation TEXT NOT NULL,
 amount INTEGER NOT NULL CHECK(typeof(amount)=''integer'' AND amount BETWEEN 1 AND 1000),
 message_id INTEGER NOT NULL CHECK(message_id>0),message_date INTEGER NOT NULL CHECK(message_date>0),
 request_mac TEXT NOT NULL CHECK(length(request_mac)=64 AND request_mac NOT GLOB ''*[^a-f0-9]*''),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_admin_grants_post25','trigger','CREATE TRIGGER astra_admin_grants_post25 AFTER INSERT ON astra_admin_grants25 BEGIN
 UPDATE astra_users SET balance=balance+NEW.amount WHERE telegram_id=NEW.target_id AND EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.target_id AND generation=NEW.target_generation);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''ADMIN_WALLET_UNCONFIRMED'')END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.target_id AND typeof(balance)=''integer'' AND balance<=9007199254740991)THEN RAISE(ABORT,''ADMIN_BALANCE_RANGE'')END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)VALUES(''admin:grant:''||NEW.update_id,NEW.target_id,NEW.amount,''admin:grant'');
END'),('astra_all_orders26','view','CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders36 o JOIN astra_payment_order_index26 i USING(order_id)'),('astra_all_receipts26','view','CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26 UNION ALL SELECT * FROM astra_payment_receipts36'),('astra_bonus_aliases26','table','CREATE TABLE astra_bonus_aliases26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),
 owner_hash TEXT NOT NULL CHECK(length(owner_hash)=64),invitee_hash TEXT NOT NULL CHECK(length(invitee_hash)=64),PRIMARY KEY(telegram_id,key_id)
)'),('astra_bonus_award_guard26','trigger','CREATE TRIGGER astra_bonus_award_guard26 BEFORE INSERT ON astra_bonus_awards26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND notice_approved=1 AND active_key_id=NEW.key_id AND unsafe_until<=NEW.awarded_at)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 r JOIN astra_users u USING(telegram_id) WHERE r.telegram_id=NEW.telegram_id AND r.generation=NEW.generation AND r.seeded=1)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 s WHERE s.generation=NEW.subject_generation AND s.seeded=1)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE (k.key_id=NEW.key_id OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>NEW.awarded_at)) AND NOT EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=k.key_id)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''initial'',''daily'',''first3'',''weekly'',''thirty'',''channel'',''referrer'',''invitee'',''inviter_channel'') AND NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind NOT IN(''daily'',''first3'',''weekly'',''thirty'') AND NOT EXISTS(SELECT 1 FROM astra_bonus_commands26 c JOIN astra_bonus_profiles26 s ON s.telegram_id=c.telegram_id WHERE s.generation=NEW.subject_generation AND ((NEW.kind IN(''initial'',''legacy_initial'') AND c.kind=''initial'') OR (NEW.kind=''gpt6'' AND c.kind=''gpt6'') OR (NEW.kind IN(''channel'',''legacy_channel'') AND c.kind=''channel'' AND c.verified_channel IS NOT NULL) OR (NEW.kind=''legacy_daily'' AND c.kind=''legacy_daily'') OR (NEW.kind IN(''referrer'',''legacy_referrer'',''invitee'') AND c.kind=''referral'') OR (NEW.kind=''inviter_channel'' AND c.kind IN(''referral'',''channel'')))) THEN RAISE(ABORT,''Award requires command envelope'') END;
 SELECT CASE WHEN NEW.award_id<>''grant26:''||NEW.generation||'':''||NEW.kind||'':''||NEW.reference THEN RAISE(ABORT,''Invalid award key'') END;
 SELECT CASE WHEN (NEW.kind IN(''referrer'',''legacy_referrer'',''invitee'',''inviter_channel'') AND NEW.subject_generation<>NEW.reference) OR (NEW.kind NOT IN(''referrer'',''legacy_referrer'',''invitee'',''inviter_channel'') AND NEW.subject_generation<>NEW.generation) OR (NEW.kind IN(''daily'',''legacy_daily'',''weekly'') AND NEW.reference<>NEW.day) OR (NEW.kind NOT IN(''referrer'',''legacy_referrer'',''invitee'',''inviter_channel'',''daily'',''legacy_daily'',''weekly'') AND NEW.reference<>''once'') THEN RAISE(ABORT,''Invalid award subject/reference'') END;
 SELECT CASE WHEN NEW.kind IN(''initial'',''legacy_initial'') AND NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE generation=NEW.generation AND mode=CASE NEW.kind WHEN ''initial'' THEN ''new'' ELSE ''legacy'' END) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''gpt6'' AND EXISTS(SELECT 1 FROM astra_shell_rewards WHERE telegram_id=NEW.telegram_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''channel'',''legacy_channel'') AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac IS NOT NULL AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''legacy_daily'',''legacy_channel'') AND EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR (start_day IS NOT NULL AND NEW.day>=start_day)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''legacy_daily'' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND last_gift_day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''daily'',''first3'',''weekly'',''thirty'') AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''Award requires a policy day'') END;
 SELECT CASE WHEN NEW.kind=''first3'' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''first3'')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''weekly'' AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''thirty'' AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)<30 OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''thirty'')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''referrer'',''legacy_referrer'',''invitee'') AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee_generation=NEW.reference AND c.status=''pending'' AND i.zodiac IS NOT NULL AND ((NEW.kind IN(''referrer'',''legacy_referrer'') AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) OR (NEW.kind=''invitee'' AND c.invitee=NEW.telegram_id AND c.mode=''new''))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''inviter_channel'' AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_awards26 a ON a.generation=c.invitee_generation AND a.kind=''channel'' AND a.amount=15 WHERE c.invitee_generation=NEW.reference AND c.status=''paid'' AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=CASE WHEN CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END IN(''inviter_referral'',''invitee_welcome'',''inviter_channel'') THEN a.invitee_hash ELSE a.owner_hash END WHERE s.generation=NEW.subject_generation AND f.purpose=CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END AND f.reference=CASE WHEN NEW.kind IN(''daily'',''legacy_daily'',''weekly'') THEN NEW.day ELSE ''once'' END AND f.expires_at>NEW.awarded_at) THEN RAISE(IGNORE) END;
END'),('astra_bonus_award_immutable26','trigger','CREATE TRIGGER astra_bonus_award_immutable26 BEFORE UPDATE ON astra_bonus_awards26 BEGIN SELECT RAISE(ABORT,''Award immutable''); END'),('astra_bonus_award_post26','trigger','CREATE TRIGGER astra_bonus_award_post26 AFTER INSERT ON astra_bonus_awards26 BEGIN
 DELETE FROM astra_bonus_fences26 WHERE key_id=NEW.key_id AND purpose=CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END AND reference=CASE WHEN NEW.kind IN(''daily'',''legacy_daily'',''weekly'') THEN NEW.day ELSE ''once'' END AND expires_at<=NEW.awarded_at AND subject_hash IN(SELECT CASE WHEN CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END IN(''inviter_referral'',''invitee_welcome'',''inviter_channel'') THEN a.invitee_hash ELSE a.owner_hash END FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id);
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
 SELECT NEW.key_id,CASE WHEN CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END IN(''inviter_referral'',''invitee_welcome'',''inviter_channel'') THEN a.invitee_hash ELSE a.owner_hash END,CASE NEW.kind WHEN ''legacy_initial'' THEN ''initial'' WHEN ''legacy_daily'' THEN ''daily'' WHEN ''legacy_channel'' THEN ''channel'' WHEN ''legacy_referrer'' THEN ''inviter_referral'' WHEN ''referrer'' THEN ''inviter_referral'' WHEN ''invitee'' THEN ''invitee_welcome'' ELSE NEW.kind END,CASE WHEN NEW.kind IN(''daily'',''legacy_daily'',''weekly'') THEN NEW.day ELSE ''once'' END,NEW.awarded_at,NEW.awarded_at+2592000 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''Award fence not committed'') END;
 UPDATE astra_users SET balance=balance+NEW.amount,channel_rewarded=CASE WHEN NEW.kind IN(''channel'',''legacy_channel'') THEN 1 ELSE channel_rewarded END,last_gift_day=CASE WHEN NEW.kind=''legacy_daily'' THEN NEW.day ELSE last_gift_day END WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(NEW.award_id,NEW.telegram_id,NEW.amount,''reward:v3:''||NEW.kind);
 INSERT OR IGNORE INTO astra_shell_rewards(telegram_id,code) SELECT NEW.telegram_id,''gpt6'' WHERE NEW.kind=''gpt6'';
END'),('astra_bonus_awards26','table','CREATE TABLE astra_bonus_awards26 (
 award_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,
 subject_generation TEXT NOT NULL,kind TEXT NOT NULL,day TEXT NOT NULL,amount INTEGER NOT NULL,key_id TEXT NOT NULL,reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,
 UNIQUE(generation,kind,reference),CHECK(length(day)=10 AND date(day,''+0 days'')=day),
 CHECK((kind IN(''initial'',''gpt6'',''legacy_channel'',''legacy_referrer'',''inviter_channel'') AND amount=5) OR (kind=''legacy_initial'' AND amount=2) OR
 (kind=''daily'' AND amount=2) OR(kind=''legacy_daily'' AND amount=1) OR(kind IN(''first3'',''invitee'') AND amount=3) OR(kind=''weekly'' AND amount=4) OR(kind=''thirty'' AND amount=6) OR(kind=''channel'' AND amount=15) OR(kind=''referrer'' AND amount=10))
)'),('astra_bonus_command_guard26','trigger','CREATE TRIGGER astra_bonus_command_guard26 BEFORE INSERT ON astra_bonus_commands26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE notice_approved=1 AND active_key_id IS NOT NULL AND unsafe_until<=NEW.awarded_at) OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=NEW.telegram_id AND seeded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''channel'' AND (NEW.verified_channel IS NULL OR length(NEW.verified_channel)<6) THEN RAISE(ABORT,''Verified membership required'') END;
 -- Both referral credits must be eligible before either is posted. One existing right blocks the whole new pair.
 SELECT CASE WHEN NEW.kind=''referral'' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_profiles26 p ON p.telegram_id=c.inviter AND p.generation=c.inviter_generation JOIN astra_users u ON u.telegram_id=c.invitee WHERE c.invitee=NEW.telegram_id AND c.status=''pending'' AND p.seeded=1 AND u.zodiac IS NOT NULL)
 OR EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=a.invitee_hash WHERE a.telegram_id=NEW.telegram_id AND f.purpose IN(''inviter_referral'',''invitee_welcome'') AND f.reference=''once'' AND f.expires_at>NEW.awarded_at)) THEN RAISE(IGNORE) END;
END'),('astra_bonus_command_post26','trigger','CREATE TRIGGER astra_bonus_command_post26 AFTER INSERT ON astra_bonus_commands26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':initial:''||''once'',r.telegram_id,r.generation,r.generation,''initial'',NEW.day,5,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''initial'' AND r.mode=''new'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':legacy_initial:''||''once'',r.telegram_id,r.generation,r.generation,''legacy_initial'',NEW.day,2,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''initial'' AND r.mode=''legacy'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':gpt6:''||''once'',r.telegram_id,r.generation,r.generation,''gpt6'',NEW.day,5,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''gpt6'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':legacy_daily:''||NEW.day,r.telegram_id,r.generation,r.generation,''legacy_daily'',NEW.day,1,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''legacy_daily'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':channel:''||''once'',r.telegram_id,r.generation,r.generation,''channel'',NEW.day,15,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''channel'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':legacy_channel:''||''once'',r.telegram_id,r.generation,r.generation,''legacy_channel'',NEW.day,5,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''channel'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':referrer:''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''referrer'',NEW.day,10,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''referral'' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''new'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':legacy_referrer:''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''legacy_referrer'',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''referral'' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''legacy'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':invitee:''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''invitee'',NEW.day,3,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''referral'' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''new'');

 SELECT CASE WHEN NEW.kind=''referral'' AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 c WHERE c.invitee=NEW.telegram_id AND c.mode=''new'') AND ((SELECT count(*) FROM astra_bonus_awards26 a WHERE a.reference=(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND a.kind IN(''referrer'',''invitee'')) NOT IN(0,2)) THEN RAISE(ABORT,''Referral pair incomplete'') END;
 UPDATE astra_bonus_referrals26 SET status=''paid'',confirmed_day=NEW.day WHERE invitee=NEW.telegram_id AND NEW.kind=''referral'' AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a WHERE a.reference=invitee_generation AND a.kind IN(''referrer'',''legacy_referrer''));
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id AND status=''paid'');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':inviter_channel:''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''inviter_channel'',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind IN(''channel'',''referral''));
 DELETE FROM astra_bonus_commands26 WHERE command_id=NEW.command_id;
END'),('astra_bonus_commands26','table','CREATE TABLE astra_bonus_commands26 (
 command_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 kind TEXT NOT NULL CHECK(kind IN(''initial'',''gpt6'',''referral'',''channel'',''legacy_daily'')),day TEXT NOT NULL,awarded_at INTEGER NOT NULL,verified_channel TEXT
)'),('astra_bonus_day_guard26','trigger','CREATE TRIGGER astra_bonus_day_guard26 BEFORE INSERT ON astra_bonus_days26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE enabled=1 AND activated=1 AND notice_approved=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy_events e JOIN astra_users u ON u.telegram_id=e.telegram_id WHERE e.update_id=NEW.event_id AND e.telegram_id=NEW.telegram_id AND e.day=NEW.day AND e.legacy=0 AND u.zodiac IS NOT NULL) THEN RAISE(ABORT,''Durable private event required'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day>NEW.day) AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''Out-of-order day'') END;
 SELECT CASE WHEN NEW.streak<>coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=date(NEW.day,''-1 day'')),0)+1 THEN RAISE(ABORT,''Invalid streak'') END;
END'),('astra_bonus_day_immutable26','trigger','CREATE TRIGGER astra_bonus_day_immutable26 BEFORE UPDATE ON astra_bonus_days26 BEGIN SELECT RAISE(ABORT,''Day immutable''); END'),('astra_bonus_day_post26','trigger','CREATE TRIGGER astra_bonus_day_post26 AFTER INSERT ON astra_bonus_days26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':daily:''||NEW.day,r.telegram_id,r.generation,r.generation,''daily'',NEW.day,2,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (1);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':first3:''||''once'',r.telegram_id,r.generation,r.generation,''first3'',NEW.day,3,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak>=3);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':weekly:''||NEW.day,r.telegram_id,r.generation,r.generation,''weekly'',NEW.day,4,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak%7=0);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''grant26:''||r.generation||'':thirty:''||''once'',r.telegram_id,r.generation,r.generation,''thirty'',NEW.day,6,p.active_key_id,''once'',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)>=30);
END'),('astra_bonus_days26','table','CREATE TABLE astra_bonus_days26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id),awarded_at INTEGER NOT NULL,PRIMARY KEY(telegram_id,day),CHECK(length(day)=10 AND date(day,''+0 days'')=day)
)'),('astra_bonus_erase26','trigger','CREATE TRIGGER astra_bonus_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_bonus_commands26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_days26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_aliases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_awards26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_referrals26 WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id;
END'),('astra_bonus_fences26','table','CREATE TABLE astra_bonus_fences26 (
 key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),subject_hash TEXT NOT NULL CHECK(length(subject_hash)=64),
 purpose TEXT NOT NULL CHECK(purpose IN(''initial'',''daily'',''first3'',''weekly'',''thirty'',''gpt6'',''channel'',''invitee_welcome'',''inviter_referral'',''inviter_channel'')),
 reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,expires_at INTEGER NOT NULL CHECK(expires_at=awarded_at+2592000),
 PRIMARY KEY(key_id,subject_hash,purpose,reference)
)'),('astra_bonus_keys26','table','CREATE TABLE astra_bonus_keys26 (key_id TEXT PRIMARY KEY,check_hmac TEXT NOT NULL CHECK(length(check_hmac)=64),added_at INTEGER NOT NULL)'),('astra_bonus_profiles26','table','CREATE TABLE astra_bonus_profiles26 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL UNIQUE,
 mode TEXT NOT NULL CHECK(mode IN(''existing'',''legacy'',''new'')),registered_day TEXT NOT NULL,seeded INTEGER NOT NULL DEFAULT 0 CHECK(seeded IN(0,1)),seed_cursor INTEGER NOT NULL DEFAULT 0
)'),('astra_bonus_referral_immutable26','trigger','CREATE TRIGGER astra_bonus_referral_immutable26 BEFORE UPDATE ON astra_bonus_referrals26 WHEN NEW.invitee<>OLD.invitee OR NEW.invitee_generation<>OLD.invitee_generation OR NEW.inviter_generation IS NOT OLD.inviter_generation OR NEW.mode<>OLD.mode OR NEW.created_day<>OLD.created_day OR(NEW.inviter IS NOT OLD.inviter AND NEW.inviter IS NOT NULL) OR(OLD.status IN(''paid'',''cancelled'') AND NEW.status<>OLD.status) BEGIN SELECT RAISE(ABORT,''Original referral contract immutable''); END'),('astra_bonus_referrals26','table','CREATE TABLE astra_bonus_referrals26 (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,inviter INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 inviter_generation TEXT,invitee_generation TEXT NOT NULL UNIQUE,mode TEXT NOT NULL CHECK(mode IN(''legacy'',''new'')),
 status TEXT NOT NULL CHECK(status IN(''pending'',''paid'',''cancelled'')),created_day TEXT NOT NULL,confirmed_day TEXT,CHECK(inviter IS NULL OR inviter<>invitee)
)'),('astra_bonus_referrer_erasing26','trigger','CREATE TRIGGER astra_bonus_referrer_erasing26 BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_bonus_referrals26 SET inviter=NULL,status=CASE WHEN status=''pending'' THEN ''cancelled'' ELSE status END WHERE inviter=OLD.telegram_id;
 -- Never retain an un-HMACed deleted ID if observable old rights could not be seeded.
 UPDATE astra_patch26 SET unsafe_until=max(unsafe_until,unixepoch()+2592000) WHERE singleton=1 AND EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id AND seeded=0) AND EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id AND delta>0 AND reason<>''opening'' AND unixepoch(created_at)>unixepoch()-2592000);
END'),('astra_broadcast_erase03','trigger','CREATE TRIGGER astra_broadcast_erase03 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id;
END'),('astra_broadcast_guard03','trigger','CREATE TRIGGER astra_broadcast_guard03 BEFORE INSERT ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.state<>''sending'' OR NEW.attempts<>1 THEN RAISE(ABORT,''New broadcast starts with one sending attempt'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_broadcast_jobs b WHERE b.telegram_id=NEW.telegram_id AND b.day=NEW.day)
  AND NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign AND u.notifications_enabled=1 AND(u.last_broadcast_day IS NULL OR u.last_broadcast_day<>NEW.day)) THEN RAISE(IGNORE) END;
END'),('astra_broadcast_jobs','table','CREATE TABLE astra_broadcast_jobs (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  day TEXT NOT NULL,
  delivery TEXT NOT NULL DEFAULT ''sending'',
  PRIMARY KEY(telegram_id,day)
)'),('astra_broadcast_legacy_guard03','trigger','CREATE TRIGGER astra_broadcast_legacy_guard03 BEFORE INSERT ON astra_broadcast_jobs
 WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day AND q.state=''sending'')
 BEGIN SELECT RAISE(IGNORE); END'),('astra_broadcast_marker03','trigger','CREATE TRIGGER astra_broadcast_marker03 AFTER INSERT ON astra_broadcast_outbox03 BEGIN
 INSERT INTO astra_broadcast_jobs(telegram_id,day,delivery) VALUES(NEW.telegram_id,NEW.day,''sending'');
END'),('astra_broadcast_outbox03','table','CREATE TABLE astra_broadcast_outbox03 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,sign TEXT NOT NULL,state TEXT NOT NULL CHECK(state IN(''sending'',''sent'',''retry'',''blocked'',''failed'',''unknown'',''cancelled'',''expired'')),
 attempts INTEGER NOT NULL CHECK(attempts BETWEEN 1 AND 3),token TEXT NOT NULL,
 not_before INTEGER NOT NULL DEFAULT 0,last_try_at INTEGER NOT NULL,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 2),
 last_code INTEGER,last_reason TEXT,updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(telegram_id,day),
 CHECK(length(day)=10 AND date(day,''+0 days'')=day)
)'),('astra_broadcast_purge03','trigger','CREATE TRIGGER astra_broadcast_purge03 BEFORE DELETE ON astra_broadcast_jobs BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END'),('astra_broadcast_runtime03','table','CREATE TABLE astra_broadcast_runtime03 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,
 cooldown_until INTEGER NOT NULL DEFAULT 0,migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1))
)'),('astra_broadcast_sync03','trigger','CREATE TRIGGER astra_broadcast_sync03 AFTER UPDATE ON astra_broadcast_outbox03 BEGIN
 UPDATE astra_broadcast_jobs SET delivery=CASE WHEN NEW.state IN(''blocked'',''failed'') THEN ''rejected'' ELSE NEW.state END WHERE telegram_id=NEW.telegram_id AND day=NEW.day;
 UPDATE astra_users SET last_broadcast_day=NEW.day WHERE telegram_id=NEW.telegram_id AND NEW.state=''sent'' AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_users SET notifications_enabled=0 WHERE telegram_id=NEW.telegram_id AND NEW.state=''blocked'' AND NEW.last_code=403 AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
END'),('astra_broadcast_update_guard03','trigger','CREATE TRIGGER astra_broadcast_update_guard03 BEFORE UPDATE ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.day<>OLD.day OR NEW.generation<>OLD.generation OR NEW.sign<>OLD.sign THEN RAISE(ABORT,''Broadcast identity immutable'') END;
 SELECT CASE WHEN NEW.state=''sending'' AND (OLD.state<>''retry'' OR NEW.attempts<>OLD.attempts+1 OR NEW.token=OLD.token) THEN RAISE(ABORT,''Only due retry can restart'') END;
 SELECT CASE WHEN NEW.state<>''sending'' AND(OLD.state NOT IN(''sending'',''retry'') OR NEW.attempts<>OLD.attempts OR NEW.token<>OLD.token) THEN RAISE(ABORT,''Broadcast terminal state immutable'') END;
END'),('astra_consent_complete28','trigger','CREATE TRIGGER astra_consent_complete28 BEFORE UPDATE OF migration_done ON astra_consent_runtime28 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_consent_erase28'',''trigger'',''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_consent_insert28'',''trigger'',''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''Consent profile missing'''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''Consent starts pending'''') END;
END''),(''astra_consent_off28'',''trigger'',''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''),(''astra_consent_runtime28'',''table'',''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''consent28-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''),(''astra_consent_sync28'',''trigger'',''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''cancelled'''',last_reason=''''consent_revision_changed'''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''sending'''',''''retry'''');
END''),(''astra_consent_update28'',''trigger'',''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''Consent identity immutable'''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''daily-forecast-v1'''' AND NEW.source=''''explicit_private_button'''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''working'''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''Invalid consent transition'''') END;
END''),(''astra_delivery_capture_insert28'',''trigger'',''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_capture_update28'',''trigger'',''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_consent28'',''table'',''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''daily-forecast-v1''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''),(''astra_delivery_erase28'',''trigger'',''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''),(''astra_delivery_guard_insert28'',''trigger'',''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_delivery_guard_update28'',''trigger'',''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_notification_consent28'',''table'',''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''daily-forecast-v1'''' AND consent_at>0 AND source=''''explicit_private_button'''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''*[^a-f0-9]*'''' AND pending_revision=revision AND pending_version=''''daily-forecast-v1'''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''),(''idx_consent28_active'',''index'',''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''),(''idx_consent28_pending'',''index'',''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''Consent schema definition mismatch'') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_runtime03 WHERE singleton=1 AND migration_done=1) THEN RAISE(ABORT,''0027 incomplete'') END;
END'),('astra_consent_erase28','trigger','CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END'),('astra_consent_insert28','trigger','CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''Consent profile missing'') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''Consent starts pending'') END;
END'),('astra_consent_off28','trigger','CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END'),('astra_consent_runtime28','table','CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''consent28-v1''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)'),('astra_consent_sync28','trigger','CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''cancelled'',last_reason=''consent_revision_changed'' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''sending'',''retry'');
END'),('astra_consent_update28','trigger','CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''Consent identity immutable'') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''daily-forecast-v1'' AND NEW.source=''explicit_private_button'' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''working'')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''Invalid consent transition'') END;
END'),('astra_debt_repayment_guard','trigger','CREATE TRIGGER astra_debt_repayment_guard BEFORE INSERT ON astra_debt_repayments BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_wallet_ledger l JOIN astra_refund_accounts a ON a.payer_id=l.telegram_id JOIN astra_users u ON u.telegram_id=l.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE p.generation=NEW.generation AND NEW.credit_key=NEW.generation||'':''||NEW.ledger_key AND l.idempotency_key=NEW.ledger_key AND l.telegram_id=NEW.payer_id AND NEW.amount=min(l.delta,a.debt) AND l.delta>0 AND u.balance>=NEW.amount) THEN RAISE(ABORT,''Invalid debt repayment'') END;
END'),('astra_debt_repayment_immutable','trigger','CREATE TRIGGER astra_debt_repayment_immutable BEFORE UPDATE ON astra_debt_repayments BEGIN SELECT RAISE(ABORT,''Debt repayment immutable''); END'),('astra_debt_repayment_post','trigger','CREATE TRIGGER astra_debt_repayment_post AFTER INSERT ON astra_debt_repayments BEGIN
 UPDATE astra_users SET balance=balance-NEW.amount WHERE telegram_id=NEW.payer_id;
 UPDATE astra_refund_accounts SET debt=debt-NEW.amount,updated_at=CURRENT_TIMESTAMP WHERE payer_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''debt:''||NEW.credit_key,NEW.payer_id,-NEW.amount,''refund:repayment'');
END'),('astra_debt_repayments','table','CREATE TABLE astra_debt_repayments (
 credit_key TEXT PRIMARY KEY, ledger_key TEXT NOT NULL, generation TEXT NOT NULL, payer_id INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/2' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_delivery_capture_insert28','trigger','CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''sending'' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END'),('astra_delivery_capture_update28','trigger','CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''sending'' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END'),('astra_delivery_consent28','table','CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''daily-forecast-v1''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)'),('astra_delivery_erase28','trigger','CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END'),('astra_delivery_guard_insert28','trigger','CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''sending'' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''daily-forecast-v1'' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''consent28-v1'' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END'),('astra_delivery_guard_update28','trigger','CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''sending'' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''daily-forecast-v1'' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''consent28-v1'' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END'),('astra_erase','trigger','CREATE TRIGGER astra_erase AFTER DELETE ON astra_users BEGIN
  UPDATE astra_operations SET source_id=NULL WHERE source_id=OLD.telegram_id;
  UPDATE astra_users SET referrer_id=NULL WHERE referrer_id=OLD.telegram_id;
  DELETE FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_tarot_requests WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_operations WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_update_jobs WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_broadcast_jobs WHERE telegram_id=OLD.telegram_id;
END'),('astra_external_refunds','table','CREATE TABLE astra_external_refunds (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, order_id TEXT, payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL,
 source TEXT NOT NULL CHECK(source IN (''api'',''message'',''reconcile'')), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_forecast_daily','table','CREATE TABLE astra_forecast_daily (
 sign TEXT NOT NULL CHECK(sign IN (''aries'',''taurus'',''gemini'',''cancer'',''leo'',''virgo'',''libra'',''scorpio'',''sagittarius'',''capricorn'',''aquarius'',''pisces'')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day),
 locale TEXT NOT NULL CHECK(locale=''ru''),
 free_text TEXT NOT NULL CHECK(length(trim(free_text))>0),
 extended_text TEXT NOT NULL CHECK(length(trim(extended_text))>0),
 number INTEGER NOT NULL CHECK(number BETWEEN 1 AND 9),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''legacy-hash-v1''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(sign,day,locale)
)'),('astra_forecast_daily_immutable','trigger','CREATE TRIGGER astra_forecast_daily_immutable BEFORE UPDATE ON astra_forecast_daily BEGIN
 SELECT RAISE(ABORT,''Forecast cache is immutable'');
END'),('astra_forecast_erase','trigger','CREATE TRIGGER astra_forecast_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_forecast_unlocks WHERE telegram_id=OLD.telegram_id;
END'),('astra_forecast_guard','trigger','CREATE TRIGGER astra_forecast_guard BEFORE INSERT ON astra_forecast_unlocks BEGIN
 SELECT CASE WHEN NEW.price<>4 OR date(NEW.day,''+0 days'') IS NULL OR date(NEW.day,''+0 days'')<>NEW.day
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND balance>=4)
   THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac=NEW.sign)
   THEN RAISE(ABORT,''Forecast snapshot missing'') END;
END'),('astra_forecast_post','trigger','CREATE TRIGGER astra_forecast_post AFTER INSERT ON astra_forecast_unlocks BEGIN
 UPDATE astra_users SET balance=balance-4 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
  VALUES(''forecast:extended:''||NEW.telegram_id||'':''||NEW.day,NULL,NEW.telegram_id,-4,''forecast:extended'');
END'),('astra_forecast_unlock_immutable','trigger','CREATE TRIGGER astra_forecast_unlock_immutable BEFORE UPDATE ON astra_forecast_unlocks BEGIN
 SELECT RAISE(ABORT,''Paid forecast is immutable'');
END'),('astra_forecast_unlocks','table','CREATE TABLE astra_forecast_unlocks (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day),
 sign TEXT NOT NULL,
 locale TEXT NOT NULL CHECK(locale=''ru''),
 price INTEGER NOT NULL CHECK(price=4),
 result_text TEXT NOT NULL CHECK(length(trim(result_text))>0),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''legacy-hash-v1''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(telegram_id,day),
 CHECK(length(sign)=64 AND sign GLOB ''enc1.*'' AND result_text GLOB ''enc1.*'' AND json_type(source_tags,''$.vault'') IS ''text'' AND json_extract(source_tags,''$.vault'') GLOB ''enc1.*'')
)'),('astra_notification_consent28','table','CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''daily-forecast-v1'' AND consent_at>0 AND source=''explicit_private_button'' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''*[^a-f0-9]*'' AND pending_revision=revision AND pending_version=''daily-forecast-v1'' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)'),('astra_old_day_disabled26','trigger','CREATE TRIGGER astra_old_day_disabled26 BEFORE INSERT ON astra_policy_days BEGIN SELECT RAISE(IGNORE); END'),('astra_old_reward_disabled26','trigger','CREATE TRIGGER astra_old_reward_disabled26 BEFORE INSERT ON astra_reward_claims BEGIN SELECT RAISE(IGNORE); END'),('astra_old_shell_disabled26','trigger','CREATE TRIGGER astra_old_shell_disabled26 BEFORE INSERT ON astra_shell_rewards
 WHEN NOT EXISTS(SELECT 1 FROM astra_bonus_awards26 WHERE telegram_id=NEW.telegram_id AND kind=''gpt6'') BEGIN SELECT RAISE(IGNORE); END'),('astra_operation_guard26','trigger','CREATE TRIGGER astra_operation_guard26 BEFORE INSERT ON astra_operations BEGIN
 SELECT CASE WHEN NEW.reason<>''tarot'' THEN RAISE(IGNORE) END;
 -- New -3 requests are obsolete. Fulfilment may only read a previously paid operation.
 SELECT RAISE(IGNORE);
END'),('astra_operation_post','trigger','CREATE TRIGGER astra_operation_post AFTER INSERT ON astra_operations BEGIN
  UPDATE astra_users SET balance=balance+NEW.delta,
    last_gift_day=CASE WHEN NEW.reason=''daily'' THEN NEW.day ELSE last_gift_day END,
    channel_rewarded=CASE WHEN NEW.reason=''channel'' THEN 1 ELSE channel_rewarded END
    WHERE telegram_id=NEW.telegram_id;
  INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
    VALUES(NEW.operation_id,NEW.operation_id,NEW.telegram_id,NEW.delta,NEW.reason);
END'),('astra_operations','table','CREATE TABLE astra_operations (
  operation_id TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  source_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
  reason TEXT NOT NULL CHECK(reason IN (''daily'',''channel'',''referral'',''tarot'')),
  delta INTEGER NOT NULL,
  day TEXT,
  result TEXT,
  delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN (''pending'',''sending'',''sent'',''retry'',''unknown'',''rejected'')),
  lease TEXT,
  lease_until INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK((reason=''daily'' AND delta=1 AND day IS NOT NULL) OR
        (reason IN (''channel'',''referral'') AND delta=5) OR
        (reason=''tarot'' AND delta=-3 AND result IS NOT NULL))
)'),('astra_orders_delete26','trigger','CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders36 WHERE order_id=OLD.order_id;
END'),('astra_orders_index_new26','trigger','CREATE TRIGGER astra_orders_index_new26 AFTER INSERT ON astra_payment_orders26 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END'),('astra_orders_index_new36','trigger','CREATE TRIGGER astra_orders_index_new36 AFTER INSERT ON astra_payment_orders36 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END'),('astra_orders_index_old26','trigger','CREATE TRIGGER astra_orders_index_old26 AFTER INSERT ON astra_payment_orders BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END'),('astra_orders_insert26','trigger','CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders36(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,''created''),coalesce(NEW.delivery,''pending''),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END'),('astra_orders_unindex_new26','trigger','CREATE TRIGGER astra_orders_unindex_new26 AFTER DELETE ON astra_payment_orders26 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END'),('astra_orders_unindex_new36','trigger','CREATE TRIGGER astra_orders_unindex_new36 AFTER DELETE ON astra_payment_orders36 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END'),('astra_orders_unindex_old26','trigger','CREATE TRIGGER astra_orders_unindex_old26 AFTER DELETE ON astra_payment_orders BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END'),('astra_orders_update26','trigger','CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 SELECT CASE WHEN NEW.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id
   AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE precheckout_id=NEW.precheckout_id AND order_id<>OLD.order_id)
   THEN RAISE(ABORT,''STARS36_PRECHECKOUT'') END;
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders36 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END'),('astra_owner251','table','CREATE TABLE astra_owner251(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''owner251-v1'' CHECK(version=''owner251-v1''),
 state TEXT NOT NULL DEFAULT ''unconfigured'' CHECK(state IN(''unconfigured'',''pending'',''enrolled'',''revoked'')),
 bot_id INTEGER,build_sha256 TEXT,parent_sha256 TEXT,challenge_hash TEXT,expires_at INTEGER,
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,owner_generation TEXT,
 claim_update INTEGER,claim_message INTEGER,claimed_at INTEGER,proof_mac TEXT,
 CHECK(owner_id IS NULL OR(typeof(owner_id)=''integer'' AND owner_id>0)),
 CHECK(build_sha256 IS NULL OR(length(build_sha256)=64 AND build_sha256 NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(parent_sha256 IS NULL OR(length(parent_sha256)=64 AND parent_sha256 NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(challenge_hash IS NULL OR(length(challenge_hash)=64 AND challenge_hash NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(proof_mac IS NULL OR(length(proof_mac)=64 AND proof_mac NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(coalesce((state=''unconfigured'' AND bot_id IS NULL AND build_sha256 IS NULL AND parent_sha256 IS NULL AND challenge_hash IS NULL AND expires_at IS NULL AND owner_id IS NULL AND owner_generation IS NULL AND claim_update IS NULL AND claim_message IS NULL AND claimed_at IS NULL AND proof_mac IS NULL)
 OR(state IN(''pending'',''enrolled'',''revoked'') AND typeof(bot_id)=''integer'' AND bot_id>0 AND bot_id<4503599627370496 AND build_sha256 IS NOT NULL AND parent_sha256 IS NOT NULL AND challenge_hash IS NOT NULL AND typeof(expires_at)=''integer'' AND expires_at>0 AND(
 (state IN(''pending'',''revoked'') AND owner_id IS NULL AND owner_generation IS NULL AND claim_update IS NULL AND claim_message IS NULL AND claimed_at IS NULL AND proof_mac IS NULL)
 OR(state=''enrolled'' AND owner_generation IS NOT NULL AND length(owner_generation)BETWEEN 1 AND 128 AND typeof(claim_update)=''integer'' AND claim_update>=0 AND typeof(claim_message)=''integer'' AND claim_message>0 AND typeof(claimed_at)=''integer'' AND claimed_at>0 AND proof_mac IS NOT NULL)
 )),0))
)'),('astra_owner_delete251','trigger','CREATE TRIGGER astra_owner_delete251 BEFORE DELETE ON astra_owner251 BEGIN SELECT RAISE(ABORT,''OWNER_CONFIGURATION_REQUIRED'');END'),('astra_owner_guard251','trigger','CREATE TRIGGER astra_owner_guard251 BEFORE UPDATE ON astra_owner251 BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version THEN RAISE(ABORT,''OWNER_CONFIGURATION_IMMUTABLE'')END;
 SELECT CASE WHEN NOT coalesce((
  OLD.state IN(''unconfigured'',''revoked'',''pending'') AND OLD.owner_id IS NULL AND NEW.state=''pending'' AND NEW.owner_id IS NULL AND NEW.owner_generation IS NULL AND NEW.claim_update IS NULL AND NEW.claim_message IS NULL AND NEW.claimed_at IS NULL AND NEW.proof_mac IS NULL AND NEW.bot_id>0 AND length(NEW.build_sha256)=64 AND length(NEW.parent_sha256)=64 AND length(NEW.challenge_hash)=64 AND NEW.challenge_hash IS NOT OLD.challenge_hash AND NEW.expires_at=unixepoch()+900
  OR OLD.state=''pending'' AND OLD.owner_id IS NULL AND OLD.expires_at>unixepoch() AND NEW.state=''enrolled'' AND NEW.bot_id=OLD.bot_id AND NEW.build_sha256=OLD.build_sha256 AND NEW.parent_sha256=OLD.parent_sha256 AND NEW.challenge_hash=OLD.challenge_hash AND NEW.expires_at=OLD.expires_at AND NEW.claimed_at BETWEEN unixepoch()-5 AND unixepoch() AND NEW.claim_update>=0 AND NEW.claim_message>0 AND length(NEW.proof_mac)=64 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id)WHERE u.telegram_id=NEW.owner_id AND p.generation=NEW.owner_generation AND u.zodiac IS NOT NULL)
  OR OLD.state=''enrolled'' AND NEW.state=''enrolled'' AND OLD.owner_id IS NOT NULL AND NEW.owner_id IS NULL AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.owner_id) AND NEW.owner_generation IS OLD.owner_generation AND NEW.bot_id IS OLD.bot_id AND NEW.build_sha256 IS OLD.build_sha256 AND NEW.parent_sha256 IS OLD.parent_sha256 AND NEW.challenge_hash IS OLD.challenge_hash AND NEW.expires_at IS OLD.expires_at AND NEW.claim_update IS OLD.claim_update AND NEW.claim_message IS OLD.claim_message AND NEW.claimed_at IS OLD.claimed_at AND NEW.proof_mac IS OLD.proof_mac
  OR OLD.state=''enrolled'' AND NEW.state=''revoked'' AND NEW.owner_id IS NULL AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.owner_id) AND NEW.owner_generation IS NULL AND NEW.claim_update IS NULL AND NEW.claim_message IS NULL AND NEW.claimed_at IS NULL AND NEW.proof_mac IS NULL AND NEW.bot_id IS OLD.bot_id AND NEW.build_sha256 IS OLD.build_sha256 AND NEW.parent_sha256 IS OLD.parent_sha256 AND NEW.challenge_hash IS OLD.challenge_hash AND NEW.expires_at IS OLD.expires_at
 ),0)THEN RAISE(ABORT,''OWNER_TRANSITION_FORBIDDEN'')END;
END'),('astra_owner_insert251','trigger','CREATE TRIGGER astra_owner_insert251 BEFORE INSERT ON astra_owner251 WHEN EXISTS(SELECT 1 FROM astra_owner251) BEGIN SELECT RAISE(ABORT,''OWNER_CONFIGURATION_EXISTS'');END'),('astra_owner_null251','trigger','CREATE TRIGGER astra_owner_null251 AFTER UPDATE OF owner_id ON astra_owner251 WHEN OLD.owner_id IS NOT NULL AND NEW.owner_id IS NULL BEGIN
 UPDATE astra_owner251 SET state=''revoked'',owner_generation=NULL,claim_update=NULL,claim_message=NULL,claimed_at=NULL,proof_mac=NULL WHERE singleton=1;
END'),('astra_patch26','table','CREATE TABLE astra_patch26 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''policy-v3'' CHECK(version=''policy-v3''),
 source_policy_idle INTEGER NOT NULL CHECK(source_policy_idle=1), enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 start_day TEXT,activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN(0,1)),notice_approved INTEGER NOT NULL DEFAULT 0 CHECK(notice_approved IN(0,1)),
 active_key_id TEXT, unsafe_until INTEGER NOT NULL DEFAULT 0,installed_at INTEGER NOT NULL DEFAULT(unixepoch()),migration_done INTEGER NOT NULL DEFAULT 0,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''+0 days'')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL),CHECK(enabled=0 OR (notice_approved=1 AND active_key_id IS NOT NULL))
)'),('astra_patch_policy_guard26','trigger','CREATE TRIGGER astra_patch_policy_guard26 BEFORE UPDATE ON astra_patch26 WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR(OLD.activated=1 AND NEW.activated<>1) OR NEW.version<>OLD.version BEGIN SELECT RAISE(ABORT,''Patch policy immutable''); END'),('astra_payment_anomalies','table','CREATE TABLE astra_payment_anomalies (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, payer_id INTEGER NOT NULL, payload TEXT NOT NULL, currency TEXT NOT NULL, xtr INTEGER NOT NULL,
 scope TEXT NOT NULL, reason TEXT NOT NULL, status TEXT NOT NULL DEFAULT ''needs_review'', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_payment_audit','table','CREATE TABLE astra_payment_audit (
 audit_id TEXT PRIMARY KEY,kind TEXT NOT NULL,charge_hash TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_payment_erase26','trigger','CREATE TRIGGER astra_payment_erase26 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders26 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders26 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts26 r WHERE r.order_id=astra_payment_orders26.order_id);
END'),('astra_payment_erase36','trigger','CREATE TRIGGER astra_payment_erase36 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders36 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders36 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts36 r WHERE r.order_id=astra_payment_orders36.order_id);
END'),('astra_payment_order_guard36','trigger','CREATE TRIGGER astra_payment_order_guard36 BEFORE INSERT ON astra_payment_orders36 BEGIN
 SELECT CASE WHEN NEW.owner_id IS NOT NEW.payer_id OR NEW.status<>''created'' OR NEW.delivery<>''pending''
  OR NEW.invoice_lease IS NOT NULL OR NEW.precheckout_id IS NOT NULL OR NEW.payload<>''a24:''||NEW.order_id
  OR NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.payer_id)
  OR NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND stars_enabled=1 AND payment_scope=NEW.scope
    AND terms_version=NEW.terms_version AND retention_days=NEW.retention_days)
  OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload
    OR (payer_id=NEW.payer_id AND request_key=NEW.request_key))
 THEN RAISE(ABORT,''STARS36_ORDER'') END;
END'),('astra_payment_order_index26','table','CREATE TABLE astra_payment_order_index26 (seq INTEGER PRIMARY KEY AUTOINCREMENT,order_id TEXT NOT NULL UNIQUE)'),('astra_payment_order_snapshot','trigger','CREATE TRIGGER astra_payment_order_snapshot BEFORE UPDATE ON astra_payment_orders WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Order price snapshot immutable''); END'),('astra_payment_order_snapshot26','trigger','CREATE TRIGGER astra_payment_order_snapshot26 BEFORE UPDATE ON astra_payment_orders26 WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Order price snapshot immutable''); END'),('astra_payment_order_snapshot36','trigger','CREATE TRIGGER astra_payment_order_snapshot36 BEFORE UPDATE ON astra_payment_orders36 WHEN (NEW.owner_id IS NOT NULL AND NEW.owner_id IS NOT OLD.owner_id) OR (OLD.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id) OR NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Order price snapshot immutable''); END'),('astra_payment_orders','table','CREATE TABLE astra_payment_orders (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''stars-pack-v1''), scope TEXT NOT NULL CHECK(scope IN (''test'',''production'')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''created'' CHECK(status IN (''created'',''invoiced'',''confirmed'',''credited'',''refund_requested'',''refund_in_progress'',''refunded'',''needs_review'')),
 delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN (''pending'',''sending'',''sent'',''unknown'',''failed'')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=100) OR (package=25 AND xtr=25 AND dust=270) OR (package=50 AND xtr=50 AND dust=570))
)'),('astra_payment_orders26','table','CREATE TABLE astra_payment_orders26 (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''stars-pack-v2''), scope TEXT NOT NULL CHECK(scope IN (''test'',''production'')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''created'' CHECK(status IN (''created'',''invoiced'',''confirmed'',''credited'',''refund_requested'',''refund_in_progress'',''refunded'',''needs_review'')),
 delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN (''pending'',''sending'',''sent'',''unknown'',''failed'')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=40) OR (package=25 AND xtr=25 AND dust=110) OR (package=50 AND xtr=50 AND dust=240))
)'),('astra_payment_orders36','table','CREATE TABLE astra_payment_orders36 (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''stars-pack-v3''), scope TEXT NOT NULL CHECK(scope IN (''test'',''production'')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''created'' CHECK(status IN (''created'',''invoiced'',''confirmed'',''credited'',''refund_requested'',''refund_in_progress'',''refunded'',''needs_review'')),
 delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN (''pending'',''sending'',''sent'',''unknown'',''failed'')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=48) OR (package=25 AND xtr=25 AND dust=132) OR (package=50 AND xtr=50 AND dust=288))
)'),('astra_payment_purge','trigger','CREATE TRIGGER astra_payment_purge BEFORE DELETE ON astra_payment_orders BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''Unresolved debt blocks payment erasure'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts WHERE order_id=OLD.order_id;
END'),('astra_payment_purge26','trigger','CREATE TRIGGER astra_payment_purge26 BEFORE DELETE ON astra_payment_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts26 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''Unresolved debt blocks payment erasure'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts26 WHERE order_id=OLD.order_id;
END'),('astra_payment_purge36','trigger','CREATE TRIGGER astra_payment_purge36 BEFORE DELETE ON astra_payment_orders36 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts36 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''Unresolved debt blocks payment erasure'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts36 WHERE order_id=OLD.order_id;
END'),('astra_payment_purge_closed','trigger','CREATE TRIGGER astra_payment_purge_closed AFTER DELETE ON astra_payment_orders
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END'),('astra_payment_purge_closed26','trigger','CREATE TRIGGER astra_payment_purge_closed26 AFTER DELETE ON astra_payment_orders26
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END'),('astra_payment_purge_closed36','trigger','CREATE TRIGGER astra_payment_purge_closed36 AFTER DELETE ON astra_payment_orders36
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END'),('astra_payment_receipt_guard','trigger','CREATE TRIGGER astra_payment_receipt_guard BEFORE INSERT ON astra_payment_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''paid'' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_payment_orders o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_payment_orders o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''XTR'') THEN RAISE(ABORT,''Payment snapshot mismatch'') END;
END'),('astra_payment_receipt_guard26','trigger','CREATE TRIGGER astra_payment_receipt_guard26 BEFORE INSERT ON astra_payment_receipts26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''paid'' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''XTR'') THEN RAISE(ABORT,''Payment snapshot mismatch'') END;
END'),('astra_payment_receipt_guard36','trigger','CREATE TRIGGER astra_payment_receipt_guard36 BEFORE INSERT ON astra_payment_receipts36 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust>0 AND (
   EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''stars:''||NEW.charge_hash)
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id AND typeof(balance)=''integer''
       AND balance BETWEEN 0 AND 9007199254740991-NEW.credited_dust))
   THEN RAISE(ABORT,''STARS36_BALANCE'') END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''paid'' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''XTR'') THEN RAISE(ABORT,''Payment snapshot mismatch'') END;
END'),('astra_payment_receipt_immutable','trigger','CREATE TRIGGER astra_payment_receipt_immutable BEFORE UPDATE ON astra_payment_receipts BEGIN SELECT RAISE(ABORT,''Payment proof immutable''); END'),('astra_payment_receipt_immutable26','trigger','CREATE TRIGGER astra_payment_receipt_immutable26 BEFORE UPDATE ON astra_payment_receipts26 BEGIN SELECT RAISE(ABORT,''Payment proof immutable''); END'),('astra_payment_receipt_immutable36','trigger','CREATE TRIGGER astra_payment_receipt_immutable36 BEFORE UPDATE ON astra_payment_receipts36 BEGIN SELECT RAISE(ABORT,''Payment proof immutable''); END'),('astra_payment_receipt_post','trigger','CREATE TRIGGER astra_payment_receipt_post AFTER INSERT ON astra_payment_receipts BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''refunded'' THEN 1 ELSE 0 END FROM astra_payment_orders WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''stars:''||NEW.charge_hash,NEW.payer_id,credited_dust,''payment:stars'' FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_payment_orders SET status=CASE WHEN NEW.kind=''refunded'' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''refunded'' WHEN (SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash)>0 THEN ''credited'' ELSE ''needs_review'' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END'),('astra_payment_receipt_post26','trigger','CREATE TRIGGER astra_payment_receipt_post26 AFTER INSERT ON astra_payment_receipts26 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''refunded'' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''stars:''||NEW.charge_hash,NEW.payer_id,credited_dust,''payment:stars'' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''refunded'' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''refunded'' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''credited'' ELSE ''needs_review'' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END'),('astra_payment_receipt_post36','trigger','CREATE TRIGGER astra_payment_receipt_post36 AFTER INSERT ON astra_payment_receipts36 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''refunded'' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''stars:''||NEW.charge_hash,NEW.payer_id,credited_dust,''payment:stars'' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 SELECT CASE WHEN NEW.credited_dust>0 AND changes()<>1 THEN RAISE(ABORT,''STARS36_LEDGER'') END;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''refunded'' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''refunded'' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''credited'' ELSE ''needs_review'' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END'),('astra_payment_receipts','table','CREATE TABLE astra_payment_receipts (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''paid'',''refunded'')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_payment_receipts26','table','CREATE TABLE astra_payment_receipts26 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders26(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''paid'',''refunded'')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_payment_receipts36','table','CREATE TABLE astra_payment_receipts36 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders36(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''paid'',''refunded'')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_payment_tombstones','table','CREATE TABLE astra_payment_tombstones (charge_hash TEXT PRIMARY KEY CHECK(length(charge_hash)=64), xtr INTEGER NOT NULL CHECK(xtr>0), dust INTEGER NOT NULL CHECK(dust>=0), credited_dust INTEGER NOT NULL CHECK(credited_dust>=0 AND credited_dust<=dust), scope TEXT NOT NULL CHECK(scope IN (''test'',''production'')), refunded INTEGER NOT NULL DEFAULT 0 CHECK(refunded IN (0,1)), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)'),('astra_policy','table','CREATE TABLE astra_policy (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL DEFAULT ''policy-v2'' CHECK(version=''policy-v2''),
 enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)), start_day TEXT,
 activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN (0,1)), migration_done INTEGER NOT NULL DEFAULT 0,
 stars_enabled INTEGER NOT NULL DEFAULT 0 CHECK(stars_enabled IN (0,1)), payment_scope TEXT CHECK(payment_scope IN (''test'',''production'')),
 support TEXT, terms_version TEXT, retention_days INTEGER NOT NULL DEFAULT 0, verified_bot_id INTEGER,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''+0 days'') IS NOT NULL AND date(start_day,''+0 days'')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL)
)'),('astra_policy_date_guard','trigger','CREATE TRIGGER astra_policy_date_guard BEFORE UPDATE ON astra_policy WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR (OLD.activated=1 AND NEW.activated<>1) OR (OLD.verified_bot_id IS NOT NULL AND (NEW.verified_bot_id IS NULL OR NEW.verified_bot_id<>OLD.verified_bot_id)) OR NEW.version<>OLD.version OR (OLD.payment_scope IS NOT NULL AND (NEW.payment_scope IS NULL OR NEW.payment_scope<>OLD.payment_scope)) BEGIN SELECT RAISE(ABORT,''Policy cutover/scope immutable''); END'),('astra_policy_day_immutable','trigger','CREATE TRIGGER astra_policy_day_immutable BEFORE UPDATE ON astra_policy_days BEGIN SELECT RAISE(ABORT,''Policy day immutable''); END'),('astra_policy_days','table','CREATE TABLE astra_policy_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day), streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id), PRIMARY KEY(telegram_id,day)
)'),('astra_policy_erase','trigger','CREATE TRIGGER astra_policy_erase AFTER DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''pending'',''eligible'') THEN ''cancelled'' ELSE status END WHERE referrer=OLD.telegram_id;
 DELETE FROM astra_referral_payouts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_referral_contracts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_reward_claims WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_days WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_events WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_user_policy WHERE telegram_id=OLD.telegram_id;
 UPDATE astra_payment_orders SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts r WHERE r.order_id=astra_payment_orders.order_id);
END'),('astra_policy_events','table','CREATE TABLE astra_policy_events (
 update_id INTEGER PRIMARY KEY, telegram_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT, source TEXT NOT NULL CHECK(source IN (''message'',''callback'',''legacy'')),
 legacy INTEGER NOT NULL CHECK(legacy IN (0,1)), processed INTEGER NOT NULL DEFAULT 0 CHECK(processed IN (0,1)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK(legacy=1 OR (telegram_id IS NOT NULL AND length(day)=10 AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day))
)'),('astra_positive_debt','trigger','CREATE TRIGGER astra_positive_debt AFTER INSERT ON astra_wallet_ledger WHEN NEW.delta>0 AND EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0) BEGIN
 INSERT INTO astra_debt_repayments(credit_key,ledger_key,generation,payer_id,amount) SELECT p.generation||'':''||NEW.idempotency_key,NEW.idempotency_key,p.generation,NEW.telegram_id,min(NEW.delta,a.debt) FROM astra_refund_accounts a JOIN astra_user_policy p ON p.telegram_id=a.payer_id WHERE a.payer_id=NEW.telegram_id;
END'),('astra_processed_updates','table','CREATE TABLE astra_processed_updates (
  update_id INTEGER PRIMARY KEY,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_receipts_insert26','trigger','CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts36(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders36 WHERE order_id=NEW.order_id);
END'),('astra_referral_contracts','table','CREATE TABLE astra_referral_contracts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 referrer INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''legacy'',''v2'')),
 status TEXT NOT NULL CHECK(status IN (''pending'',''eligible'',''paid'',''cancelled'')), created_day TEXT NOT NULL, paid_day TEXT, CHECK(referrer IS NULL OR referrer<>invitee)
)'),('astra_referral_payout_guard','trigger','CREATE TRIGGER astra_referral_payout_guard BEFORE INSERT ON astra_referral_payouts BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_referral_contracts c JOIN astra_users u ON u.telegram_id=c.referrer JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee=NEW.invitee AND c.mode=''v2'' AND c.status=''eligible'' AND i.zodiac IS NOT NULL AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=c.invitee)>=2)
 THEN RAISE(IGNORE) END;
END'),('astra_referral_payout_post','trigger','CREATE TRIGGER astra_referral_payout_post AFTER INSERT ON astra_referral_payouts BEGIN
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''reward:''||p.generation||'':referrer:''||c.generation,c.referrer,p.generation,''referrer'',NEW.day,14,c.generation FROM astra_referral_contracts c JOIN astra_user_policy p ON p.telegram_id=c.referrer WHERE c.invitee=NEW.invitee;
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''reward:''||generation||'':invitee:''||generation,invitee,generation,''invitee'',NEW.day,4,generation FROM astra_referral_contracts WHERE invitee=NEW.invitee;
 UPDATE astra_referral_contracts SET status=''paid'',paid_day=NEW.day WHERE invitee=NEW.invitee;
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.invitee;
END'),('astra_referral_payouts','table','CREATE TABLE astra_referral_payouts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_referral_contracts(invitee) ON DELETE CASCADE,
 day TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_referrer_erasing','trigger','CREATE TRIGGER astra_referrer_erasing BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''pending'',''eligible'') THEN ''cancelled'' ELSE status END WHERE referrer=OLD.telegram_id;
END'),('astra_refund_account_erasing','trigger','CREATE TRIGGER astra_refund_account_erasing BEFORE DELETE ON astra_refund_accounts BEGIN
 SELECT CASE WHEN OLD.debt<>0 OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id) OR OLD.updated_at>=datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'') THEN RAISE(ABORT,''Refund account still required'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_external_refunds WHERE payer_id=OLD.payer_id);
 DELETE FROM astra_refund_settlements WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_external_refunds WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_payment_anomalies WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_debt_repayments WHERE payer_id=OLD.payer_id;
END'),('astra_refund_accounts','table','CREATE TABLE astra_refund_accounts (payer_id INTEGER PRIMARY KEY, debt INTEGER NOT NULL DEFAULT 0 CHECK(debt>=0), updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)'),('astra_refund_notice_guard','trigger','CREATE TRIGGER astra_refund_notice_guard BEFORE INSERT ON astra_external_refunds BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND refunded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_receipts26 r WHERE r.charge_hash=NEW.charge_hash AND (r.charge_id<>NEW.charge_id OR r.payer_id<>NEW.payer_id OR r.currency<>NEW.currency OR r.xtr<>NEW.xtr OR r.order_id<>NEW.order_id)) THEN RAISE(ABORT,''Refund proof mismatch'') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) AND NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND payer_id=NEW.payer_id AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash AND payer_id=NEW.payer_id AND currency=NEW.currency AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND xtr=NEW.xtr AND scope=(SELECT payment_scope FROM astra_policy WHERE singleton=1)) THEN RAISE(ABORT,''Refund needs known proof'') END;
END'),('astra_refund_notice_immutable','trigger','CREATE TRIGGER astra_refund_notice_immutable BEFORE UPDATE ON astra_external_refunds BEGIN SELECT RAISE(ABORT,''Refund notice immutable''); END'),('astra_refund_notice_post','trigger','CREATE TRIGGER astra_refund_notice_post AFTER INSERT ON astra_external_refunds BEGIN
 INSERT OR IGNORE INTO astra_all_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind)
 SELECT NEW.charge_id,NEW.charge_hash,o.order_id,NEW.payer_id,NEW.currency,NEW.xtr,o.dust,''refunded'' FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=o.order_id);
 INSERT INTO astra_refund_settlements(charge_hash,payer_id,reversed_dust,removed,debt_added)
 SELECT NEW.charge_hash,NEW.payer_id,coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0),min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)-min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)) FROM (SELECT 1) d LEFT JOIN astra_all_receipts26 r ON r.charge_hash=NEW.charge_hash LEFT JOIN astra_users u ON u.telegram_id=NEW.payer_id LEFT JOIN astra_payment_tombstones t ON t.charge_hash=NEW.charge_hash;
 INSERT OR IGNORE INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,0,0,scope,1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_tombstones SET refunded=1 WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_all_orders26 SET status=''refunded'',updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id AND EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=NEW.order_id AND charge_hash=NEW.charge_hash);
 UPDATE astra_refund_requests SET status=''refunded'',lease_until=0,updated_at=CURRENT_TIMESTAMP WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_anomalies SET status=''refunded'' WHERE charge_hash=NEW.charge_hash;
END'),('astra_refund_request_audit','trigger','CREATE TRIGGER astra_refund_request_audit AFTER UPDATE ON astra_refund_requests BEGIN
 INSERT INTO astra_payment_audit(audit_id,kind,charge_hash) VALUES(lower(hex(randomblob(16))),''refund_state:''||OLD.status||'':''||NEW.status,NEW.charge_hash);
END'),('astra_refund_requests','table','CREATE TABLE astra_refund_requests (
 charge_hash TEXT PRIMARY KEY, status TEXT NOT NULL DEFAULT ''requested'' CHECK(status IN (''requested'',''in_progress'',''needs_review'',''refunded'')),
 lease TEXT, lease_until INTEGER NOT NULL DEFAULT 0, attempts INTEGER NOT NULL DEFAULT 0, last_error TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_refund_settlement_immutable','trigger','CREATE TRIGGER astra_refund_settlement_immutable BEFORE UPDATE ON astra_refund_settlements BEGIN SELECT RAISE(ABORT,''Refund settlement immutable''); END'),('astra_refund_settlement_post','trigger','CREATE TRIGGER astra_refund_settlement_post AFTER INSERT ON astra_refund_settlements BEGIN
 UPDATE astra_users SET balance=balance-NEW.removed WHERE telegram_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) SELECT ''refund:''||NEW.charge_hash,NEW.payer_id,-NEW.removed,''refund:cash'' WHERE EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id);
 INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(NEW.payer_id,NEW.debt_added) ON CONFLICT(payer_id) DO UPDATE SET debt=debt+excluded.debt,updated_at=CURRENT_TIMESTAMP;
END'),('astra_refund_settlements','table','CREATE TABLE astra_refund_settlements (
 charge_hash TEXT PRIMARY KEY REFERENCES astra_external_refunds(charge_hash), payer_id INTEGER NOT NULL,
 reversed_dust INTEGER NOT NULL CHECK(reversed_dust>=0), removed INTEGER NOT NULL CHECK(removed>=0), debt_added INTEGER NOT NULL CHECK(debt_added>=0),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, CHECK(removed+debt_added=reversed_dust)
)'),('astra_register26','trigger','CREATE TRIGGER astra_register26 AFTER INSERT ON astra_users BEGIN
 INSERT INTO astra_user_policy(telegram_id,generation,mode,registered_day) VALUES(NEW.telegram_id,lower(hex(randomblob(16))),''legacy'',date(NEW.created_at,''+3 hours''));
 UPDATE astra_users SET balance=0 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_bonus_profiles26(telegram_id,generation,mode,registered_day,seeded)
 SELECT telegram_id,generation,CASE WHEN EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR(start_day IS NOT NULL AND date(NEW.created_at,''+3 hours'')>=start_day)) THEN ''new'' ELSE ''legacy'' END,registered_day,1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''opening:''||NEW.telegram_id,NEW.telegram_id,0,''registration'');
 INSERT INTO astra_bonus_referrals26(invitee,inviter,inviter_generation,invitee_generation,mode,status,created_day)
 SELECT NEW.telegram_id,NEW.referrer_id,i.generation,n.generation,CASE n.mode WHEN ''new'' THEN ''new'' ELSE ''legacy'' END,''pending'',n.registered_day FROM astra_bonus_profiles26 n JOIN astra_bonus_profiles26 i ON i.telegram_id=NEW.referrer_id WHERE n.telegram_id=NEW.telegram_id AND NEW.referrer_id<>NEW.telegram_id;
END'),('astra_reward_claims','table','CREATE TABLE astra_reward_claims (
 claim_id TEXT PRIMARY KEY, telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, policy_version TEXT NOT NULL DEFAULT ''policy-v2'' CHECK(policy_version=''policy-v2''),
 kind TEXT NOT NULL CHECK(kind IN (''initial'',''daily'',''first3'',''weekly'',''thirty'',''channel'',''referrer'',''invitee'')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS NOT NULL AND date(day,''+0 days'')=day), amount INTEGER NOT NULL,
 reference TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(telegram_id,generation,kind,reference),
 CHECK((kind IN (''initial'',''thirty'') AND amount=12) OR (kind IN (''daily'',''first3'') AND amount=3) OR (kind=''weekly'' AND amount=5) OR (kind=''channel'' AND amount=8) OR (kind=''referrer'' AND amount=14) OR (kind=''invitee'' AND amount=4))
)'),('astra_reward_guard','trigger','CREATE TRIGGER astra_reward_guard BEFORE INSERT ON astra_reward_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day)
 OR NOT EXISTS(SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id) WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''initial'' AND NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND mode=''v2'') THEN RAISE(ABORT,''Initial reward requires a new policy profile'') END;
 SELECT CASE WHEN NEW.kind IN (''daily'',''first3'',''weekly'',''thirty'') AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''Reward requires a policy day'') END;
 SELECT CASE WHEN NEW.kind=''first3'' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) THEN RAISE(ABORT,''Three-day condition missing'') END;
 SELECT CASE WHEN NEW.kind=''weekly'' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(ABORT,''Weekly condition missing'') END;
 SELECT CASE WHEN NEW.kind=''thirty'' AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day<=NEW.day)<30 THEN RAISE(ABORT,''Thirty distinct dates required'') END;
 SELECT CASE WHEN NEW.kind=''channel'' AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN (''referrer'',''invitee'') AND NOT EXISTS(SELECT 1 FROM astra_referral_payouts p JOIN astra_referral_contracts c ON c.invitee=p.invitee WHERE c.generation=NEW.reference AND c.mode=''v2'' AND c.status IN (''pending'',''eligible'') AND ((NEW.kind=''referrer'' AND c.referrer=NEW.telegram_id) OR (NEW.kind=''invitee'' AND c.invitee=NEW.telegram_id))) THEN RAISE(ABORT,''Referral payout missing'') END;
 SELECT CASE WHEN NEW.claim_id<>''reward:''||NEW.generation||'':''||NEW.kind||'':''||NEW.reference OR NEW.reference IS NULL OR (NEW.kind IN (''daily'',''weekly'') AND NEW.reference<>NEW.day) OR (NEW.kind IN (''initial'',''first3'',''thirty'',''channel'') AND NEW.reference<>''once'') THEN RAISE(ABORT,''Noncanonical reward key'') END;
END'),('astra_reward_immutable','trigger','CREATE TRIGGER astra_reward_immutable BEFORE UPDATE ON astra_reward_claims BEGIN SELECT RAISE(ABORT,''Reward claim immutable''); END'),('astra_shell_erase','trigger','CREATE TRIGGER astra_shell_erase AFTER DELETE ON astra_users BEGIN
  DELETE FROM astra_shell_rewards WHERE telegram_id=OLD.telegram_id;
END'),('astra_shell_reward_guard','trigger','CREATE TRIGGER astra_shell_reward_guard BEFORE INSERT ON astra_shell_rewards BEGIN
  SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id)
    THEN RAISE(ABORT,''Reward requires a profile'') END;
END'),('astra_shell_rewards','table','CREATE TABLE astra_shell_rewards (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  code TEXT NOT NULL CHECK(code=''gpt6''),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(telegram_id,code)
)'),('astra_storage251','table','CREATE TABLE astra_storage251(singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL CHECK(version=''storage251-v1''),used_bytes INTEGER NOT NULL CHECK(typeof(used_bytes)=''integer'' AND used_bytes>=0),overhead_bytes INTEGER NOT NULL DEFAULT 0 CHECK(typeof(overhead_bytes)=''integer'' AND overhead_bytes>=0),measured_at INTEGER NOT NULL DEFAULT 0 CHECK(typeof(measured_at)=''integer'' AND measured_at>=0))'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/3' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot25_complete29','trigger','CREATE TRIGGER astra_tarot25_complete29 BEFORE UPDATE OF migration_done ON astra_tarot25_runtime29 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN OLD.migration_done=0 AND NEW.enabled<>0 THEN RAISE(ABORT,''Tarot migration must complete OFF'') END;
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_tarot25_erase29'',''trigger'',''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot25_ledger_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase Tarot ledger with profile'''');END''),(''astra_tarot25_ledger_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''Tarot ledger already exists'''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''tarot:v25'''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''tarot25:''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''Tarot ledger requires paid snapshot'''') END;
END''),(''astra_tarot25_ledger_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' OR OLD.idempotency_key LIKE ''''tarot25:%'''' OR NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN SELECT RAISE(ABORT,''''Tarot ledger immutable'''');END''),(''astra_tarot25_offer_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase Tarot offers with profile'''');END''),(''astra_tarot25_offer_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''open'''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''general'''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''Tarot offer gate/authority mismatch'''') END;
 SELECT CASE WHEN NEW.deck_version<>''''rws78-v1'''' OR NEW.engine_version<>''''tarot25-v1'''' OR NEW.spread_version<>''''tarot25-spreads-v1'''' OR NEW.snapshot_version<>''''tarot25-snapshot-v1'''' THEN RAISE(ABORT,''''Unsupported Tarot reader'''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''$.snapshot_version''''),'''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''$.deck_version''''),'''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''$.engine_version''''),'''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_version''''),'''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_id''''),'''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''$.theme''''),'''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''$.text''''),'''''''')<>NEW.result THEN RAISE(ABORT,''''Tarot snapshot metadata mismatch'''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''$.created_at'''') IS NOT ''''text'''' OR length(json_extract(NEW.snapshot_json,''''$.created_at''''))<>24 OR strftime(''''%Y-%m-%dT%H:%M:%fZ'''',json_extract(NEW.snapshot_json,''''$.created_at''''),''''+0 days'''') IS NOT json_extract(NEW.snapshot_json,''''$.created_at'''') THEN RAISE(ABORT,''''Invalid snapshot UTC'''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''$.cards''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''$.interpretation.positions''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''$.card_id'''')) FROM json_each(NEW.snapshot_json,''''$.cards''''))<>NEW.size THEN RAISE(ABORT,''''Invalid Tarot draw size/duplicates'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''$.cards'''') d WHERE coalesce(json_extract(d.value,''''$.card_id''''),'''''''') NOT IN(''''major-00'''',''''major-01'''',''''major-02'''',''''major-03'''',''''major-04'''',''''major-05'''',''''major-06'''',''''major-07'''',''''major-08'''',''''major-09'''',''''major-10'''',''''major-11'''',''''major-12'''',''''major-13'''',''''major-14'''',''''major-15'''',''''major-16'''',''''major-17'''',''''major-18'''',''''major-19'''',''''major-20'''',''''major-21'''',''''wands-ace'''',''''wands-02'''',''''wands-03'''',''''wands-04'''',''''wands-05'''',''''wands-06'''',''''wands-07'''',''''wands-08'''',''''wands-09'''',''''wands-10'''',''''wands-page'''',''''wands-knight'''',''''wands-queen'''',''''wands-king'''',''''cups-ace'''',''''cups-02'''',''''cups-03'''',''''cups-04'''',''''cups-05'''',''''cups-06'''',''''cups-07'''',''''cups-08'''',''''cups-09'''',''''cups-10'''',''''cups-page'''',''''cups-knight'''',''''cups-queen'''',''''cups-king'''',''''swords-ace'''',''''swords-02'''',''''swords-03'''',''''swords-04'''',''''swords-05'''',''''swords-06'''',''''swords-07'''',''''swords-08'''',''''swords-09'''',''''swords-10'''',''''swords-page'''',''''swords-knight'''',''''swords-queen'''',''''swords-king'''',''''pentacles-ace'''',''''pentacles-02'''',''''pentacles-03'''',''''pentacles-04'''',''''pentacles-05'''',''''pentacles-06'''',''''pentacles-07'''',''''pentacles-08'''',''''pentacles-09'''',''''pentacles-10'''',''''pentacles-page'''',''''pentacles-knight'''',''''pentacles-queen'''',''''pentacles-king'''') OR json_type(d.value,''''$.reversed'''') NOT IN(''''true'''',''''false'''') OR json_type(d.value,''''$.reversed'''') IS NULL
 OR coalesce(json_extract(d.value,''''$.position_id''''),'''''''')<>(SELECT json_extract(positions_json,''''$[''''||d.key||'''']'''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].card_id''''),'''''''')<>json_extract(d.value,''''$.card_id'''')
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].position_id''''),'''''''')<>json_extract(d.value,''''$.position_id'''')
 OR json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].reversed'''') IS NOT json_extract(d.value,''''$.reversed'''')) THEN RAISE(ABORT,''''Forged Tarot draw'''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''false'''') OR
 (json_type(NEW.snapshot_json,''''$.question'''')=''''text'''' AND length(trim(json_extract(NEW.snapshot_json,''''$.question''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''true'''')
 ),0) OR json_type(NEW.snapshot_json,''''$.question'''') IS NULL OR json_type(NEW.snapshot_json,''''$.question_consent'''') IS NULL THEN RAISE(ABORT,''''Question consent missing'''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' THEN json_extract(NEW.snapshot_json,''''$.interpretation.text'''') ELSE ''''Вопрос: ''''||json_extract(NEW.snapshot_json,''''$.question'''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''$.interpretation.text'''') END THEN RAISE(ABORT,''''Tarot text mismatch'''') END;
END''),(''astra_tarot25_offer_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''cancelled'''' OR OLD.status<>''''open'''' BEGIN SELECT RAISE(ABORT,''''Tarot offer immutable'''');END''),(''astra_tarot25_offers29'',''table'',''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''*[^a-f0-9]*''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''general'''',''''relations'''',''''work'''',''''choice'''',''''resources'''',''''self'''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''open'''' CHECK(status IN(''''open'''',''''cancelled'''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''),(''astra_tarot25_price_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_price_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''tarot25-prices-proposal-v1'''' OR NOT((NEW.spread_id=''''basic-3'''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["situation","obstacle","advice"]'''') OR (NEW.spread_id=''''relations-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''relations'''' AND NEW.positions_json=''''["self","between","care"]'''') OR (NEW.spread_id=''''work-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''work'''' AND NEW.positions_json=''''["task","means","practice"]'''') OR (NEW.spread_id=''''choice-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''choice'''' AND NEW.positions_json=''''["criterion","tension","test"]'''') OR (NEW.spread_id=''''depth-5'''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["resource","barrier","tendency","step","integration"]'''') OR (NEW.spread_id=''''depth-7'''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["core","roots","inner","outer","obstacle","support","direction"]'''') OR (NEW.spread_id=''''celtic-10'''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''')) THEN RAISE(ABORT,''''Unsupported Tarot price'''') END;
END''),(''astra_tarot25_price_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_prices29'',''table'',''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''),(''astra_tarot25_purchase_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase paid Tarot with profile'''');END''),(''astra_tarot25_purchase_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||NEW.offer_id) THEN RAISE(ABORT,''''Tarot debit already recorded'''') END;
 SELECT CASE WHEN NEW.delivery<>''''pending'''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''open'''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''Tarot purchase authority/funds/gate mismatch'''') END;
END''),(''astra_tarot25_purchase_post29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''tarot25:''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''tarot:v25'''');
END''),(''astra_tarot25_purchase_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''Paid Tarot snapshot immutable'''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''sent'''',''''rejected'''') AND NEW.delivery=''''sending'''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''sending'''' AND NEW.delivery IN(''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''rejected'''') AND NEW.delivery=''''cancelled'''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''Invalid Tarot delivery transition'''') END;
END''),(''astra_tarot25_purchases29'',''table'',''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN(''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''),(''astra_tarot25_runtime29'',''table'',''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot25-policy-v1'''' CHECK(version=''''tarot25-policy-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''tarot25-prices-proposal-v1'''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''),(''astra_tarot25_runtime_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''Tarot runtime required'''');END''),(''astra_tarot25_runtime_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''Tarot migration must finish before enable'''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Invalid Tarot runtime transition'''') END;
END''),(''astra_tarot25_runtime_insert29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''),(''astra_tarot25_runtime_revision29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''),(''idx_tarot25_offers29_owner'',''index'',''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''),(''idx_tarot25_purchases29_owner'',''index'',''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''Tarot29 definition mismatch'') END;
 SELECT CASE WHEN (WITH expected(price_version,spread_id,size,price,theme,positions_json) AS (VALUES (''tarot25-prices-proposal-v1'',''basic-3'',3,5,''general'',''["situation","obstacle","advice"]''),(''tarot25-prices-proposal-v1'',''relations-3'',3,8,''relations'',''["self","between","care"]''),(''tarot25-prices-proposal-v1'',''work-3'',3,8,''work'',''["task","means","practice"]''),(''tarot25-prices-proposal-v1'',''choice-3'',3,8,''choice'',''["criterion","tension","test"]''),(''tarot25-prices-proposal-v1'',''depth-5'',5,14,''general'',''["resource","barrier","tendency","step","integration"]''),(''tarot25-prices-proposal-v1'',''depth-7'',7,21,''general'',''["core","roots","inner","outer","obstacle","support","direction"]''),(''tarot25-prices-proposal-v1'',''celtic-10'',10,32,''general'',''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'')) SELECT count(*) FROM expected e LEFT JOIN astra_tarot25_prices29 t USING(price_version,spread_id) WHERE t.size IS NOT e.size OR t.price IS NOT e.price OR t.theme IS NOT e.theme OR t.positions_json IS NOT e.positions_json)>0 THEN RAISE(ABORT,''Tarot29 price data mismatch'') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_consent_runtime28 WHERE singleton=1 AND migration_done=1) OR NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND migration_done=1) OR (SELECT count(*) FROM astra_tarot25_prices29)<>7 THEN RAISE(ABORT,''Tarot29 prerequisites incomplete'') END;
END'),('astra_tarot25_erase29','trigger','CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END'),('astra_tarot25_ledger_delete29','trigger','CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''tarot:v25'' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''Erase Tarot ledger with profile'');END'),('astra_tarot25_ledger_guard29','trigger','CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''tarot:v25'' OR NEW.idempotency_key LIKE ''tarot25:%'' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''Tarot ledger already exists'') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''tarot:v25'' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''tarot25:''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''Tarot ledger requires paid snapshot'') END;
END'),('astra_tarot25_ledger_update29','trigger','CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''tarot:v25'' OR OLD.idempotency_key LIKE ''tarot25:%'' OR NEW.reason=''tarot:v25'' OR NEW.idempotency_key LIKE ''tarot25:%'' BEGIN SELECT RAISE(ABORT,''Tarot ledger immutable'');END'),('astra_tarot25_offer_delete29','trigger','CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''tarot25:''||OLD.offer_id) OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_claims c JOIN astra_tarot30_cleanup_runs r ON r.token=c.token JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_user_policy p ON p.telegram_id=OLD.telegram_id WHERE c.offer_id=OLD.offer_id AND c.telegram_id=OLD.telegram_id AND c.generation=OLD.generation AND p.generation=OLD.generation AND c.created_at=OLD.created_at AND c.expires_at=OLD.expires_at AND c.status=OLD.status AND OLD.expires_at+s.retention_seconds<=unixepoch() AND s.cleanup_enabled=1 AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision) THEN RAISE(ABORT,''DRAFT_DELETE_REQUIRES_CLEANUP_UNPAID_PROOF'') END;
END'),('astra_tarot25_offer_guard29','trigger','CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''open'' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''general'' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''Tarot offer gate/authority mismatch'') END;
 SELECT CASE WHEN NEW.deck_version<>''rws78-v1'' OR NEW.spread_version<>''tarot25-spreads-v1'' OR NOT((NEW.engine_version=''tarot25-v1'' AND NEW.snapshot_version=''tarot25-snapshot-v1'') OR (NEW.engine_version=''tarot25-v2'' AND NEW.snapshot_version=''tarot25-snapshot-v2'' AND json_extract(NEW.snapshot_json,''$.text_version'')=''rws78-interpretation-v2'')) THEN RAISE(ABORT,''Unsupported Tarot reader'') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''$.snapshot_version''),'''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''$.deck_version''),'''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''$.engine_version''),'''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''$.spread_version''),'''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''$.spread_id''),'''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''$.theme''),'''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''$.text''),'''')<>NEW.result THEN RAISE(ABORT,''Tarot snapshot metadata mismatch'') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''$.created_at'') IS NOT ''text'' OR length(json_extract(NEW.snapshot_json,''$.created_at''))<>24 OR strftime(''%Y-%m-%dT%H:%M:%fZ'',json_extract(NEW.snapshot_json,''$.created_at''),''+0 days'') IS NOT json_extract(NEW.snapshot_json,''$.created_at'') THEN RAISE(ABORT,''Invalid snapshot UTC'') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''$.cards''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''$.interpretation.positions''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''$.card_id'')) FROM json_each(NEW.snapshot_json,''$.cards''))<>NEW.size THEN RAISE(ABORT,''Invalid Tarot draw size/duplicates'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''$.cards'') d WHERE coalesce(json_extract(d.value,''$.card_id''),'''') NOT IN(''major-00'',''major-01'',''major-02'',''major-03'',''major-04'',''major-05'',''major-06'',''major-07'',''major-08'',''major-09'',''major-10'',''major-11'',''major-12'',''major-13'',''major-14'',''major-15'',''major-16'',''major-17'',''major-18'',''major-19'',''major-20'',''major-21'',''wands-ace'',''wands-02'',''wands-03'',''wands-04'',''wands-05'',''wands-06'',''wands-07'',''wands-08'',''wands-09'',''wands-10'',''wands-page'',''wands-knight'',''wands-queen'',''wands-king'',''cups-ace'',''cups-02'',''cups-03'',''cups-04'',''cups-05'',''cups-06'',''cups-07'',''cups-08'',''cups-09'',''cups-10'',''cups-page'',''cups-knight'',''cups-queen'',''cups-king'',''swords-ace'',''swords-02'',''swords-03'',''swords-04'',''swords-05'',''swords-06'',''swords-07'',''swords-08'',''swords-09'',''swords-10'',''swords-page'',''swords-knight'',''swords-queen'',''swords-king'',''pentacles-ace'',''pentacles-02'',''pentacles-03'',''pentacles-04'',''pentacles-05'',''pentacles-06'',''pentacles-07'',''pentacles-08'',''pentacles-09'',''pentacles-10'',''pentacles-page'',''pentacles-knight'',''pentacles-queen'',''pentacles-king'') OR json_type(d.value,''$.reversed'') NOT IN(''true'',''false'') OR json_type(d.value,''$.reversed'') IS NULL
 OR coalesce(json_extract(d.value,''$.position_id''),'''')<>(SELECT json_extract(positions_json,''$[''||d.key||'']'') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''$.interpretation.positions[''||d.key||''].card_id''),'''')<>json_extract(d.value,''$.card_id'')
 OR coalesce(json_extract(NEW.snapshot_json,''$.interpretation.positions[''||d.key||''].position_id''),'''')<>json_extract(d.value,''$.position_id'')
 OR json_extract(NEW.snapshot_json,''$.interpretation.positions[''||d.key||''].reversed'') IS NOT json_extract(d.value,''$.reversed'')) THEN RAISE(ABORT,''Forged Tarot draw'') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''$.question'')=''null'' AND json_type(NEW.snapshot_json,''$.question_consent'')=''false'') OR
 (json_type(NEW.snapshot_json,''$.question'')=''text'' AND length(trim(json_extract(NEW.snapshot_json,''$.question''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''$.question_consent'')=''true'')
 ),0) OR json_type(NEW.snapshot_json,''$.question'') IS NULL OR json_type(NEW.snapshot_json,''$.question_consent'') IS NULL THEN RAISE(ABORT,''Question consent missing'') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''$.question'')=''null'' THEN json_extract(NEW.snapshot_json,''$.interpretation.text'') ELSE ''Вопрос: ''||json_extract(NEW.snapshot_json,''$.question'')||char(10)||char(10)||json_extract(NEW.snapshot_json,''$.interpretation.text'') END THEN RAISE(ABORT,''Tarot text mismatch'') END;
END'),('astra_tarot25_offer_update29','trigger','CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''cancelled'' OR OLD.status<>''open'' BEGIN SELECT RAISE(ABORT,''Tarot offer immutable'');END'),('astra_tarot25_offers29','table','CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''*[^a-f0-9]*''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''general'',''relations'',''work'',''choice'',''resources'',''self'')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''open'' CHECK(status IN(''open'',''cancelled'')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)'),('astra_tarot25_price_delete29','trigger','CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''Tarot price version immutable'');END'),('astra_tarot25_price_guard29','trigger','CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''tarot25-prices-proposal-v1'' OR NOT((NEW.spread_id=''basic-3'' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''general'' AND NEW.positions_json=''["situation","obstacle","advice"]'') OR (NEW.spread_id=''relations-3'' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''relations'' AND NEW.positions_json=''["self","between","care"]'') OR (NEW.spread_id=''work-3'' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''work'' AND NEW.positions_json=''["task","means","practice"]'') OR (NEW.spread_id=''choice-3'' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''choice'' AND NEW.positions_json=''["criterion","tension","test"]'') OR (NEW.spread_id=''depth-5'' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''general'' AND NEW.positions_json=''["resource","barrier","tendency","step","integration"]'') OR (NEW.spread_id=''depth-7'' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''general'' AND NEW.positions_json=''["core","roots","inner","outer","obstacle","support","direction"]'') OR (NEW.spread_id=''celtic-10'' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''general'' AND NEW.positions_json=''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'')) THEN RAISE(ABORT,''Unsupported Tarot price'') END;
END'),('astra_tarot25_price_update29','trigger','CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''Tarot price version immutable'');END'),('astra_tarot25_prices29','table','CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)'),('astra_tarot25_purchase_delete29','trigger','CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''Erase paid Tarot with profile'');END'),('astra_tarot25_purchase_guard29','trigger','CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''tarot25:''||NEW.offer_id) THEN RAISE(ABORT,''Tarot debit already recorded'') END;
 SELECT CASE WHEN NEW.delivery<>''pending'' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''open'' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''Tarot purchase authority/funds/gate mismatch'') END;
END'),('astra_tarot25_purchase_post29','trigger','CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''tarot25:''||NEW.offer_id,NEW.telegram_id,-NEW.price,''tarot:v25'');
END'),('astra_tarot25_purchase_update29','trigger','CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''Paid Tarot snapshot immutable'') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''pending'',''retry'',''unknown'',''sent'',''rejected'') AND NEW.delivery=''sending'' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''sending'' AND NEW.delivery IN(''sent'',''retry'',''unknown'',''rejected'',''cancelled'') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''pending'',''retry'',''unknown'',''rejected'') AND NEW.delivery=''cancelled'' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''Invalid Tarot delivery transition'') END;
END'),('astra_tarot25_purchases29','table','CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN(''pending'',''sending'',''sent'',''retry'',''unknown'',''rejected'',''cancelled'')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)'),('astra_tarot25_runtime29','table','CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''tarot25-policy-v1'' CHECK(version=''tarot25-policy-v1''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''tarot25-prices-proposal-v1'',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)'),('astra_tarot25_runtime_delete29','trigger','CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''Tarot runtime required'');END'),('astra_tarot25_runtime_guard29','trigger','CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''Tarot migration must finish before enable'') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''Invalid Tarot runtime transition'') END;
END'),('astra_tarot25_runtime_insert29','trigger','CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END'),('astra_tarot25_runtime_revision29','trigger','CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END'),('astra_tarot30_binding_delete','trigger','CREATE TRIGGER astra_tarot30_binding_delete BEFORE DELETE ON astra_tarot30_bindings WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''Erase draft binding with profile'');END'),('astra_tarot30_binding_guard','trigger','CREATE TRIGGER astra_tarot30_binding_guard BEFORE INSERT ON astra_tarot30_bindings BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day AND subject<>NEW.subject) THEN RAISE(ABORT,''DRAFT_SUBJECT_MISMATCH'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''unixepoch'',''+3 hours'') OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot30_policy r ON r.singleton=1 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.write_enabled=1) THEN RAISE(ABORT,''DRAFT_BINDING_AUTHORITY'') END;
END'),('astra_tarot30_binding_seed','trigger','CREATE TRIGGER astra_tarot30_binding_seed AFTER INSERT ON astra_tarot30_bindings BEGIN
 INSERT INTO astra_tarot30_quota(day,subject,used)SELECT NEW.day,NEW.subject,max(coalesce((SELECT used FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject),0),count(*)) FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND original=1 AND created_at>=unixepoch(NEW.day||''T00:00:00'')-10800 AND created_at<unixepoch(NEW.day||''T00:00:00'')+75600 ON CONFLICT(day,subject)DO UPDATE SET used=max(used,excluded.used);
END'),('astra_tarot30_binding_update','trigger','CREATE TRIGGER astra_tarot30_binding_update BEFORE UPDATE ON astra_tarot30_bindings BEGIN SELECT RAISE(ABORT,''Draft binding immutable'');END'),('astra_tarot30_bindings','table','CREATE TABLE astra_tarot30_bindings(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,day TEXT NOT NULL REFERENCES astra_tarot30_days(day),subject TEXT NOT NULL CHECK(length(subject)=64 AND subject NOT GLOB ''*[^a-f0-9]*''),PRIMARY KEY(telegram_id,generation,day))'),('astra_tarot30_claim_delete','trigger','CREATE TRIGGER astra_tarot30_claim_delete BEFORE DELETE ON astra_tarot30_cleanup_claims WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) BEGIN SELECT RAISE(ABORT,''Cleanup claim requires atomic erase'');END'),('astra_tarot30_claim_update','trigger','CREATE TRIGGER astra_tarot30_claim_update BEFORE UPDATE ON astra_tarot30_cleanup_claims BEGIN SELECT RAISE(ABORT,''Cleanup claim immutable'');END'),('astra_tarot30_cleanup_claim','trigger','CREATE TRIGGER astra_tarot30_cleanup_claim BEFORE INSERT ON astra_tarot30_cleanup_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot25_offers29 o ON o.offer_id=NEW.offer_id JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE r.token=NEW.token AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.created_at=NEW.created_at AND o.expires_at=NEW.expires_at AND o.status=NEW.status AND o.expires_at+s.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''tarot25:''||o.offer_id) AND(SELECT count(*) FROM astra_tarot30_cleanup_claims WHERE token=r.token)<r.batch_limit) THEN RAISE(ABORT,''DRAFT_CLEANUP_CLAIM_REFUSED'') END;
END'),('astra_tarot30_cleanup_claims','table','CREATE TABLE astra_tarot30_cleanup_claims(offer_id TEXT PRIMARY KEY NOT NULL,token TEXT NOT NULL REFERENCES astra_tarot30_cleanup_runs(token),telegram_id INTEGER NOT NULL,generation TEXT NOT NULL,created_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,status TEXT NOT NULL)'),('astra_tarot30_cleanup_runs','table','CREATE TABLE astra_tarot30_cleanup_runs(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''*[^a-f0-9]*''),revision INTEGER NOT NULL,retention_seconds INTEGER NOT NULL,batch_limit INTEGER NOT NULL CHECK(typeof(batch_limit)=''integer'' AND batch_limit BETWEEN 1 AND 20),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted_count INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted_count)=''integer'' AND deleted_count BETWEEN 0 AND 20),payload_bytes INTEGER NOT NULL DEFAULT 0 CHECK(typeof(payload_bytes)=''integer'' AND payload_bytes>=0),quota_deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(quota_deleted)=''integer'' AND quota_deleted BETWEEN 0 AND 20))'),('astra_tarot30_complete','trigger','CREATE TRIGGER astra_tarot30_complete BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN NEW.write_enabled<>0 OR NEW.cleanup_enabled<>0 OR (SELECT count(*) FROM sqlite_master WHERE type=''trigger'' AND name IN(''astra_tarot30_complete_part_00'',''astra_tarot30_complete_part_01'',''astra_tarot30_complete_part_02'',''astra_tarot30_complete_part_03'',''astra_tarot30_complete_part_04'',''astra_tarot30_complete_part_05'',''astra_tarot30_complete_part_06''))<>7 THEN RAISE(ABORT,''Retention30 full completion checks and OFF gates required'') END;
END'),('astra_tarot30_complete_part_00','trigger','CREATE TRIGGER astra_tarot30_complete_part_00 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_activity_days'',''table'',''CREATE TABLE astra_activity_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND day GLOB ''''[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'''' AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 source TEXT NOT NULL CHECK(source IN (''''message'''',''''callback'''')),
 PRIMARY KEY(telegram_id,day)
)''),(''astra_activity_erase'',''trigger'',''CREATE TRIGGER astra_activity_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_activity_days WHERE telegram_id=OLD.telegram_id;
END''),(''astra_activity_guard'',''trigger'',''CREATE TRIGGER astra_activity_guard BEFORE INSERT ON astra_activity_days BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND zodiac IN (''''aries'''',''''taurus'''',''''gemini'''',''''cancer'''',''''leo'''',''''virgo'''',''''libra'''',''''scorpio'''',''''sagittarius'''',''''capricorn'''',''''aquarius'''',''''pisces''''))
 THEN RAISE(IGNORE) END;
END''),(''astra_all_orders26'',''view'',''CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id)''),(''astra_all_receipts26'',''view'',''CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26''),(''astra_bonus_aliases26'',''table'',''CREATE TABLE astra_bonus_aliases26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),
 owner_hash TEXT NOT NULL CHECK(length(owner_hash)=64),invitee_hash TEXT NOT NULL CHECK(length(invitee_hash)=64),PRIMARY KEY(telegram_id,key_id)
)''),(''astra_bonus_award_guard26'',''trigger'',''CREATE TRIGGER astra_bonus_award_guard26 BEFORE INSERT ON astra_bonus_awards26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND notice_approved=1 AND active_key_id=NEW.key_id AND unsafe_until<=NEW.awarded_at)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 r JOIN astra_users u USING(telegram_id) WHERE r.telegram_id=NEW.telegram_id AND r.generation=NEW.generation AND r.seeded=1)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 s WHERE s.generation=NEW.subject_generation AND s.seeded=1)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE (k.key_id=NEW.key_id OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>NEW.awarded_at)) AND NOT EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=k.key_id)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''channel'''',''''referrer'''',''''invitee'''',''''inviter_channel'''') AND NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind NOT IN(''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_commands26 c JOIN astra_bonus_profiles26 s ON s.telegram_id=c.telegram_id WHERE s.generation=NEW.subject_generation AND ((NEW.kind IN(''''initial'''',''''legacy_initial'''') AND c.kind=''''initial'''') OR (NEW.kind=''''gpt6'''' AND c.kind=''''gpt6'''') OR (NEW.kind IN(''''channel'''',''''legacy_channel'''') AND c.kind=''''channel'''' AND c.verified_channel IS NOT NULL) OR (NEW.kind=''''legacy_daily'''' AND c.kind=''''legacy_daily'''') OR (NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''') AND c.kind=''''referral'''') OR (NEW.kind=''''inviter_channel'''' AND c.kind IN(''''referral'''',''''channel'''')))) THEN RAISE(ABORT,''''Award requires command envelope'''') END;
 SELECT CASE WHEN NEW.award_id<>''''grant26:''''||NEW.generation||'''':''''||NEW.kind||'''':''''||NEW.reference THEN RAISE(ABORT,''''Invalid award key'''') END;
 SELECT CASE WHEN (NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''') AND NEW.subject_generation<>NEW.reference) OR (NEW.kind NOT IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''') AND NEW.subject_generation<>NEW.generation) OR (NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') AND NEW.reference<>NEW.day) OR (NEW.kind NOT IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''',''''daily'''',''''legacy_daily'''',''''weekly'''') AND NEW.reference<>''''once'''') THEN RAISE(ABORT,''''Invalid award subject/reference'''') END;
 SELECT CASE WHEN NEW.kind IN(''''initial'''',''''legacy_initial'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE generation=NEW.generation AND mode=CASE NEW.kind WHEN ''''initial'''' THEN ''''new'''' ELSE ''''legacy'''' END) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''gpt6'''' AND EXISTS(SELECT 1 FROM astra_shell_rewards WHERE telegram_id=NEW.telegram_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''channel'''',''''legacy_channel'''') AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac IS NOT NULL AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''legacy_daily'''',''''legacy_channel'''') AND EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR (start_day IS NOT NULL AND NEW.day>=start_day)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''legacy_daily'''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND last_gift_day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Award requires a policy day'''') END;
 SELECT CASE WHEN NEW.kind=''''first3'''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''first3'''')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''weekly'''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''thirty'''' AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)<30 OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''thirty'''')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee_generation=NEW.reference AND c.status=''''pending'''' AND i.zodiac IS NOT NULL AND ((NEW.kind IN(''''referrer'''',''''legacy_referrer'''') AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) OR (NEW.kind=''''invitee'''' AND c.invitee=NEW.telegram_id AND c.mode=''''new''''))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''inviter_channel'''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_awards26 a ON a.generation=c.invitee_generation AND a.kind=''''channel'''' AND a.amount=15 WHERE c.invitee_generation=NEW.reference AND c.status=''''paid'''' AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END WHERE s.generation=NEW.subject_generation AND f.purpose=CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END AND f.reference=CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END AND f.expires_at>NEW.awarded_at) THEN RAISE(IGNORE) END;
END''),(''astra_bonus_award_immutable26'',''trigger'',''CREATE TRIGGER astra_bonus_award_immutable26 BEFORE UPDATE ON astra_bonus_awards26 BEGIN SELECT RAISE(ABORT,''''Award immutable''''); END''),(''astra_bonus_award_post26'',''trigger'',''CREATE TRIGGER astra_bonus_award_post26 AFTER INSERT ON astra_bonus_awards26 BEGIN
 DELETE FROM astra_bonus_fences26 WHERE key_id=NEW.key_id AND purpose=CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END AND reference=CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END AND expires_at<=NEW.awarded_at AND subject_hash IN(SELECT CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id);
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
 SELECT NEW.key_id,CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END,CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END,CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END,NEW.awarded_at,NEW.awarded_at+2592000 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''''Award fence not committed'''') END;
 UPDATE astra_users SET balance=balance+NEW.amount,channel_rewarded=CASE WHEN NEW.kind IN(''''channel'''',''''legacy_channel'''') THEN 1 ELSE channel_rewarded END,last_gift_day=CASE WHEN NEW.kind=''''legacy_daily'''' THEN NEW.day ELSE last_gift_day END WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(NEW.award_id,NEW.telegram_id,NEW.amount,''''reward:v3:''''||NEW.kind);
 INSERT OR IGNORE INTO astra_shell_rewards(telegram_id,code) SELECT NEW.telegram_id,''''gpt6'''' WHERE NEW.kind=''''gpt6'''';
END''),(''astra_bonus_awards26'',''table'',''CREATE TABLE astra_bonus_awards26 (
 award_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,
 subject_generation TEXT NOT NULL,kind TEXT NOT NULL,day TEXT NOT NULL,amount INTEGER NOT NULL,key_id TEXT NOT NULL,reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,
 UNIQUE(generation,kind,reference),CHECK(length(day)=10 AND date(day,''''+0 days'''')=day),
 CHECK((kind IN(''''initial'''',''''gpt6'''',''''legacy_channel'''',''''legacy_referrer'''',''''inviter_channel'''') AND amount=5) OR (kind=''''legacy_initial'''' AND amount=2) OR
 (kind=''''daily'''' AND amount=2) OR(kind=''''legacy_daily'''' AND amount=1) OR(kind IN(''''first3'''',''''invitee'''') AND amount=3) OR(kind=''''weekly'''' AND amount=4) OR(kind=''''thirty'''' AND amount=6) OR(kind=''''channel'''' AND amount=15) OR(kind=''''referrer'''' AND amount=10))
)''),(''astra_bonus_command_guard26'',''trigger'',''CREATE TRIGGER astra_bonus_command_guard26 BEFORE INSERT ON astra_bonus_commands26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE notice_approved=1 AND active_key_id IS NOT NULL AND unsafe_until<=NEW.awarded_at) OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=NEW.telegram_id AND seeded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''channel'''' AND (NEW.verified_channel IS NULL OR length(NEW.verified_channel)<6) THEN RAISE(ABORT,''''Verified membership required'''') END;
 -- Both referral credits must be eligible before either is posted. One existing right blocks the whole new pair.
 SELECT CASE WHEN NEW.kind=''''referral'''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_profiles26 p ON p.telegram_id=c.inviter AND p.generation=c.inviter_generation JOIN astra_users u ON u.telegram_id=c.invitee WHERE c.invitee=NEW.telegram_id AND c.status=''''pending'''' AND p.seeded=1 AND u.zodiac IS NOT NULL)
 OR EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=a.invitee_hash WHERE a.telegram_id=NEW.telegram_id AND f.purpose IN(''''inviter_referral'''',''''invitee_welcome'''') AND f.reference=''''once'''' AND f.expires_at>NEW.awarded_at)) THEN RAISE(IGNORE) END;
END''),(''astra_bonus_command_post26'',''trigger'',''CREATE TRIGGER astra_bonus_command_post26 AFTER INSERT ON astra_bonus_commands26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':initial:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''initial'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''initial'''' AND r.mode=''''new'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_initial:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''legacy_initial'''',NEW.day,2,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''initial'''' AND r.mode=''''legacy'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':gpt6:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''gpt6'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''gpt6'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_daily:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''legacy_daily'''',NEW.day,1,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''legacy_daily'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':channel:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''channel'''',NEW.day,15,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''channel'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_channel:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''legacy_channel'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''channel'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':referrer:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''referrer'''',NEW.day,10,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''new'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_referrer:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''legacy_referrer'''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''legacy'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':invitee:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''invitee'''',NEW.day,3,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''new'''');

 SELECT CASE WHEN NEW.kind=''''referral'''' AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 c WHERE c.invitee=NEW.telegram_id AND c.mode=''''new'''') AND ((SELECT count(*) FROM astra_bonus_awards26 a WHERE a.reference=(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND a.kind IN(''''referrer'''',''''invitee'''')) NOT IN(0,2)) THEN RAISE(ABORT,''''Referral pair incomplete'''') END;
 UPDATE astra_bonus_referrals26 SET status=''''paid'''',confirmed_day=NEW.day WHERE invitee=NEW.telegram_id AND NEW.kind=''''referral'''' AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a WHERE a.reference=invitee_generation AND a.kind IN(''''referrer'''',''''legacy_referrer''''));
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id AND status=''''paid'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':inviter_channel:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''inviter_channel'''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind IN(''''channel'''',''''referral''''));
 DELETE FROM astra_bonus_commands26 WHERE command_id=NEW.command_id;
END''),(''astra_bonus_commands26'',''table'',''CREATE TABLE astra_bonus_commands26 (
 command_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 kind TEXT NOT NULL CHECK(kind IN(''''initial'''',''''gpt6'''',''''referral'''',''''channel'''',''''legacy_daily'''')),day TEXT NOT NULL,awarded_at INTEGER NOT NULL,verified_channel TEXT
)''),(''astra_bonus_day_guard26'',''trigger'',''CREATE TRIGGER astra_bonus_day_guard26 BEFORE INSERT ON astra_bonus_days26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE enabled=1 AND activated=1 AND notice_approved=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy_events e JOIN astra_users u ON u.telegram_id=e.telegram_id WHERE e.update_id=NEW.event_id AND e.telegram_id=NEW.telegram_id AND e.day=NEW.day AND e.legacy=0 AND u.zodiac IS NOT NULL) THEN RAISE(ABORT,''''Durable private event required'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day>NEW.day) AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Out-of-order day'''') END;
 SELECT CASE WHEN NEW.streak<>coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=date(NEW.day,''''-1 day'''')),0)+1 THEN RAISE(ABORT,''''Invalid streak'''') END;
END''),(''astra_bonus_day_immutable26'',''trigger'',''CREATE TRIGGER astra_bonus_day_immutable26 BEFORE UPDATE ON astra_bonus_days26 BEGIN SELECT RAISE(ABORT,''''Day immutable''''); END''),(''astra_bonus_day_post26'',''trigger'',''CREATE TRIGGER astra_bonus_day_post26 AFTER INSERT ON astra_bonus_days26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':daily:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''daily'''',NEW.day,2,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (1);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':first3:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''first3'''',NEW.day,3,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak>=3);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':weekly:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''weekly'''',NEW.day,4,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak%7=0);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':thirty:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''thirty'''',NEW.day,6,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)>=30);
END''),(''astra_bonus_days26'',''table'',''CREATE TABLE astra_bonus_days26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id),awarded_at INTEGER NOT NULL,PRIMARY KEY(telegram_id,day),CHECK(length(day)=10 AND date(day,''''+0 days'''')=day)
)''),(''astra_bonus_erase26'',''trigger'',''CREATE TRIGGER astra_bonus_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_bonus_commands26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_days26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_aliases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_awards26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_referrals26 WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_bonus_fences26'',''table'',''CREATE TABLE astra_bonus_fences26 (
 key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),subject_hash TEXT NOT NULL CHECK(length(subject_hash)=64),
 purpose TEXT NOT NULL CHECK(purpose IN(''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''gpt6'''',''''channel'''',''''invitee_welcome'''',''''inviter_referral'''',''''inviter_channel'''')),
 reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,expires_at INTEGER NOT NULL CHECK(expires_at=awarded_at+2592000),
 PRIMARY KEY(key_id,subject_hash,purpose,reference)
)''),(''astra_bonus_keys26'',''table'',''CREATE TABLE astra_bonus_keys26 (key_id TEXT PRIMARY KEY,check_hmac TEXT NOT NULL CHECK(length(check_hmac)=64),added_at INTEGER NOT NULL)''),(''astra_bonus_profiles26'',''table'',''CREATE TABLE astra_bonus_profiles26 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL UNIQUE,
 mode TEXT NOT NULL CHECK(mode IN(''''existing'''',''''legacy'''',''''new'''')),registered_day TEXT NOT NULL,seeded INTEGER NOT NULL DEFAULT 0 CHECK(seeded IN(0,1)),seed_cursor INTEGER NOT NULL DEFAULT 0
)''),(''astra_bonus_referral_immutable26'',''trigger'',''CREATE TRIGGER astra_bonus_referral_immutable26 BEFORE UPDATE ON astra_bonus_referrals26 WHEN NEW.invitee<>OLD.invitee OR NEW.invitee_generation<>OLD.invitee_generation OR NEW.inviter_generation IS NOT OLD.inviter_generation OR NEW.mode<>OLD.mode OR NEW.created_day<>OLD.created_day OR(NEW.inviter IS NOT OLD.inviter AND NEW.inviter IS NOT NULL) OR(OLD.status IN(''''paid'''',''''cancelled'''') AND NEW.status<>OLD.status) BEGIN SELECT RAISE(ABORT,''''Original referral contract immutable''''); END''),(''astra_bonus_referrals26'',''table'',''CREATE TABLE astra_bonus_referrals26 (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,inviter INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 inviter_generation TEXT,invitee_generation TEXT NOT NULL UNIQUE,mode TEXT NOT NULL CHECK(mode IN(''''legacy'''',''''new'''')),
 status TEXT NOT NULL CHECK(status IN(''''pending'''',''''paid'''',''''cancelled'''')),created_day TEXT NOT NULL,confirmed_day TEXT,CHECK(inviter IS NULL OR inviter<>invitee)
)''),(''astra_bonus_referrer_erasing26'',''trigger'',''CREATE TRIGGER astra_bonus_referrer_erasing26 BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_bonus_referrals26 SET inviter=NULL,status=CASE WHEN status=''''pending'''' THEN ''''cancelled'''' ELSE status END WHERE inviter=OLD.telegram_id;
 -- Never retain an un-HMACed deleted ID if observable old rights could not be seeded.
 UPDATE astra_patch26 SET unsafe_until=max(unsafe_until,unixepoch()+2592000) WHERE singleton=1 AND EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id AND seeded=0) AND EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id AND delta>0 AND reason<>''''opening'''' AND unixepoch(created_at)>unixepoch()-2592000);
END''),(''astra_broadcast_erase03'',''trigger'',''CREATE TRIGGER astra_broadcast_erase03 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id;
END'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 0 mismatch'') END;
END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/4' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot30_complete_part_01','trigger','CREATE TRIGGER astra_tarot30_complete_part_01 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_broadcast_guard03'',''trigger'',''CREATE TRIGGER astra_broadcast_guard03 BEFORE INSERT ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.state<>''''sending'''' OR NEW.attempts<>1 THEN RAISE(ABORT,''''New broadcast starts with one sending attempt'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_broadcast_jobs b WHERE b.telegram_id=NEW.telegram_id AND b.day=NEW.day)
  AND NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign AND u.notifications_enabled=1 AND(u.last_broadcast_day IS NULL OR u.last_broadcast_day<>NEW.day)) THEN RAISE(IGNORE) END;
END''),(''astra_broadcast_jobs'',''table'',''CREATE TABLE astra_broadcast_jobs (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  day TEXT NOT NULL,
  delivery TEXT NOT NULL DEFAULT ''''sending'''',
  PRIMARY KEY(telegram_id,day)
)''),(''astra_broadcast_legacy_guard03'',''trigger'',''CREATE TRIGGER astra_broadcast_legacy_guard03 BEFORE INSERT ON astra_broadcast_jobs
 WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day AND q.state=''''sending'''')
 BEGIN SELECT RAISE(IGNORE); END''),(''astra_broadcast_marker03'',''trigger'',''CREATE TRIGGER astra_broadcast_marker03 AFTER INSERT ON astra_broadcast_outbox03 BEGIN
 INSERT INTO astra_broadcast_jobs(telegram_id,day,delivery) VALUES(NEW.telegram_id,NEW.day,''''sending'''');
END''),(''astra_broadcast_outbox03'',''table'',''CREATE TABLE astra_broadcast_outbox03 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,sign TEXT NOT NULL,state TEXT NOT NULL CHECK(state IN(''''sending'''',''''sent'''',''''retry'''',''''blocked'''',''''failed'''',''''unknown'''',''''cancelled'''',''''expired'''')),
 attempts INTEGER NOT NULL CHECK(attempts BETWEEN 1 AND 3),token TEXT NOT NULL,
 not_before INTEGER NOT NULL DEFAULT 0,last_try_at INTEGER NOT NULL,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 2),
 last_code INTEGER,last_reason TEXT,updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(telegram_id,day),
 CHECK(length(day)=10 AND date(day,''''+0 days'''')=day)
)''),(''astra_broadcast_purge03'',''trigger'',''CREATE TRIGGER astra_broadcast_purge03 BEFORE DELETE ON astra_broadcast_jobs BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''),(''astra_broadcast_runtime03'',''table'',''CREATE TABLE astra_broadcast_runtime03 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,
 cooldown_until INTEGER NOT NULL DEFAULT 0,migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1))
)''),(''astra_broadcast_sync03'',''trigger'',''CREATE TRIGGER astra_broadcast_sync03 AFTER UPDATE ON astra_broadcast_outbox03 BEGIN
 UPDATE astra_broadcast_jobs SET delivery=CASE WHEN NEW.state IN(''''blocked'''',''''failed'''') THEN ''''rejected'''' ELSE NEW.state END WHERE telegram_id=NEW.telegram_id AND day=NEW.day;
 UPDATE astra_users SET last_broadcast_day=NEW.day WHERE telegram_id=NEW.telegram_id AND NEW.state=''''sent'''' AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_users SET notifications_enabled=0 WHERE telegram_id=NEW.telegram_id AND NEW.state=''''blocked'''' AND NEW.last_code=403 AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
END''),(''astra_broadcast_update_guard03'',''trigger'',''CREATE TRIGGER astra_broadcast_update_guard03 BEFORE UPDATE ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.day<>OLD.day OR NEW.generation<>OLD.generation OR NEW.sign<>OLD.sign THEN RAISE(ABORT,''''Broadcast identity immutable'''') END;
 SELECT CASE WHEN NEW.state=''''sending'''' AND (OLD.state<>''''retry'''' OR NEW.attempts<>OLD.attempts+1 OR NEW.token=OLD.token) THEN RAISE(ABORT,''''Only due retry can restart'''') END;
 SELECT CASE WHEN NEW.state<>''''sending'''' AND(OLD.state NOT IN(''''sending'''',''''retry'''') OR NEW.attempts<>OLD.attempts OR NEW.token<>OLD.token) THEN RAISE(ABORT,''''Broadcast terminal state immutable'''') END;
END''),(''astra_consent_complete28'',''trigger'',''CREATE TRIGGER astra_consent_complete28 BEFORE UPDATE OF migration_done ON astra_consent_runtime28 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_consent_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_consent_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''''''Consent profile missing'''''''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''''''Consent starts pending'''''''') END;
END''''),(''''astra_consent_off28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''''),(''''astra_consent_runtime28'''',''''table'''',''''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''''''consent28-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''''),(''''astra_consent_sync28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''''''cancelled'''''''',last_reason=''''''''consent_revision_changed'''''''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''''''sending'''''''',''''''''retry'''''''');
END''''),(''''astra_consent_update28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''''''Consent identity immutable'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''''''daily-forecast-v1'''''''' AND NEW.source=''''''''explicit_private_button'''''''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''''''working'''''''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''''''Invalid consent transition'''''''') END;
END''''),(''''astra_delivery_capture_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_capture_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_consent28'''',''''table'''',''''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''''''daily-forecast-v1''''''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''''),(''''astra_delivery_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''''),(''''astra_delivery_guard_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_delivery_guard_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_notification_consent28'''',''''table'''',''''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''''''daily-forecast-v1'''''''' AND consent_at>0 AND source=''''''''explicit_private_button'''''''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''''''*[^a-f0-9]*'''''''' AND pending_revision=revision AND pending_version=''''''''daily-forecast-v1'''''''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''''),(''''idx_consent28_active'''',''''index'''',''''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''''),(''''idx_consent28_pending'''',''''index'''',''''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''Consent schema definition mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_runtime03 WHERE singleton=1 AND migration_done=1) THEN RAISE(ABORT,''''0027 incomplete'''') END;
END''),(''astra_consent_erase28'',''trigger'',''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_consent_insert28'',''trigger'',''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''Consent profile missing'''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''Consent starts pending'''') END;
END''),(''astra_consent_off28'',''trigger'',''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''),(''astra_consent_runtime28'',''table'',''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''consent28-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''),(''astra_consent_sync28'',''trigger'',''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''cancelled'''',last_reason=''''consent_revision_changed'''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''sending'''',''''retry'''');
END''),(''astra_consent_update28'',''trigger'',''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''Consent identity immutable'''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''daily-forecast-v1'''' AND NEW.source=''''explicit_private_button'''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''working'''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''Invalid consent transition'''') END;
END''),(''astra_debt_repayment_guard'',''trigger'',''CREATE TRIGGER astra_debt_repayment_guard BEFORE INSERT ON astra_debt_repayments BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_wallet_ledger l JOIN astra_refund_accounts a ON a.payer_id=l.telegram_id JOIN astra_users u ON u.telegram_id=l.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE p.generation=NEW.generation AND NEW.credit_key=NEW.generation||'''':''''||NEW.ledger_key AND l.idempotency_key=NEW.ledger_key AND l.telegram_id=NEW.payer_id AND NEW.amount=min(l.delta,a.debt) AND l.delta>0 AND u.balance>=NEW.amount) THEN RAISE(ABORT,''''Invalid debt repayment'''') END;
END''),(''astra_debt_repayment_immutable'',''trigger'',''CREATE TRIGGER astra_debt_repayment_immutable BEFORE UPDATE ON astra_debt_repayments BEGIN SELECT RAISE(ABORT,''''Debt repayment immutable''''); END''),(''astra_debt_repayment_post'',''trigger'',''CREATE TRIGGER astra_debt_repayment_post AFTER INSERT ON astra_debt_repayments BEGIN
 UPDATE astra_users SET balance=balance-NEW.amount WHERE telegram_id=NEW.payer_id;
 UPDATE astra_refund_accounts SET debt=debt-NEW.amount,updated_at=CURRENT_TIMESTAMP WHERE payer_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''debt:''''||NEW.credit_key,NEW.payer_id,-NEW.amount,''''refund:repayment'''');
END''),(''astra_debt_repayments'',''table'',''CREATE TABLE astra_debt_repayments (
 credit_key TEXT PRIMARY KEY, ledger_key TEXT NOT NULL, generation TEXT NOT NULL, payer_id INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_delivery_capture_insert28'',''trigger'',''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_capture_update28'',''trigger'',''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_consent28'',''table'',''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''daily-forecast-v1''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''),(''astra_delivery_erase28'',''trigger'',''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''),(''astra_delivery_guard_insert28'',''trigger'',''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_delivery_guard_update28'',''trigger'',''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_erase'',''trigger'',''CREATE TRIGGER astra_erase AFTER DELETE ON astra_users BEGIN
  UPDATE astra_operations SET source_id=NULL WHERE source_id=OLD.telegram_id;
  UPDATE astra_users SET referrer_id=NULL WHERE referrer_id=OLD.telegram_id;
  DELETE FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_tarot_requests WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_operations WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_update_jobs WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_broadcast_jobs WHERE telegram_id=OLD.telegram_id;
END''),(''astra_external_refunds'',''table'',''CREATE TABLE astra_external_refunds (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, order_id TEXT, payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL,
 source TEXT NOT NULL CHECK(source IN (''''api'''',''''message'''',''''reconcile'''')), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_forecast_daily'',''table'',''CREATE TABLE astra_forecast_daily (
 sign TEXT NOT NULL CHECK(sign IN (''''aries'''',''''taurus'''',''''gemini'''',''''cancer'''',''''leo'''',''''virgo'''',''''libra'''',''''scorpio'''',''''sagittarius'''',''''capricorn'''',''''aquarius'''',''''pisces'''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 locale TEXT NOT NULL CHECK(locale=''''ru''''),
 free_text TEXT NOT NULL CHECK(length(trim(free_text))>0),
 extended_text TEXT NOT NULL CHECK(length(trim(extended_text))>0),
 number INTEGER NOT NULL CHECK(number BETWEEN 1 AND 9),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''legacy-hash-v1''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(sign,day,locale)
)''),(''astra_forecast_daily_immutable'',''trigger'',''CREATE TRIGGER astra_forecast_daily_immutable BEFORE UPDATE ON astra_forecast_daily BEGIN
 SELECT RAISE(ABORT,''''Forecast cache is immutable'''');
END''),(''astra_forecast_erase'',''trigger'',''CREATE TRIGGER astra_forecast_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_forecast_unlocks WHERE telegram_id=OLD.telegram_id;
END''),(''astra_forecast_guard'',''trigger'',''CREATE TRIGGER astra_forecast_guard BEFORE INSERT ON astra_forecast_unlocks BEGIN
 SELECT CASE WHEN NEW.price<>4 OR date(NEW.day,''''+0 days'''') IS NULL OR date(NEW.day,''''+0 days'''')<>NEW.day
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND balance>=4)
   THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_forecast_daily WHERE sign=NEW.sign AND day=NEW.day AND locale=NEW.locale)
   THEN RAISE(ABORT,''''Forecast snapshot missing'''') END;
END''),(''astra_forecast_post'',''trigger'',''CREATE TRIGGER astra_forecast_post AFTER INSERT ON astra_forecast_unlocks BEGIN
 UPDATE astra_users SET balance=balance-4 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
  VALUES(''''forecast:extended:''''||NEW.telegram_id||'''':''''||NEW.day,NULL,NEW.telegram_id,-4,''''forecast:extended'''');
END''),(''astra_forecast_unlock_immutable'',''trigger'',''CREATE TRIGGER astra_forecast_unlock_immutable BEFORE UPDATE ON astra_forecast_unlocks BEGIN
 SELECT RAISE(ABORT,''''Paid forecast is immutable'''');
END''),(''astra_forecast_unlocks'',''table'',''CREATE TABLE astra_forecast_unlocks (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 sign TEXT NOT NULL,
 locale TEXT NOT NULL CHECK(locale=''''ru''''),
 price INTEGER NOT NULL CHECK(price=4),
 result_text TEXT NOT NULL CHECK(length(trim(result_text))>0),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''legacy-hash-v1''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(telegram_id,day),
 FOREIGN KEY(sign,day,locale) REFERENCES astra_forecast_daily(sign,day,locale)
)'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 1 mismatch'') END;
END'),('astra_tarot30_complete_part_02','trigger','CREATE TRIGGER astra_tarot30_complete_part_02 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_notification_consent28'',''table'',''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''daily-forecast-v1'''' AND consent_at>0 AND source=''''explicit_private_button'''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''*[^a-f0-9]*'''' AND pending_revision=revision AND pending_version=''''daily-forecast-v1'''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''),(''astra_old_day_disabled26'',''trigger'',''CREATE TRIGGER astra_old_day_disabled26 BEFORE INSERT ON astra_policy_days BEGIN SELECT RAISE(IGNORE); END''),(''astra_old_reward_disabled26'',''trigger'',''CREATE TRIGGER astra_old_reward_disabled26 BEFORE INSERT ON astra_reward_claims BEGIN SELECT RAISE(IGNORE); END''),(''astra_old_shell_disabled26'',''trigger'',''CREATE TRIGGER astra_old_shell_disabled26 BEFORE INSERT ON astra_shell_rewards
 WHEN NOT EXISTS(SELECT 1 FROM astra_bonus_awards26 WHERE telegram_id=NEW.telegram_id AND kind=''''gpt6'''') BEGIN SELECT RAISE(IGNORE); END''),(''astra_operation_guard26'',''trigger'',''CREATE TRIGGER astra_operation_guard26 BEFORE INSERT ON astra_operations BEGIN
 SELECT CASE WHEN NEW.reason<>''''tarot'''' THEN RAISE(IGNORE) END;
 -- New -3 requests are obsolete. Fulfilment may only read a previously paid operation.
 SELECT RAISE(IGNORE);
END''),(''astra_operation_post'',''trigger'',''CREATE TRIGGER astra_operation_post AFTER INSERT ON astra_operations BEGIN
  UPDATE astra_users SET balance=balance+NEW.delta,
    last_gift_day=CASE WHEN NEW.reason=''''daily'''' THEN NEW.day ELSE last_gift_day END,
    channel_rewarded=CASE WHEN NEW.reason=''''channel'''' THEN 1 ELSE channel_rewarded END
    WHERE telegram_id=NEW.telegram_id;
  INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
    VALUES(NEW.operation_id,NEW.operation_id,NEW.telegram_id,NEW.delta,NEW.reason);
END''),(''astra_operations'',''table'',''CREATE TABLE astra_operations (
  operation_id TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  source_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
  reason TEXT NOT NULL CHECK(reason IN (''''daily'''',''''channel'''',''''referral'''',''''tarot'''')),
  delta INTEGER NOT NULL,
  day TEXT,
  result TEXT,
  delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''')),
  lease TEXT,
  lease_until INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK((reason=''''daily'''' AND delta=1 AND day IS NOT NULL) OR
        (reason IN (''''channel'''',''''referral'''') AND delta=5) OR
        (reason=''''tarot'''' AND delta=-3 AND result IS NOT NULL))
)''),(''astra_orders_delete26'',''trigger'',''CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
END''),(''astra_orders_index_new26'',''trigger'',''CREATE TRIGGER astra_orders_index_new26 AFTER INSERT ON astra_payment_orders26 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''),(''astra_orders_index_old26'',''trigger'',''CREATE TRIGGER astra_orders_index_old26 AFTER INSERT ON astra_payment_orders BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''),(''astra_orders_insert26'',''trigger'',''CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders26(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,''''created''''),coalesce(NEW.delivery,''''pending''''),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END''),(''astra_orders_unindex_new26'',''trigger'',''CREATE TRIGGER astra_orders_unindex_new26 AFTER DELETE ON astra_payment_orders26 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''),(''astra_orders_unindex_old26'',''trigger'',''CREATE TRIGGER astra_orders_unindex_old26 AFTER DELETE ON astra_payment_orders BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''),(''astra_orders_update26'',''trigger'',''CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END''),(''astra_patch26'',''table'',''CREATE TABLE astra_patch26 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''policy-v3'''' CHECK(version=''''policy-v3''''),
 source_policy_idle INTEGER NOT NULL CHECK(source_policy_idle=1), enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 start_day TEXT,activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN(0,1)),notice_approved INTEGER NOT NULL DEFAULT 0 CHECK(notice_approved IN(0,1)),
 active_key_id TEXT, unsafe_until INTEGER NOT NULL DEFAULT 0,installed_at INTEGER NOT NULL DEFAULT(unixepoch()),migration_done INTEGER NOT NULL DEFAULT 0,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''+0 days'''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL),CHECK(enabled=0 OR (notice_approved=1 AND active_key_id IS NOT NULL))
)''),(''astra_patch_policy_guard26'',''trigger'',''CREATE TRIGGER astra_patch_policy_guard26 BEFORE UPDATE ON astra_patch26 WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR(OLD.activated=1 AND NEW.activated<>1) OR NEW.version<>OLD.version BEGIN SELECT RAISE(ABORT,''''Patch policy immutable''''); END''),(''astra_payment_anomalies'',''table'',''CREATE TABLE astra_payment_anomalies (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, payer_id INTEGER NOT NULL, payload TEXT NOT NULL, currency TEXT NOT NULL, xtr INTEGER NOT NULL,
 scope TEXT NOT NULL, reason TEXT NOT NULL, status TEXT NOT NULL DEFAULT ''''needs_review'''', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_audit'',''table'',''CREATE TABLE astra_payment_audit (
 audit_id TEXT PRIMARY KEY,kind TEXT NOT NULL,charge_hash TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_erase26'',''trigger'',''CREATE TRIGGER astra_payment_erase26 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders26 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders26 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts26 r WHERE r.order_id=astra_payment_orders26.order_id);
END''),(''astra_payment_order_index26'',''table'',''CREATE TABLE astra_payment_order_index26 (seq INTEGER PRIMARY KEY AUTOINCREMENT,order_id TEXT NOT NULL UNIQUE)''),(''astra_payment_order_snapshot'',''trigger'',''CREATE TRIGGER astra_payment_order_snapshot BEFORE UPDATE ON astra_payment_orders WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Order price snapshot immutable''''); END''),(''astra_payment_order_snapshot26'',''trigger'',''CREATE TRIGGER astra_payment_order_snapshot26 BEFORE UPDATE ON astra_payment_orders26 WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Order price snapshot immutable''''); END''),(''astra_payment_orders'',''table'',''CREATE TABLE astra_payment_orders (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''''stars-pack-v1''''), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''created'''' CHECK(status IN (''''created'''',''''invoiced'''',''''confirmed'''',''''credited'''',''''refund_requested'''',''''refund_in_progress'''',''''refunded'''',''''needs_review'''')),
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''unknown'''',''''failed'''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=100) OR (package=25 AND xtr=25 AND dust=270) OR (package=50 AND xtr=50 AND dust=570))
)''),(''astra_payment_orders26'',''table'',''CREATE TABLE astra_payment_orders26 (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''''stars-pack-v2''''), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''created'''' CHECK(status IN (''''created'''',''''invoiced'''',''''confirmed'''',''''credited'''',''''refund_requested'''',''''refund_in_progress'''',''''refunded'''',''''needs_review'''')),
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''unknown'''',''''failed'''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=40) OR (package=25 AND xtr=25 AND dust=110) OR (package=50 AND xtr=50 AND dust=240))
)''),(''astra_payment_purge'',''trigger'',''CREATE TRIGGER astra_payment_purge BEFORE DELETE ON astra_payment_orders BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''Unresolved debt blocks payment erasure'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts WHERE order_id=OLD.order_id;
END''),(''astra_payment_purge26'',''trigger'',''CREATE TRIGGER astra_payment_purge26 BEFORE DELETE ON astra_payment_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts26 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''Unresolved debt blocks payment erasure'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts26 WHERE order_id=OLD.order_id;
END''),(''astra_payment_purge_closed'',''trigger'',''CREATE TRIGGER astra_payment_purge_closed AFTER DELETE ON astra_payment_orders
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''),(''astra_payment_purge_closed26'',''trigger'',''CREATE TRIGGER astra_payment_purge_closed26 AFTER DELETE ON astra_payment_orders26
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''),(''astra_payment_receipt_guard'',''trigger'',''CREATE TRIGGER astra_payment_receipt_guard BEFORE INSERT ON astra_payment_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''paid'''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_payment_orders o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_payment_orders o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''XTR'''') THEN RAISE(ABORT,''''Payment snapshot mismatch'''') END;
END''),(''astra_payment_receipt_guard26'',''trigger'',''CREATE TRIGGER astra_payment_receipt_guard26 BEFORE INSERT ON astra_payment_receipts26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''paid'''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''XTR'''') THEN RAISE(ABORT,''''Payment snapshot mismatch'''') END;
END''),(''astra_payment_receipt_immutable'',''trigger'',''CREATE TRIGGER astra_payment_receipt_immutable BEFORE UPDATE ON astra_payment_receipts BEGIN SELECT RAISE(ABORT,''''Payment proof immutable''''); END''),(''astra_payment_receipt_immutable26'',''trigger'',''CREATE TRIGGER astra_payment_receipt_immutable26 BEFORE UPDATE ON astra_payment_receipts26 BEGIN SELECT RAISE(ABORT,''''Payment proof immutable''''); END''),(''astra_payment_receipt_post'',''trigger'',''CREATE TRIGGER astra_payment_receipt_post AFTER INSERT ON astra_payment_receipts BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''refunded'''' THEN 1 ELSE 0 END FROM astra_payment_orders WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''stars:''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''payment:stars'''' FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_payment_orders SET status=CASE WHEN NEW.kind=''''refunded'''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''refunded'''' WHEN (SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash)>0 THEN ''''credited'''' ELSE ''''needs_review'''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''),(''astra_payment_receipt_post26'',''trigger'',''CREATE TRIGGER astra_payment_receipt_post26 AFTER INSERT ON astra_payment_receipts26 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''refunded'''' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''stars:''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''payment:stars'''' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''''refunded'''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''refunded'''' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''''credited'''' ELSE ''''needs_review'''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''),(''astra_payment_receipts'',''table'',''CREATE TABLE astra_payment_receipts (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''paid'''',''''refunded'''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_receipts26'',''table'',''CREATE TABLE astra_payment_receipts26 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders26(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''paid'''',''''refunded'''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_tombstones'',''table'',''CREATE TABLE astra_payment_tombstones (charge_hash TEXT PRIMARY KEY CHECK(length(charge_hash)=64), xtr INTEGER NOT NULL CHECK(xtr>0), dust INTEGER NOT NULL CHECK(dust>=0), credited_dust INTEGER NOT NULL CHECK(credited_dust>=0 AND credited_dust<=dust), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')), refunded INTEGER NOT NULL DEFAULT 0 CHECK(refunded IN (0,1)), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''),(''astra_policy'',''table'',''CREATE TABLE astra_policy (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL DEFAULT ''''policy-v2'''' CHECK(version=''''policy-v2''''),
 enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)), start_day TEXT,
 activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN (0,1)), migration_done INTEGER NOT NULL DEFAULT 0,
 stars_enabled INTEGER NOT NULL DEFAULT 0 CHECK(stars_enabled IN (0,1)), payment_scope TEXT CHECK(payment_scope IN (''''test'''',''''production'''')),
 support TEXT, terms_version TEXT, retention_days INTEGER NOT NULL DEFAULT 0, verified_bot_id INTEGER,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''+0 days'''') IS NOT NULL AND date(start_day,''''+0 days'''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL)
)''),(''astra_policy_date_guard'',''trigger'',''CREATE TRIGGER astra_policy_date_guard BEFORE UPDATE ON astra_policy WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR (OLD.activated=1 AND NEW.activated<>1) OR (OLD.verified_bot_id IS NOT NULL AND (NEW.verified_bot_id IS NULL OR NEW.verified_bot_id<>OLD.verified_bot_id)) OR NEW.version<>OLD.version OR (OLD.payment_scope IS NOT NULL AND (NEW.payment_scope IS NULL OR NEW.payment_scope<>OLD.payment_scope)) BEGIN SELECT RAISE(ABORT,''''Policy cutover/scope immutable''''); END''),(''astra_policy_day_immutable'',''trigger'',''CREATE TRIGGER astra_policy_day_immutable BEFORE UPDATE ON astra_policy_days BEGIN SELECT RAISE(ABORT,''''Policy day immutable''''); END''),(''astra_policy_days'',''table'',''CREATE TABLE astra_policy_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day), streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id), PRIMARY KEY(telegram_id,day)
)''),(''astra_policy_erase'',''trigger'',''CREATE TRIGGER astra_policy_erase AFTER DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''pending'''',''''eligible'''') THEN ''''cancelled'''' ELSE status END WHERE referrer=OLD.telegram_id;
 DELETE FROM astra_referral_payouts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_referral_contracts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_reward_claims WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_days WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_events WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_user_policy WHERE telegram_id=OLD.telegram_id;
 UPDATE astra_payment_orders SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts r WHERE r.order_id=astra_payment_orders.order_id);
END''),(''astra_policy_events'',''table'',''CREATE TABLE astra_policy_events (
 update_id INTEGER PRIMARY KEY, telegram_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT, source TEXT NOT NULL CHECK(source IN (''''message'''',''''callback'''',''''legacy'''')),
 legacy INTEGER NOT NULL CHECK(legacy IN (0,1)), processed INTEGER NOT NULL DEFAULT 0 CHECK(processed IN (0,1)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK(legacy=1 OR (telegram_id IS NOT NULL AND length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day))
)''),(''astra_positive_debt'',''trigger'',''CREATE TRIGGER astra_positive_debt AFTER INSERT ON astra_wallet_ledger WHEN NEW.delta>0 AND EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0) BEGIN
 INSERT INTO astra_debt_repayments(credit_key,ledger_key,generation,payer_id,amount) SELECT p.generation||'''':''''||NEW.idempotency_key,NEW.idempotency_key,p.generation,NEW.telegram_id,min(NEW.delta,a.debt) FROM astra_refund_accounts a JOIN astra_user_policy p ON p.telegram_id=a.payer_id WHERE a.payer_id=NEW.telegram_id;
END''),(''astra_processed_updates'',''table'',''CREATE TABLE astra_processed_updates (
  update_id INTEGER PRIMARY KEY,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_receipts_insert26'',''trigger'',''CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
END''),(''astra_referral_contracts'',''table'',''CREATE TABLE astra_referral_contracts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 referrer INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''legacy'''',''''v2'''')),
 status TEXT NOT NULL CHECK(status IN (''''pending'''',''''eligible'''',''''paid'''',''''cancelled'''')), created_day TEXT NOT NULL, paid_day TEXT, CHECK(referrer IS NULL OR referrer<>invitee)
)''),(''astra_referral_payout_guard'',''trigger'',''CREATE TRIGGER astra_referral_payout_guard BEFORE INSERT ON astra_referral_payouts BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_referral_contracts c JOIN astra_users u ON u.telegram_id=c.referrer JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee=NEW.invitee AND c.mode=''''v2'''' AND c.status=''''eligible'''' AND i.zodiac IS NOT NULL AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=c.invitee)>=2)
 THEN RAISE(IGNORE) END;
END'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 2 mismatch'') END;
END'),('astra_tarot30_complete_part_03','trigger','CREATE TRIGGER astra_tarot30_complete_part_03 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_referral_payout_post'',''trigger'',''CREATE TRIGGER astra_referral_payout_post AFTER INSERT ON astra_referral_payouts BEGIN
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''reward:''''||p.generation||'''':referrer:''''||c.generation,c.referrer,p.generation,''''referrer'''',NEW.day,14,c.generation FROM astra_referral_contracts c JOIN astra_user_policy p ON p.telegram_id=c.referrer WHERE c.invitee=NEW.invitee;
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''reward:''''||generation||'''':invitee:''''||generation,invitee,generation,''''invitee'''',NEW.day,4,generation FROM astra_referral_contracts WHERE invitee=NEW.invitee;
 UPDATE astra_referral_contracts SET status=''''paid'''',paid_day=NEW.day WHERE invitee=NEW.invitee;
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.invitee;
END''),(''astra_referral_payouts'',''table'',''CREATE TABLE astra_referral_payouts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_referral_contracts(invitee) ON DELETE CASCADE,
 day TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_referrer_erasing'',''trigger'',''CREATE TRIGGER astra_referrer_erasing BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''pending'''',''''eligible'''') THEN ''''cancelled'''' ELSE status END WHERE referrer=OLD.telegram_id;
END''),(''astra_refund_account_erasing'',''trigger'',''CREATE TRIGGER astra_refund_account_erasing BEFORE DELETE ON astra_refund_accounts BEGIN
 SELECT CASE WHEN OLD.debt<>0 OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id) OR OLD.updated_at>=datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''') THEN RAISE(ABORT,''''Refund account still required'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_external_refunds WHERE payer_id=OLD.payer_id);
 DELETE FROM astra_refund_settlements WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_external_refunds WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_payment_anomalies WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_debt_repayments WHERE payer_id=OLD.payer_id;
END''),(''astra_refund_accounts'',''table'',''CREATE TABLE astra_refund_accounts (payer_id INTEGER PRIMARY KEY, debt INTEGER NOT NULL DEFAULT 0 CHECK(debt>=0), updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''),(''astra_refund_notice_guard'',''trigger'',''CREATE TRIGGER astra_refund_notice_guard BEFORE INSERT ON astra_external_refunds BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND refunded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_receipts26 r WHERE r.charge_hash=NEW.charge_hash AND (r.charge_id<>NEW.charge_id OR r.payer_id<>NEW.payer_id OR r.currency<>NEW.currency OR r.xtr<>NEW.xtr OR r.order_id<>NEW.order_id)) THEN RAISE(ABORT,''''Refund proof mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) AND NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND payer_id=NEW.payer_id AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash AND payer_id=NEW.payer_id AND currency=NEW.currency AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND xtr=NEW.xtr AND scope=(SELECT payment_scope FROM astra_policy WHERE singleton=1)) THEN RAISE(ABORT,''''Refund needs known proof'''') END;
END''),(''astra_refund_notice_immutable'',''trigger'',''CREATE TRIGGER astra_refund_notice_immutable BEFORE UPDATE ON astra_external_refunds BEGIN SELECT RAISE(ABORT,''''Refund notice immutable''''); END''),(''astra_refund_notice_post'',''trigger'',''CREATE TRIGGER astra_refund_notice_post AFTER INSERT ON astra_external_refunds BEGIN
 INSERT OR IGNORE INTO astra_all_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind)
 SELECT NEW.charge_id,NEW.charge_hash,o.order_id,NEW.payer_id,NEW.currency,NEW.xtr,o.dust,''''refunded'''' FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=o.order_id);
 INSERT INTO astra_refund_settlements(charge_hash,payer_id,reversed_dust,removed,debt_added)
 SELECT NEW.charge_hash,NEW.payer_id,coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0),min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)-min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)) FROM (SELECT 1) d LEFT JOIN astra_all_receipts26 r ON r.charge_hash=NEW.charge_hash LEFT JOIN astra_users u ON u.telegram_id=NEW.payer_id LEFT JOIN astra_payment_tombstones t ON t.charge_hash=NEW.charge_hash;
 INSERT OR IGNORE INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,0,0,scope,1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_tombstones SET refunded=1 WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_all_orders26 SET status=''''refunded'''',updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id AND EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=NEW.order_id AND charge_hash=NEW.charge_hash);
 UPDATE astra_refund_requests SET status=''''refunded'''',lease_until=0,updated_at=CURRENT_TIMESTAMP WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_anomalies SET status=''''refunded'''' WHERE charge_hash=NEW.charge_hash;
END''),(''astra_refund_request_audit'',''trigger'',''CREATE TRIGGER astra_refund_request_audit AFTER UPDATE ON astra_refund_requests BEGIN
 INSERT INTO astra_payment_audit(audit_id,kind,charge_hash) VALUES(lower(hex(randomblob(16))),''''refund_state:''''||OLD.status||'''':''''||NEW.status,NEW.charge_hash);
END''),(''astra_refund_requests'',''table'',''CREATE TABLE astra_refund_requests (
 charge_hash TEXT PRIMARY KEY, status TEXT NOT NULL DEFAULT ''''requested'''' CHECK(status IN (''''requested'''',''''in_progress'''',''''needs_review'''',''''refunded'''')),
 lease TEXT, lease_until INTEGER NOT NULL DEFAULT 0, attempts INTEGER NOT NULL DEFAULT 0, last_error TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_refund_settlement_immutable'',''trigger'',''CREATE TRIGGER astra_refund_settlement_immutable BEFORE UPDATE ON astra_refund_settlements BEGIN SELECT RAISE(ABORT,''''Refund settlement immutable''''); END''),(''astra_refund_settlement_post'',''trigger'',''CREATE TRIGGER astra_refund_settlement_post AFTER INSERT ON astra_refund_settlements BEGIN
 UPDATE astra_users SET balance=balance-NEW.removed WHERE telegram_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) SELECT ''''refund:''''||NEW.charge_hash,NEW.payer_id,-NEW.removed,''''refund:cash'''' WHERE EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id);
 INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(NEW.payer_id,NEW.debt_added) ON CONFLICT(payer_id) DO UPDATE SET debt=debt+excluded.debt,updated_at=CURRENT_TIMESTAMP;
END''),(''astra_refund_settlements'',''table'',''CREATE TABLE astra_refund_settlements (
 charge_hash TEXT PRIMARY KEY REFERENCES astra_external_refunds(charge_hash), payer_id INTEGER NOT NULL,
 reversed_dust INTEGER NOT NULL CHECK(reversed_dust>=0), removed INTEGER NOT NULL CHECK(removed>=0), debt_added INTEGER NOT NULL CHECK(debt_added>=0),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, CHECK(removed+debt_added=reversed_dust)
)''),(''astra_register26'',''trigger'',''CREATE TRIGGER astra_register26 AFTER INSERT ON astra_users BEGIN
 INSERT INTO astra_user_policy(telegram_id,generation,mode,registered_day) VALUES(NEW.telegram_id,lower(hex(randomblob(16))),''''legacy'''',date(NEW.created_at,''''+3 hours''''));
 UPDATE astra_users SET balance=0 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_bonus_profiles26(telegram_id,generation,mode,registered_day,seeded)
 SELECT telegram_id,generation,CASE WHEN EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR(start_day IS NOT NULL AND date(NEW.created_at,''''+3 hours'''')>=start_day)) THEN ''''new'''' ELSE ''''legacy'''' END,registered_day,1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''opening:''''||NEW.telegram_id,NEW.telegram_id,0,''''registration'''');
 INSERT INTO astra_bonus_referrals26(invitee,inviter,inviter_generation,invitee_generation,mode,status,created_day)
 SELECT NEW.telegram_id,NEW.referrer_id,i.generation,n.generation,CASE n.mode WHEN ''''new'''' THEN ''''new'''' ELSE ''''legacy'''' END,''''pending'''',n.registered_day FROM astra_bonus_profiles26 n JOIN astra_bonus_profiles26 i ON i.telegram_id=NEW.referrer_id WHERE n.telegram_id=NEW.telegram_id AND NEW.referrer_id<>NEW.telegram_id;
END''),(''astra_reward_claims'',''table'',''CREATE TABLE astra_reward_claims (
 claim_id TEXT PRIMARY KEY, telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, policy_version TEXT NOT NULL DEFAULT ''''policy-v2'''' CHECK(policy_version=''''policy-v2''''),
 kind TEXT NOT NULL CHECK(kind IN (''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''channel'''',''''referrer'''',''''invitee'''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day), amount INTEGER NOT NULL,
 reference TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(telegram_id,generation,kind,reference),
 CHECK((kind IN (''''initial'''',''''thirty'''') AND amount=12) OR (kind IN (''''daily'''',''''first3'''') AND amount=3) OR (kind=''''weekly'''' AND amount=5) OR (kind=''''channel'''' AND amount=8) OR (kind=''''referrer'''' AND amount=14) OR (kind=''''invitee'''' AND amount=4))
)''),(''astra_reward_guard'',''trigger'',''CREATE TRIGGER astra_reward_guard BEFORE INSERT ON astra_reward_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day)
 OR NOT EXISTS(SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id) WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''initial'''' AND NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND mode=''''v2'''') THEN RAISE(ABORT,''''Initial reward requires a new policy profile'''') END;
 SELECT CASE WHEN NEW.kind IN (''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Reward requires a policy day'''') END;
 SELECT CASE WHEN NEW.kind=''''first3'''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) THEN RAISE(ABORT,''''Three-day condition missing'''') END;
 SELECT CASE WHEN NEW.kind=''''weekly'''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(ABORT,''''Weekly condition missing'''') END;
 SELECT CASE WHEN NEW.kind=''''thirty'''' AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day<=NEW.day)<30 THEN RAISE(ABORT,''''Thirty distinct dates required'''') END;
 SELECT CASE WHEN NEW.kind=''''channel'''' AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN (''''referrer'''',''''invitee'''') AND NOT EXISTS(SELECT 1 FROM astra_referral_payouts p JOIN astra_referral_contracts c ON c.invitee=p.invitee WHERE c.generation=NEW.reference AND c.mode=''''v2'''' AND c.status IN (''''pending'''',''''eligible'''') AND ((NEW.kind=''''referrer'''' AND c.referrer=NEW.telegram_id) OR (NEW.kind=''''invitee'''' AND c.invitee=NEW.telegram_id))) THEN RAISE(ABORT,''''Referral payout missing'''') END;
 SELECT CASE WHEN NEW.claim_id<>''''reward:''''||NEW.generation||'''':''''||NEW.kind||'''':''''||NEW.reference OR NEW.reference IS NULL OR (NEW.kind IN (''''daily'''',''''weekly'''') AND NEW.reference<>NEW.day) OR (NEW.kind IN (''''initial'''',''''first3'''',''''thirty'''',''''channel'''') AND NEW.reference<>''''once'''') THEN RAISE(ABORT,''''Noncanonical reward key'''') END;
END''),(''astra_reward_immutable'',''trigger'',''CREATE TRIGGER astra_reward_immutable BEFORE UPDATE ON astra_reward_claims BEGIN SELECT RAISE(ABORT,''''Reward claim immutable''''); END''),(''astra_shell_erase'',''trigger'',''CREATE TRIGGER astra_shell_erase AFTER DELETE ON astra_users BEGIN
  DELETE FROM astra_shell_rewards WHERE telegram_id=OLD.telegram_id;
END''),(''astra_shell_reward_guard'',''trigger'',''CREATE TRIGGER astra_shell_reward_guard BEFORE INSERT ON astra_shell_rewards BEGIN
  SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id)
    THEN RAISE(ABORT,''''Reward requires a profile'''') END;
END''),(''astra_shell_rewards'',''table'',''CREATE TABLE astra_shell_rewards (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  code TEXT NOT NULL CHECK(code=''''gpt6''''),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(telegram_id,code)
)'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 3 mismatch'') END;
END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/5' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot30_complete_part_04','trigger','CREATE TRIGGER astra_tarot30_complete_part_04 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_tarot25_complete29'',''trigger'',''CREATE TRIGGER astra_tarot25_complete29 BEFORE UPDATE OF migration_done ON astra_tarot25_runtime29 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN OLD.migration_done=0 AND NEW.enabled<>0 THEN RAISE(ABORT,''''Tarot migration must complete OFF'''') END;
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_tarot25_erase29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_tarot25_ledger_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase Tarot ledger with profile'''''''');END''''),(''''astra_tarot25_ledger_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''''''Tarot ledger already exists'''''''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''''''tarot:v25'''''''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''''''tarot25:''''''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''''''Tarot ledger requires paid snapshot'''''''') END;
END''''),(''''astra_tarot25_ledger_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' OR OLD.idempotency_key LIKE ''''''''tarot25:%'''''''' OR NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot ledger immutable'''''''');END''''),(''''astra_tarot25_offer_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase Tarot offers with profile'''''''');END''''),(''''astra_tarot25_offer_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''''''open'''''''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''''''general'''''''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''''''Tarot offer gate/authority mismatch'''''''') END;
 SELECT CASE WHEN NEW.deck_version<>''''''''rws78-v1'''''''' OR NEW.engine_version<>''''''''tarot25-v1'''''''' OR NEW.spread_version<>''''''''tarot25-spreads-v1'''''''' OR NEW.snapshot_version<>''''''''tarot25-snapshot-v1'''''''' THEN RAISE(ABORT,''''''''Unsupported Tarot reader'''''''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''''''$.snapshot_version''''''''),'''''''''''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.deck_version''''''''),'''''''''''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.engine_version''''''''),'''''''''''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_version''''''''),'''''''''''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_id''''''''),'''''''''''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''''''$.theme''''''''),'''''''''''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''''''$.text''''''''),'''''''''''''''')<>NEW.result THEN RAISE(ABORT,''''''''Tarot snapshot metadata mismatch'''''''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''''''$.created_at'''''''') IS NOT ''''''''text'''''''' OR length(json_extract(NEW.snapshot_json,''''''''$.created_at''''''''))<>24 OR strftime(''''''''%Y-%m-%dT%H:%M:%fZ'''''''',json_extract(NEW.snapshot_json,''''''''$.created_at''''''''),''''''''+0 days'''''''') IS NOT json_extract(NEW.snapshot_json,''''''''$.created_at'''''''') THEN RAISE(ABORT,''''''''Invalid snapshot UTC'''''''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''''''$.cards''''''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''''''$.interpretation.positions''''''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''''''$.card_id'''''''')) FROM json_each(NEW.snapshot_json,''''''''$.cards''''''''))<>NEW.size THEN RAISE(ABORT,''''''''Invalid Tarot draw size/duplicates'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''''''$.cards'''''''') d WHERE coalesce(json_extract(d.value,''''''''$.card_id''''''''),'''''''''''''''') NOT IN(''''''''major-00'''''''',''''''''major-01'''''''',''''''''major-02'''''''',''''''''major-03'''''''',''''''''major-04'''''''',''''''''major-05'''''''',''''''''major-06'''''''',''''''''major-07'''''''',''''''''major-08'''''''',''''''''major-09'''''''',''''''''major-10'''''''',''''''''major-11'''''''',''''''''major-12'''''''',''''''''major-13'''''''',''''''''major-14'''''''',''''''''major-15'''''''',''''''''major-16'''''''',''''''''major-17'''''''',''''''''major-18'''''''',''''''''major-19'''''''',''''''''major-20'''''''',''''''''major-21'''''''',''''''''wands-ace'''''''',''''''''wands-02'''''''',''''''''wands-03'''''''',''''''''wands-04'''''''',''''''''wands-05'''''''',''''''''wands-06'''''''',''''''''wands-07'''''''',''''''''wands-08'''''''',''''''''wands-09'''''''',''''''''wands-10'''''''',''''''''wands-page'''''''',''''''''wands-knight'''''''',''''''''wands-queen'''''''',''''''''wands-king'''''''',''''''''cups-ace'''''''',''''''''cups-02'''''''',''''''''cups-03'''''''',''''''''cups-04'''''''',''''''''cups-05'''''''',''''''''cups-06'''''''',''''''''cups-07'''''''',''''''''cups-08'''''''',''''''''cups-09'''''''',''''''''cups-10'''''''',''''''''cups-page'''''''',''''''''cups-knight'''''''',''''''''cups-queen'''''''',''''''''cups-king'''''''',''''''''swords-ace'''''''',''''''''swords-02'''''''',''''''''swords-03'''''''',''''''''swords-04'''''''',''''''''swords-05'''''''',''''''''swords-06'''''''',''''''''swords-07'''''''',''''''''swords-08'''''''',''''''''swords-09'''''''',''''''''swords-10'''''''',''''''''swords-page'''''''',''''''''swords-knight'''''''',''''''''swords-queen'''''''',''''''''swords-king'''''''',''''''''pentacles-ace'''''''',''''''''pentacles-02'''''''',''''''''pentacles-03'''''''',''''''''pentacles-04'''''''',''''''''pentacles-05'''''''',''''''''pentacles-06'''''''',''''''''pentacles-07'''''''',''''''''pentacles-08'''''''',''''''''pentacles-09'''''''',''''''''pentacles-10'''''''',''''''''pentacles-page'''''''',''''''''pentacles-knight'''''''',''''''''pentacles-queen'''''''',''''''''pentacles-king'''''''') OR json_type(d.value,''''''''$.reversed'''''''') NOT IN(''''''''true'''''''',''''''''false'''''''') OR json_type(d.value,''''''''$.reversed'''''''') IS NULL
 OR coalesce(json_extract(d.value,''''''''$.position_id''''''''),'''''''''''''''')<>(SELECT json_extract(positions_json,''''''''$[''''''''||d.key||'''''''']'''''''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].card_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.card_id'''''''')
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].position_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.position_id'''''''')
 OR json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].reversed'''''''') IS NOT json_extract(d.value,''''''''$.reversed'''''''')) THEN RAISE(ABORT,''''''''Forged Tarot draw'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''false'''''''') OR
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''text'''''''' AND length(trim(json_extract(NEW.snapshot_json,''''''''$.question''''''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''true'''''''')
 ),0) OR json_type(NEW.snapshot_json,''''''''$.question'''''''') IS NULL OR json_type(NEW.snapshot_json,''''''''$.question_consent'''''''') IS NULL THEN RAISE(ABORT,''''''''Question consent missing'''''''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' THEN json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') ELSE ''''''''Вопрос: ''''''''||json_extract(NEW.snapshot_json,''''''''$.question'''''''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') END THEN RAISE(ABORT,''''''''Tarot text mismatch'''''''') END;
END''''),(''''astra_tarot25_offer_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''''''cancelled'''''''' OR OLD.status<>''''''''open'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot offer immutable'''''''');END''''),(''''astra_tarot25_offers29'''',''''table'''',''''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''''''*[^a-f0-9]*''''''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''''''general'''''''',''''''''relations'''''''',''''''''work'''''''',''''''''choice'''''''',''''''''resources'''''''',''''''''self'''''''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''''''open'''''''' CHECK(status IN(''''''''open'''''''',''''''''cancelled'''''''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''''),(''''astra_tarot25_price_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_price_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''''''tarot25-prices-proposal-v1'''''''' OR NOT((NEW.spread_id=''''''''basic-3'''''''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["situation","obstacle","advice"]'''''''') OR (NEW.spread_id=''''''''relations-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''relations'''''''' AND NEW.positions_json=''''''''["self","between","care"]'''''''') OR (NEW.spread_id=''''''''work-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''work'''''''' AND NEW.positions_json=''''''''["task","means","practice"]'''''''') OR (NEW.spread_id=''''''''choice-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''choice'''''''' AND NEW.positions_json=''''''''["criterion","tension","test"]'''''''') OR (NEW.spread_id=''''''''depth-5'''''''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["resource","barrier","tendency","step","integration"]'''''''') OR (NEW.spread_id=''''''''depth-7'''''''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["core","roots","inner","outer","obstacle","support","direction"]'''''''') OR (NEW.spread_id=''''''''celtic-10'''''''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''''''')) THEN RAISE(ABORT,''''''''Unsupported Tarot price'''''''') END;
END''''),(''''astra_tarot25_price_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_prices29'''',''''table'''',''''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''''),(''''astra_tarot25_purchase_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase paid Tarot with profile'''''''');END''''),(''''astra_tarot25_purchase_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''tarot25:''''''''||NEW.offer_id) THEN RAISE(ABORT,''''''''Tarot debit already recorded'''''''') END;
 SELECT CASE WHEN NEW.delivery<>''''''''pending'''''''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''''''open'''''''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''''''Tarot purchase authority/funds/gate mismatch'''''''') END;
END''''),(''''astra_tarot25_purchase_post29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''tarot25:''''''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''''''tarot:v25'''''''');
END''''),(''''astra_tarot25_purchase_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''''''Paid Tarot snapshot immutable'''''''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''sent'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''sending'''''''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''''''sending'''''''' AND NEW.delivery IN(''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''cancelled'''''''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''''''Invalid Tarot delivery transition'''''''') END;
END''''),(''''astra_tarot25_purchases29'''',''''table'''',''''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN(''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''''),(''''astra_tarot25_runtime29'''',''''table'''',''''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''tarot25-policy-v1'''''''' CHECK(version=''''''''tarot25-policy-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''''''tarot25-prices-proposal-v1'''''''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''''),(''''astra_tarot25_runtime_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''''''Tarot runtime required'''''''');END''''),(''''astra_tarot25_runtime_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''''''Tarot migration must finish before enable'''''''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''''''Invalid Tarot runtime transition'''''''') END;
END''''),(''''astra_tarot25_runtime_insert29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''''),(''''astra_tarot25_runtime_revision29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''''),(''''idx_tarot25_offers29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''''),(''''idx_tarot25_purchases29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''Tarot29 definition mismatch'''') END;
 SELECT CASE WHEN (WITH expected(price_version,spread_id,size,price,theme,positions_json) AS (VALUES (''''tarot25-prices-proposal-v1'''',''''basic-3'''',3,5,''''general'''',''''["situation","obstacle","advice"]''''),(''''tarot25-prices-proposal-v1'''',''''relations-3'''',3,8,''''relations'''',''''["self","between","care"]''''),(''''tarot25-prices-proposal-v1'''',''''work-3'''',3,8,''''work'''',''''["task","means","practice"]''''),(''''tarot25-prices-proposal-v1'''',''''choice-3'''',3,8,''''choice'''',''''["criterion","tension","test"]''''),(''''tarot25-prices-proposal-v1'''',''''depth-5'''',5,14,''''general'''',''''["resource","barrier","tendency","step","integration"]''''),(''''tarot25-prices-proposal-v1'''',''''depth-7'''',7,21,''''general'''',''''["core","roots","inner","outer","obstacle","support","direction"]''''),(''''tarot25-prices-proposal-v1'''',''''celtic-10'''',10,32,''''general'''',''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''')) SELECT count(*) FROM expected e LEFT JOIN astra_tarot25_prices29 t USING(price_version,spread_id) WHERE t.size IS NOT e.size OR t.price IS NOT e.price OR t.theme IS NOT e.theme OR t.positions_json IS NOT e.positions_json)>0 THEN RAISE(ABORT,''''Tarot29 price data mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_consent_runtime28 WHERE singleton=1 AND migration_done=1) OR NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND migration_done=1) OR (SELECT count(*) FROM astra_tarot25_prices29)<>7 THEN RAISE(ABORT,''''Tarot29 prerequisites incomplete'''') END;
END''),(''astra_tarot25_erase29'',''trigger'',''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot25_ledger_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase Tarot ledger with profile'''');END''),(''astra_tarot25_ledger_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''Tarot ledger already exists'''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''tarot:v25'''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''tarot25:''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''Tarot ledger requires paid snapshot'''') END;
END''),(''astra_tarot25_ledger_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' OR OLD.idempotency_key LIKE ''''tarot25:%'''' OR NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN SELECT RAISE(ABORT,''''Tarot ledger immutable'''');END''),(''astra_tarot25_offer_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||OLD.offer_id) OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_claims c JOIN astra_tarot30_cleanup_runs r ON r.token=c.token JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_user_policy p ON p.telegram_id=OLD.telegram_id WHERE c.offer_id=OLD.offer_id AND c.telegram_id=OLD.telegram_id AND c.generation=OLD.generation AND p.generation=OLD.generation AND c.created_at=OLD.created_at AND c.expires_at=OLD.expires_at AND c.status=OLD.status AND OLD.expires_at+s.retention_seconds<=unixepoch() AND s.cleanup_enabled=1 AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision) THEN RAISE(ABORT,''''DRAFT_DELETE_REQUIRES_CLEANUP_UNPAID_PROOF'''') END;
END'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 4 mismatch'') END;
END'),('astra_tarot30_complete_part_05','trigger','CREATE TRIGGER astra_tarot30_complete_part_05 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_tarot25_offer_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''open'''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''general'''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''Tarot offer gate/authority mismatch'''') END;
 SELECT CASE WHEN NEW.deck_version<>''''rws78-v1'''' OR NEW.engine_version<>''''tarot25-v1'''' OR NEW.spread_version<>''''tarot25-spreads-v1'''' OR NEW.snapshot_version<>''''tarot25-snapshot-v1'''' THEN RAISE(ABORT,''''Unsupported Tarot reader'''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''$.snapshot_version''''),'''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''$.deck_version''''),'''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''$.engine_version''''),'''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_version''''),'''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_id''''),'''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''$.theme''''),'''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''$.text''''),'''''''')<>NEW.result THEN RAISE(ABORT,''''Tarot snapshot metadata mismatch'''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''$.created_at'''') IS NOT ''''text'''' OR length(json_extract(NEW.snapshot_json,''''$.created_at''''))<>24 OR strftime(''''%Y-%m-%dT%H:%M:%fZ'''',json_extract(NEW.snapshot_json,''''$.created_at''''),''''+0 days'''') IS NOT json_extract(NEW.snapshot_json,''''$.created_at'''') THEN RAISE(ABORT,''''Invalid snapshot UTC'''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''$.cards''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''$.interpretation.positions''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''$.card_id'''')) FROM json_each(NEW.snapshot_json,''''$.cards''''))<>NEW.size THEN RAISE(ABORT,''''Invalid Tarot draw size/duplicates'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''$.cards'''') d WHERE coalesce(json_extract(d.value,''''$.card_id''''),'''''''') NOT IN(''''major-00'''',''''major-01'''',''''major-02'''',''''major-03'''',''''major-04'''',''''major-05'''',''''major-06'''',''''major-07'''',''''major-08'''',''''major-09'''',''''major-10'''',''''major-11'''',''''major-12'''',''''major-13'''',''''major-14'''',''''major-15'''',''''major-16'''',''''major-17'''',''''major-18'''',''''major-19'''',''''major-20'''',''''major-21'''',''''wands-ace'''',''''wands-02'''',''''wands-03'''',''''wands-04'''',''''wands-05'''',''''wands-06'''',''''wands-07'''',''''wands-08'''',''''wands-09'''',''''wands-10'''',''''wands-page'''',''''wands-knight'''',''''wands-queen'''',''''wands-king'''',''''cups-ace'''',''''cups-02'''',''''cups-03'''',''''cups-04'''',''''cups-05'''',''''cups-06'''',''''cups-07'''',''''cups-08'''',''''cups-09'''',''''cups-10'''',''''cups-page'''',''''cups-knight'''',''''cups-queen'''',''''cups-king'''',''''swords-ace'''',''''swords-02'''',''''swords-03'''',''''swords-04'''',''''swords-05'''',''''swords-06'''',''''swords-07'''',''''swords-08'''',''''swords-09'''',''''swords-10'''',''''swords-page'''',''''swords-knight'''',''''swords-queen'''',''''swords-king'''',''''pentacles-ace'''',''''pentacles-02'''',''''pentacles-03'''',''''pentacles-04'''',''''pentacles-05'''',''''pentacles-06'''',''''pentacles-07'''',''''pentacles-08'''',''''pentacles-09'''',''''pentacles-10'''',''''pentacles-page'''',''''pentacles-knight'''',''''pentacles-queen'''',''''pentacles-king'''') OR json_type(d.value,''''$.reversed'''') NOT IN(''''true'''',''''false'''') OR json_type(d.value,''''$.reversed'''') IS NULL
 OR coalesce(json_extract(d.value,''''$.position_id''''),'''''''')<>(SELECT json_extract(positions_json,''''$[''''||d.key||'''']'''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].card_id''''),'''''''')<>json_extract(d.value,''''$.card_id'''')
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].position_id''''),'''''''')<>json_extract(d.value,''''$.position_id'''')
 OR json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].reversed'''') IS NOT json_extract(d.value,''''$.reversed'''')) THEN RAISE(ABORT,''''Forged Tarot draw'''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''false'''') OR
 (json_type(NEW.snapshot_json,''''$.question'''')=''''text'''' AND length(trim(json_extract(NEW.snapshot_json,''''$.question''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''true'''')
 ),0) OR json_type(NEW.snapshot_json,''''$.question'''') IS NULL OR json_type(NEW.snapshot_json,''''$.question_consent'''') IS NULL THEN RAISE(ABORT,''''Question consent missing'''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' THEN json_extract(NEW.snapshot_json,''''$.interpretation.text'''') ELSE ''''Вопрос: ''''||json_extract(NEW.snapshot_json,''''$.question'''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''$.interpretation.text'''') END THEN RAISE(ABORT,''''Tarot text mismatch'''') END;
END''),(''astra_tarot25_offer_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''cancelled'''' OR OLD.status<>''''open'''' BEGIN SELECT RAISE(ABORT,''''Tarot offer immutable'''');END''),(''astra_tarot25_offers29'',''table'',''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''*[^a-f0-9]*''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''general'''',''''relations'''',''''work'''',''''choice'''',''''resources'''',''''self'''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''open'''' CHECK(status IN(''''open'''',''''cancelled'''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''),(''astra_tarot25_price_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_price_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''tarot25-prices-proposal-v1'''' OR NOT((NEW.spread_id=''''basic-3'''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["situation","obstacle","advice"]'''') OR (NEW.spread_id=''''relations-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''relations'''' AND NEW.positions_json=''''["self","between","care"]'''') OR (NEW.spread_id=''''work-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''work'''' AND NEW.positions_json=''''["task","means","practice"]'''') OR (NEW.spread_id=''''choice-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''choice'''' AND NEW.positions_json=''''["criterion","tension","test"]'''') OR (NEW.spread_id=''''depth-5'''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["resource","barrier","tendency","step","integration"]'''') OR (NEW.spread_id=''''depth-7'''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["core","roots","inner","outer","obstacle","support","direction"]'''') OR (NEW.spread_id=''''celtic-10'''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''')) THEN RAISE(ABORT,''''Unsupported Tarot price'''') END;
END''),(''astra_tarot25_price_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_prices29'',''table'',''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''),(''astra_tarot25_purchase_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase paid Tarot with profile'''');END''),(''astra_tarot25_purchase_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||NEW.offer_id) THEN RAISE(ABORT,''''Tarot debit already recorded'''') END;
 SELECT CASE WHEN NEW.delivery<>''''pending'''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''open'''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''Tarot purchase authority/funds/gate mismatch'''') END;
END''),(''astra_tarot25_purchase_post29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''tarot25:''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''tarot:v25'''');
END''),(''astra_tarot25_purchase_update29'',''trigger'',''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''Paid Tarot snapshot immutable'''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''sent'''',''''rejected'''') AND NEW.delivery=''''sending'''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''sending'''' AND NEW.delivery IN(''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''rejected'''') AND NEW.delivery=''''cancelled'''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''Invalid Tarot delivery transition'''') END;
END''),(''astra_tarot25_purchases29'',''table'',''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN(''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''),(''astra_tarot25_runtime29'',''table'',''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot25-policy-v1'''' CHECK(version=''''tarot25-policy-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''tarot25-prices-proposal-v1'''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''),(''astra_tarot25_runtime_delete29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''Tarot runtime required'''');END''),(''astra_tarot25_runtime_guard29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''Tarot migration must finish before enable'''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Invalid Tarot runtime transition'''') END;
END''),(''astra_tarot25_runtime_insert29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''),(''astra_tarot25_runtime_revision29'',''trigger'',''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''),(''astra_tarot30_binding_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_binding_delete BEFORE DELETE ON astra_tarot30_bindings WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase draft binding with profile'''');END''),(''astra_tarot30_binding_guard'',''trigger'',''CREATE TRIGGER astra_tarot30_binding_guard BEFORE INSERT ON astra_tarot30_bindings BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day AND subject<>NEW.subject) THEN RAISE(ABORT,''''DRAFT_SUBJECT_MISMATCH'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot30_policy r ON r.singleton=1 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.write_enabled=1) THEN RAISE(ABORT,''''DRAFT_BINDING_AUTHORITY'''') END;
END''),(''astra_tarot30_binding_seed'',''trigger'',''CREATE TRIGGER astra_tarot30_binding_seed AFTER INSERT ON astra_tarot30_bindings BEGIN
 INSERT INTO astra_tarot30_quota(day,subject,used)SELECT NEW.day,NEW.subject,max(coalesce((SELECT used FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject),0),count(*)) FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND original=1 AND created_at>=unixepoch(NEW.day||''''T00:00:00'''')-10800 AND created_at<unixepoch(NEW.day||''''T00:00:00'''')+75600 ON CONFLICT(day,subject)DO UPDATE SET used=max(used,excluded.used);
END''),(''astra_tarot30_binding_update'',''trigger'',''CREATE TRIGGER astra_tarot30_binding_update BEFORE UPDATE ON astra_tarot30_bindings BEGIN SELECT RAISE(ABORT,''''Draft binding immutable'''');END''),(''astra_tarot30_bindings'',''table'',''CREATE TABLE astra_tarot30_bindings(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,day TEXT NOT NULL REFERENCES astra_tarot30_days(day),subject TEXT NOT NULL CHECK(length(subject)=64 AND subject NOT GLOB ''''*[^a-f0-9]*''''),PRIMARY KEY(telegram_id,generation,day))''),(''astra_tarot30_claim_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_claim_delete BEFORE DELETE ON astra_tarot30_cleanup_claims WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) BEGIN SELECT RAISE(ABORT,''''Cleanup claim requires atomic erase'''');END''),(''astra_tarot30_claim_update'',''trigger'',''CREATE TRIGGER astra_tarot30_claim_update BEFORE UPDATE ON astra_tarot30_cleanup_claims BEGIN SELECT RAISE(ABORT,''''Cleanup claim immutable'''');END''),(''astra_tarot30_cleanup_claim'',''trigger'',''CREATE TRIGGER astra_tarot30_cleanup_claim BEFORE INSERT ON astra_tarot30_cleanup_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot25_offers29 o ON o.offer_id=NEW.offer_id JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE r.token=NEW.token AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.created_at=NEW.created_at AND o.expires_at=NEW.expires_at AND o.status=NEW.status AND o.expires_at+s.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||o.offer_id) AND(SELECT count(*) FROM astra_tarot30_cleanup_claims WHERE token=r.token)<r.batch_limit) THEN RAISE(ABORT,''''DRAFT_CLEANUP_CLAIM_REFUSED'''') END;
END''),(''astra_tarot30_cleanup_claims'',''table'',''CREATE TABLE astra_tarot30_cleanup_claims(offer_id TEXT PRIMARY KEY NOT NULL,token TEXT NOT NULL REFERENCES astra_tarot30_cleanup_runs(token),telegram_id INTEGER NOT NULL,generation TEXT NOT NULL,created_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,status TEXT NOT NULL)''),(''astra_tarot30_cleanup_runs'',''table'',''CREATE TABLE astra_tarot30_cleanup_runs(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''''*[^a-f0-9]*''''),revision INTEGER NOT NULL,retention_seconds INTEGER NOT NULL,batch_limit INTEGER NOT NULL CHECK(typeof(batch_limit)=''''integer'''' AND batch_limit BETWEEN 1 AND 20),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted_count INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted_count)=''''integer'''' AND deleted_count BETWEEN 0 AND 20),payload_bytes INTEGER NOT NULL DEFAULT 0 CHECK(typeof(payload_bytes)=''''integer'''' AND payload_bytes>=0),quota_deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(quota_deleted)=''''integer'''' AND quota_deleted BETWEEN 0 AND 20))''),(''astra_tarot30_day_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_day_delete BEFORE DELETE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''Draft day proof immutable'''');END''),(''astra_tarot30_day_insert'',''trigger'',''CREATE TRIGGER astra_tarot30_day_insert BEFORE INSERT ON astra_tarot30_days BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day AND key_fingerprint<>NEW.key_fingerprint) THEN RAISE(ABORT,''''DRAFT_KEY_CHANGED_TODAY'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') THEN RAISE(ABORT,''''DRAFT_CLOCK_MISMATCH'''') END;
END''),(''astra_tarot30_day_update'',''trigger'',''CREATE TRIGGER astra_tarot30_day_update BEFORE UPDATE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''Draft day key immutable'''');END''),(''astra_tarot30_days'',''table'',''CREATE TABLE astra_tarot30_days(day TEXT PRIMARY KEY NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS day),key_fingerprint TEXT NOT NULL CHECK(length(key_fingerprint)=64 AND key_fingerprint NOT GLOB ''''*[^a-f0-9]*''''))''),(''astra_tarot30_erase'',''trigger'',''CREATE TRIGGER astra_tarot30_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot30_requests WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot30_bindings WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot30_gate'',''table'',''CREATE TABLE astra_tarot30_gate(ok INTEGER NOT NULL CHECK(ok=1))''),(''astra_tarot30_offer_admission'',''trigger'',''CREATE TRIGGER astra_tarot30_offer_admission BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR(telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=1 AND migration_done=1 AND write_enabled=1) THEN RAISE(ABORT,''''DRAFT_STORAGE_DISABLED'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN RAISE(ABORT,''''DRAFT_REQUEST_SEEN'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 o WHERE o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.policy_revision=NEW.policy_revision AND o.price_version=NEW.price_version AND o.status=''''open'''' AND o.expires_at>unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''''DRAFT_REUSE_WINNER'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_tarot30_quota q ON q.day=b.day AND q.subject=b.subject JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.telegram_id=NEW.telegram_id AND b.generation=NEW.generation AND p.generation=b.generation AND b.day=date(unixepoch(),''''unixepoch'''',''''+3 hours'''') AND q.used<(SELECT daily_limit FROM astra_tarot30_policy)) THEN RAISE(ABORT,''''DRAFT_DAILY_LIMIT'''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''$.question'''') IS NOT ''''null'''' OR json_type(NEW.snapshot_json,''''$.question_consent'''') IS NOT ''''false'''' THEN RAISE(ABORT,''''DRAFT_QUESTIONS_DISABLED'''') END;
 SELECT CASE WHEN (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+2*(length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''''DRAFT_STORAGE_SOFT_CAP'''') END;
END''),(''astra_tarot30_offer_erased'',''trigger'',''CREATE TRIGGER astra_tarot30_offer_erased AFTER DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 UPDATE astra_tarot30_cleanup_runs SET deleted_count=deleted_count+1,payload_bytes=payload_bytes+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)) WHERE token=(SELECT token FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id);
 DELETE FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id;
END''),(''astra_tarot30_offer_post'',''trigger'',''CREATE TRIGGER astra_tarot30_offer_post AFTER INSERT ON astra_tarot25_offers29 BEGIN
 UPDATE astra_tarot30_quota SET used=used+1 WHERE day=date(unixepoch(),''''unixepoch'''',''''+3 hours'''') AND subject=(SELECT subject FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=date(unixepoch(),''''unixepoch'''',''''+3 hours''''));
 INSERT INTO astra_tarot30_requests VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme,NEW.created_at,1);
END''),(''astra_tarot30_policy'',''table'',''CREATE TABLE astra_tarot30_policy(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot30-local-proposal-v1'''' CHECK(version=''''tarot30-local-proposal-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),write_enabled INTEGER NOT NULL DEFAULT 0 CHECK(write_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),
 retention_seconds INTEGER NOT NULL DEFAULT 86400 CHECK(typeof(retention_seconds)=''''integer'''' AND retention_seconds BETWEEN 3600 AND 2592000),daily_limit INTEGER NOT NULL DEFAULT 3 CHECK(typeof(daily_limit)=''''integer'''' AND daily_limit BETWEEN 1 AND 10000),
 batch_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(batch_limit)=''''integer'''' AND batch_limit BETWEEN 1 AND 20),soft_cap_bytes INTEGER NOT NULL DEFAULT 350000000 CHECK(typeof(soft_cap_bytes)=''''integer'''' AND soft_cap_bytes BETWEEN 1048576 AND 450000000),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''''integer'''' AND revision>=0)
)''),(''astra_tarot30_policy_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_policy_delete BEFORE DELETE ON astra_tarot30_policy BEGIN SELECT RAISE(ABORT,''''Retention policy required'''');END''),(''astra_tarot30_policy_insert'',''trigger'',''CREATE TRIGGER astra_tarot30_policy_insert BEFORE INSERT ON astra_tarot30_policy WHEN EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 5 mismatch'') END;
END'),('astra_tarot30_complete_part_06','trigger','CREATE TRIGGER astra_tarot30_complete_part_06 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''astra_tarot30_policy_update'',''trigger'',''CREATE TRIGGER astra_tarot30_policy_update BEFORE UPDATE ON astra_tarot30_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR (OLD.migration_done=1 AND NEW.migration_done<>1) OR NEW.revision<OLD.revision OR ((NEW.write_enabled=1 OR NEW.cleanup_enabled=1) AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Invalid retention policy transition'''') END;
 SELECT CASE WHEN (NEW.retention_seconds<>OLD.retention_seconds OR NEW.daily_limit<>OLD.daily_limit OR NEW.batch_limit<>OLD.batch_limit OR NEW.soft_cap_bytes<>OLD.soft_cap_bytes) AND (OLD.write_enabled=1 OR OLD.cleanup_enabled=1 OR NEW.write_enabled=1 OR NEW.cleanup_enabled=1 OR NEW.revision<>OLD.revision+1) THEN RAISE(ABORT,''''Close storage gates and revise policy before changes'''') END;
END''),(''astra_tarot30_quota'',''table'',''CREATE TABLE astra_tarot30_quota(day TEXT NOT NULL,subject TEXT NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''''integer'''' AND used>=0),PRIMARY KEY(day,subject))''),(''astra_tarot30_quota_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_quota_delete BEFORE DELETE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN OLD.day>=date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND r.deleted_count+r.quota_deleted<r.batch_limit) THEN RAISE(ABORT,''''Draft quota cleanup not authorized'''') END;
END''),(''astra_tarot30_quota_erased'',''trigger'',''CREATE TRIGGER astra_tarot30_quota_erased AFTER DELETE ON astra_tarot30_quota BEGIN
 UPDATE astra_tarot30_cleanup_runs SET quota_deleted=quota_deleted+1 WHERE finished_at=0 AND started_at=unixepoch();
END''),(''astra_tarot30_quota_insert'',''trigger'',''CREATE TRIGGER astra_tarot30_quota_insert BEFORE INSERT ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject AND used>NEW.used) THEN RAISE(ABORT,''''Draft quota cannot reset'''') END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.day=NEW.day AND b.subject=NEW.subject AND p.generation=b.generation) THEN RAISE(ABORT,''''DRAFT_QUOTA_AUTHORITY'''') END;
END''),(''astra_tarot30_quota_update'',''trigger'',''CREATE TRIGGER astra_tarot30_quota_update BEFORE UPDATE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN NEW.day<>OLD.day OR NEW.subject<>OLD.subject OR NEW.used<OLD.used OR NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') THEN RAISE(ABORT,''''Draft quota cannot reset'''') END;
END''),(''astra_tarot30_request_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_request_delete BEFORE DELETE ON astra_tarot30_requests WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase draft request proofs with profile'''');END''),(''astra_tarot30_request_guard'',''trigger'',''CREATE TRIGGER astra_tarot30_request_guard BEFORE INSERT ON astra_tarot30_requests WHEN(SELECT migration_done FROM astra_tarot30_policy)=1 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND request_key=NEW.request_key AND update_id=NEW.update_id AND offer_id=NEW.offer_id AND spread_id=NEW.spread_id AND theme=NEW.theme) THEN RAISE(IGNORE) ELSE RAISE(ABORT,''''DRAFT_REQUEST_SEEN'''') END END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.status=''''open'''' AND o.expires_at>unixepoch() AND o.policy_revision=(SELECT revision FROM astra_tarot25_runtime29 WHERE singleton=1) AND o.price_version=(SELECT price_version FROM astra_tarot25_runtime29 WHERE singleton=1) AND NEW.created_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE migration_done=1 AND write_enabled=1) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''''DRAFT_REQUEST_AUTHORITY'''') END;
 SELECT CASE WHEN NEW.original=1 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id AND request_key=NEW.request_key AND update_id=NEW.update_id) THEN RAISE(ABORT,''''DRAFT_REQUEST_ORIGINAL'''') END;
 SELECT CASE WHEN (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+8192>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''''DRAFT_STORAGE_SOFT_CAP'''') END;
END''),(''astra_tarot30_request_update'',''trigger'',''CREATE TRIGGER astra_tarot30_request_update BEFORE UPDATE ON astra_tarot30_requests BEGIN SELECT RAISE(ABORT,''''Draft request proof immutable'''');END''),(''astra_tarot30_requests'',''table'',''CREATE TABLE astra_tarot30_requests(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),offer_id TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,created_at INTEGER NOT NULL,original INTEGER NOT NULL CHECK(original IN(0,1)),PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))''),(''astra_tarot30_run_delete'',''trigger'',''CREATE TRIGGER astra_tarot30_run_delete BEFORE DELETE ON astra_tarot30_cleanup_runs BEGIN SELECT RAISE(ABORT,''''Cleanup aggregate proof immutable'''');END''),(''astra_tarot30_run_execute'',''trigger'',''CREATE TRIGGER astra_tarot30_run_execute AFTER INSERT ON astra_tarot30_cleanup_runs BEGIN
 INSERT INTO astra_tarot30_cleanup_claims SELECT o.offer_id,NEW.token,o.telegram_id,o.generation,o.created_at,o.expires_at,o.status FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=o.generation WHERE o.expires_at<=unixepoch()-NEW.retention_seconds AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||o.offer_id) ORDER BY o.expires_at,o.offer_id LIMIT NEW.batch_limit;
 DELETE FROM astra_tarot25_offers29 WHERE offer_id IN(SELECT offer_id FROM astra_tarot30_cleanup_claims WHERE token=NEW.token);
 DELETE FROM astra_tarot30_quota WHERE(day,subject)IN(SELECT day,subject FROM astra_tarot30_quota WHERE day<date(unixepoch(),''''unixepoch'''',''''+3 hours'''') ORDER BY day,subject LIMIT(SELECT batch_limit-deleted_count FROM astra_tarot30_cleanup_runs WHERE token=NEW.token));
 UPDATE astra_tarot30_cleanup_runs SET finished_at=unixepoch() WHERE token=NEW.token;
END''),(''astra_tarot30_run_insert'',''trigger'',''CREATE TRIGGER astra_tarot30_run_insert BEFORE INSERT ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token AND(revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds OR batch_limit<>NEW.batch_limit)) THEN RAISE(ABORT,''''DRAFT_CLEANUP_TOKEN_MISMATCH'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.finished_at<>0 OR NEW.deleted_count<>0 OR NEW.payload_bytes<>0 OR NEW.quota_deleted<>0 OR NEW.started_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=1 AND migration_done=1 AND cleanup_enabled=1 AND revision=NEW.revision AND retention_seconds=NEW.retention_seconds AND NEW.batch_limit<=batch_limit) THEN RAISE(ABORT,''''DRAFT_CLEANUP_DISABLED_OR_MISMATCH'''') END;
END''),(''astra_tarot30_run_update'',''trigger'',''CREATE TRIGGER astra_tarot30_run_update BEFORE UPDATE ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.batch_limit<>OLD.batch_limit OR NEW.started_at<>OLD.started_at OR NEW.deleted_count<OLD.deleted_count OR NEW.payload_bytes<OLD.payload_bytes OR NEW.quota_deleted<OLD.quota_deleted OR NEW.deleted_count+NEW.quota_deleted>NEW.batch_limit OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch()) THEN RAISE(ABORT,''''Cleanup run immutable or invalid'''') END;
END''),(''astra_tarot_erase26'',''trigger'',''CREATE TRIGGER astra_tarot_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot_purchases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot_offers26 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot_guard26'',''trigger'',''CREATE TRIGGER astra_tarot_guard26 BEFORE INSERT ON astra_tarot_purchases26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot_offers26 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=p.generation AND o.price=NEW.price AND u.balance>=NEW.price) THEN RAISE(IGNORE) END;
END''),(''astra_tarot_immutable26'',''trigger'',''CREATE TRIGGER astra_tarot_immutable26 BEFORE UPDATE ON astra_tarot_purchases26 WHEN NEW.offer_id<>OLD.offer_id OR NEW.telegram_id<>OLD.telegram_id OR NEW.price<>OLD.price OR NEW.result<>OLD.result OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Paid Tarot immutable''''); END''),(''astra_tarot_offers26'',''table'',''CREATE TABLE astra_tarot_offers26 (
 offer_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,
 price INTEGER NOT NULL DEFAULT 5 CHECK(price=5),created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,UNIQUE(telegram_id,generation,request_key)
)''),(''astra_tarot_post26'',''trigger'',''CREATE TRIGGER astra_tarot_post26 AFTER INSERT ON astra_tarot_purchases26 BEGIN
 UPDATE astra_users SET balance=balance-5 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''tarot26:''''||NEW.offer_id,NEW.telegram_id,-5,''''tarot:v2'''');
END''),(''astra_tarot_purchases26'',''table'',''CREATE TABLE astra_tarot_purchases26 (
 offer_id TEXT PRIMARY KEY REFERENCES astra_tarot_offers26(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 price INTEGER NOT NULL CHECK(price=5),result TEXT NOT NULL CHECK(length(trim(result))>0),delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN(''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''')),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_tarot_requests'',''table'',''CREATE TABLE astra_tarot_requests (
  request_key TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  operation_id TEXT NOT NULL
)''),(''astra_update_jobs'',''table'',''CREATE TABLE astra_update_jobs (
  update_id INTEGER PRIMARY KEY,
  telegram_id INTEGER,
  status TEXT NOT NULL DEFAULT ''''working'''' CHECK(status IN (''''working'''',''''done'''')),
  lease TEXT NOT NULL,
  lease_until INTEGER NOT NULL,
  notification_target INTEGER,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_user_policy'',''table'',''CREATE TABLE astra_user_policy (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''legacy'''',''''v2'''')), registered_day TEXT NOT NULL
)''),(''astra_users'',''table'',''CREATE TABLE astra_users (
  telegram_id INTEGER PRIMARY KEY,
  zodiac TEXT,
  balance INTEGER NOT NULL DEFAULT 2 CHECK (balance >= 0),
  referrer_id INTEGER,
  referral_rewarded INTEGER NOT NULL DEFAULT 0,
  channel_rewarded INTEGER NOT NULL DEFAULT 0,
  notifications_enabled INTEGER NOT NULL DEFAULT 1,
  last_gift_day TEXT,
  last_broadcast_day TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_wallet_ledger'',''table'',''CREATE TABLE astra_wallet_ledger (
  idempotency_key TEXT PRIMARY KEY,
  operation_id TEXT UNIQUE REFERENCES astra_operations(operation_id) ON DELETE CASCADE,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  delta INTEGER NOT NULL,
  reason TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''idx_astra_broadcast'',''index'',''CREATE INDEX idx_astra_broadcast
  ON astra_users (notifications_enabled, last_broadcast_day, telegram_id)''),(''idx_astra_jobs_owner'',''index'',''CREATE INDEX idx_astra_jobs_owner ON astra_update_jobs(telegram_id)''),(''idx_astra_ledger_history'',''index'',''CREATE INDEX idx_astra_ledger_history
 ON astra_wallet_ledger(telegram_id,created_at DESC,idempotency_key DESC)''),(''idx_astra_ledger_owner'',''index'',''CREATE INDEX idx_astra_ledger_owner ON astra_wallet_ledger(telegram_id)''),(''idx_astra_ops_owner'',''index'',''CREATE INDEX idx_astra_ops_owner ON astra_operations(telegram_id, reason, delivery)''),(''idx_astra_tarot_requests_owner'',''index'',''CREATE INDEX idx_astra_tarot_requests_owner ON astra_tarot_requests(telegram_id)''),(''idx_bonus_awards26_owner'',''index'',''CREATE INDEX idx_bonus_awards26_owner ON astra_bonus_awards26(telegram_id,kind,day)''),(''idx_bonus_fences26_expiry'',''index'',''CREATE INDEX idx_bonus_fences26_expiry ON astra_bonus_fences26(expires_at)''),(''idx_broadcast_jobs_day03'',''index'',''CREATE INDEX idx_broadcast_jobs_day03 ON astra_broadcast_jobs(day,telegram_id)''),(''idx_broadcast_outbox03_due'',''index'',''CREATE INDEX idx_broadcast_outbox03_due ON astra_broadcast_outbox03(day,state,not_before,telegram_id)''),(''idx_consent28_active'',''index'',''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''),(''idx_consent28_pending'',''index'',''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL''),(''idx_forecast_daily_day'',''index'',''CREATE INDEX idx_forecast_daily_day ON astra_forecast_daily(day)''),(''idx_forecast_unlocks_day'',''index'',''CREATE INDEX idx_forecast_unlocks_day ON astra_forecast_unlocks(day)''),(''idx_payment_orders26_owner'',''index'',''CREATE INDEX idx_payment_orders26_owner ON astra_payment_orders26(payer_id,created_at DESC,order_id DESC)''),(''idx_payment_orders_owner'',''index'',''CREATE INDEX idx_payment_orders_owner ON astra_payment_orders(payer_id,created_at DESC,order_id DESC)''),(''idx_policy_events_owner'',''index'',''CREATE INDEX idx_policy_events_owner ON astra_policy_events(telegram_id,processed,day,update_id)''),(''idx_reward_claims_owner'',''index'',''CREATE INDEX idx_reward_claims_owner ON astra_reward_claims(telegram_id,kind,day)''),(''idx_tarot25_offers29_owner'',''index'',''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''),(''idx_tarot25_purchases29_owner'',''index'',''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)''),(''idx_tarot30_cleanup'',''index'',''CREATE INDEX idx_tarot30_cleanup ON astra_tarot25_offers29(expires_at,offer_id)''),(''idx_tarot30_requests_day'',''index'',''CREATE INDEX idx_tarot30_requests_day ON astra_tarot30_requests(telegram_id,generation,created_at,original)''),(''idx_tarot30_requests_offer'',''index'',''CREATE INDEX idx_tarot30_requests_offer ON astra_tarot30_requests(offer_id)''),(''idx_tarot30_reuse'',''index'',''CREATE INDEX idx_tarot30_reuse ON astra_tarot25_offers29(telegram_id,generation,spread_id,theme,status,expires_at)''),(''idx_tarot_purchases26_owner'',''index'',''CREATE INDEX idx_tarot_purchases26_owner ON astra_tarot_purchases26(telegram_id,created_at,offer_id)''),(''astra_tarot30_complete'',''trigger'',''CREATE TRIGGER astra_tarot30_complete BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN NEW.write_enabled<>0 OR NEW.cleanup_enabled<>0 OR (SELECT count(*) FROM sqlite_master WHERE type=''''trigger'''' AND name IN(''''astra_tarot30_complete_part_00'''',''''astra_tarot30_complete_part_01'''',''''astra_tarot30_complete_part_02'''',''''astra_tarot30_complete_part_03'''',''''astra_tarot30_complete_part_04'''',''''astra_tarot30_complete_part_05'''',''''astra_tarot30_complete_part_06''''))<>7 THEN RAISE(ABORT,''''Retention30 full completion checks and OFF gates required'''') END;
END'')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Retention30 exact schema group 6 mismatch'') END;
END'),('astra_tarot30_day_delete','trigger','CREATE TRIGGER astra_tarot30_day_delete BEFORE DELETE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''Draft day proof immutable'');END'),('astra_tarot30_day_insert','trigger','CREATE TRIGGER astra_tarot30_day_insert BEFORE INSERT ON astra_tarot30_days BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day AND key_fingerprint<>NEW.key_fingerprint) THEN RAISE(ABORT,''DRAFT_KEY_CHANGED_TODAY'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''unixepoch'',''+3 hours'') THEN RAISE(ABORT,''DRAFT_CLOCK_MISMATCH'') END;
END'),('astra_tarot30_day_update','trigger','CREATE TRIGGER astra_tarot30_day_update BEFORE UPDATE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''Draft day key immutable'');END'),('astra_tarot30_days','table','CREATE TABLE astra_tarot30_days(day TEXT PRIMARY KEY NOT NULL CHECK(length(day)=10 AND date(day,''+0 days'') IS day),key_fingerprint TEXT NOT NULL CHECK(length(key_fingerprint)=64 AND key_fingerprint NOT GLOB ''*[^a-f0-9]*''))'),('astra_tarot30_erase','trigger','CREATE TRIGGER astra_tarot30_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot30_requests WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot30_bindings WHERE telegram_id=OLD.telegram_id;
END'),('astra_tarot30_gate','table','CREATE TABLE astra_tarot30_gate(ok INTEGER NOT NULL CHECK(ok=1))'),('astra_tarot30_offer_admission','trigger','CREATE TRIGGER astra_tarot30_offer_admission BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id)THEN RAISE(IGNORE)END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE i.offer_id=NEW.offer_id AND i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND i.request_key=NEW.request_key AND i.update_id=NEW.update_id AND i.spread_id=NEW.spread_id AND i.theme=NEW.theme AND i.price=NEW.price AND i.policy_revision=NEW.policy_revision AND i.state=''sealing'' AND i.lease_until>unixepoch() AND i.expires_at>unixepoch() AND p.enabled=1 AND p.revision=i.intent_revision AND s.write_enabled=1 AND json_extract(NEW.snapshot_json,''$.created_at'')=strftime(''%Y-%m-%dT%H:%M:%fZ'',i.created_at,''unixepoch'') AND json_extract(NEW.snapshot_json,''$.question'') IS(SELECT text FROM astra_tarot31_questions WHERE offer_id=i.offer_id))THEN RAISE(ABORT,''INTENT_SEAL_AUTHORITY'')END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''$.question'')=''text'' AND NOT EXISTS(SELECT 1 FROM astra_tarot31_questions q WHERE q.offer_id=NEW.offer_id AND q.text=json_extract(NEW.snapshot_json,''$.question'') AND q.policy_version=json_extract(NEW.snapshot_json,''$.question_proof.policy_version'') AND q.consented_at=json_extract(NEW.snapshot_json,''$.question_proof.consented_at'') AND q.consent_update=json_extract(NEW.snapshot_json,''$.question_proof.consent_update'') AND q.consent_message=json_extract(NEW.snapshot_json,''$.question_proof.consent_message''))THEN RAISE(ABORT,''QUESTION_PROOF_MISMATCH'')END;
 SELECT CASE WHEN NEW.engine_version<>''tarot25-v2'' OR json_extract(NEW.snapshot_json,''$.text_version'') IS NOT ''rws78-interpretation-v2'' THEN RAISE(ABORT,''INTENT_TEXT_VERSION'')END;
 SELECT CASE WHEN(coalesce((SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1''),9223372036854775807))+2*(length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;
END'),('astra_tarot30_offer_erased','trigger','CREATE TRIGGER astra_tarot30_offer_erased AFTER DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 UPDATE astra_tarot30_cleanup_runs SET deleted_count=deleted_count+1,payload_bytes=payload_bytes+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)) WHERE token=(SELECT token FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id);
 DELETE FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id;
END'),('astra_tarot30_offer_post','trigger','CREATE TRIGGER astra_tarot30_offer_post AFTER INSERT ON astra_tarot25_offers29 BEGIN
 INSERT INTO astra_tarot30_requests VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme,NEW.created_at,1);
 UPDATE astra_tarot31_intents SET state=''sealed'',lease=NULL,lease_until=0 WHERE offer_id=NEW.offer_id;
END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/6' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot30_policy','table','CREATE TABLE astra_tarot30_policy(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''tarot30-local-proposal-v1'' CHECK(version=''tarot30-local-proposal-v1''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),write_enabled INTEGER NOT NULL DEFAULT 0 CHECK(write_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),
 retention_seconds INTEGER NOT NULL DEFAULT 86400 CHECK(typeof(retention_seconds)=''integer'' AND retention_seconds BETWEEN 3600 AND 2592000),daily_limit INTEGER NOT NULL DEFAULT 3 CHECK(typeof(daily_limit)=''integer'' AND daily_limit BETWEEN 1 AND 10000),
 batch_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(batch_limit)=''integer'' AND batch_limit BETWEEN 1 AND 20),soft_cap_bytes INTEGER NOT NULL DEFAULT 350000000 CHECK(typeof(soft_cap_bytes)=''integer'' AND soft_cap_bytes BETWEEN 1048576 AND 450000000),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''integer'' AND revision>=0)
)'),('astra_tarot30_policy_delete','trigger','CREATE TRIGGER astra_tarot30_policy_delete BEFORE DELETE ON astra_tarot30_policy BEGIN SELECT RAISE(ABORT,''Retention policy required'');END'),('astra_tarot30_policy_insert','trigger','CREATE TRIGGER astra_tarot30_policy_insert BEFORE INSERT ON astra_tarot30_policy WHEN EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END'),('astra_tarot30_policy_update','trigger','CREATE TRIGGER astra_tarot30_policy_update BEFORE UPDATE ON astra_tarot30_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR (OLD.migration_done=1 AND NEW.migration_done<>1) OR NEW.revision<OLD.revision OR ((NEW.write_enabled=1 OR NEW.cleanup_enabled=1) AND NEW.migration_done<>1) THEN RAISE(ABORT,''Invalid retention policy transition'') END;
 SELECT CASE WHEN (NEW.retention_seconds<>OLD.retention_seconds OR NEW.daily_limit<>OLD.daily_limit OR NEW.batch_limit<>OLD.batch_limit OR NEW.soft_cap_bytes<>OLD.soft_cap_bytes) AND (OLD.write_enabled=1 OR OLD.cleanup_enabled=1 OR NEW.write_enabled=1 OR NEW.cleanup_enabled=1 OR NEW.revision<>OLD.revision+1) THEN RAISE(ABORT,''Close storage gates and revise policy before changes'') END;
END'),('astra_tarot30_quota','table','CREATE TABLE astra_tarot30_quota(day TEXT NOT NULL,subject TEXT NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''integer'' AND used>=0),PRIMARY KEY(day,subject))'),('astra_tarot30_quota_delete','trigger','CREATE TRIGGER astra_tarot30_quota_delete BEFORE DELETE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN OLD.day>=date(unixepoch(),''unixepoch'',''+3 hours'') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND r.deleted_count+r.quota_deleted<r.batch_limit) THEN RAISE(ABORT,''Draft quota cleanup not authorized'') END;
END'),('astra_tarot30_quota_erased','trigger','CREATE TRIGGER astra_tarot30_quota_erased AFTER DELETE ON astra_tarot30_quota BEGIN
 UPDATE astra_tarot30_cleanup_runs SET quota_deleted=quota_deleted+1 WHERE finished_at=0 AND started_at=unixepoch();
END'),('astra_tarot30_quota_insert','trigger','CREATE TRIGGER astra_tarot30_quota_insert BEFORE INSERT ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject AND used>NEW.used) THEN RAISE(ABORT,''Draft quota cannot reset'') END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''unixepoch'',''+3 hours'') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.day=NEW.day AND b.subject=NEW.subject AND p.generation=b.generation) THEN RAISE(ABORT,''DRAFT_QUOTA_AUTHORITY'') END;
END'),('astra_tarot30_quota_update','trigger','CREATE TRIGGER astra_tarot30_quota_update BEFORE UPDATE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN NEW.day<>OLD.day OR NEW.subject<>OLD.subject OR NEW.used<OLD.used OR NEW.day<>date(unixepoch(),''unixepoch'',''+3 hours'') THEN RAISE(ABORT,''Draft quota cannot reset'') END;
END'),('astra_tarot30_request_delete','trigger','CREATE TRIGGER astra_tarot30_request_delete BEFORE DELETE ON astra_tarot30_requests WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''Erase draft request proofs with profile'');END'),('astra_tarot30_request_guard','trigger','CREATE TRIGGER astra_tarot30_request_guard BEFORE INSERT ON astra_tarot30_requests WHEN(SELECT migration_done FROM astra_tarot30_policy)=1 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND request_key=NEW.request_key AND update_id=NEW.update_id AND offer_id=NEW.offer_id AND spread_id=NEW.spread_id AND theme=NEW.theme) THEN RAISE(IGNORE) ELSE RAISE(ABORT,''DRAFT_REQUEST_SEEN'') END END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.status=''open'' AND o.expires_at>unixepoch() AND o.policy_revision=(SELECT revision FROM astra_tarot25_runtime29 WHERE singleton=1) AND o.price_version=(SELECT price_version FROM astra_tarot25_runtime29 WHERE singleton=1) AND NEW.created_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE migration_done=1 AND write_enabled=1) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''DRAFT_REQUEST_AUTHORITY'') END;
 SELECT CASE WHEN NEW.original=1 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id AND request_key=NEW.request_key AND update_id=NEW.update_id) THEN RAISE(ABORT,''DRAFT_REQUEST_ORIGINAL'') END;
 SELECT CASE WHEN (coalesce((SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1''),9223372036854775807))+8192>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'') END;
END'),('astra_tarot30_request_update','trigger','CREATE TRIGGER astra_tarot30_request_update BEFORE UPDATE ON astra_tarot30_requests BEGIN SELECT RAISE(ABORT,''Draft request proof immutable'');END'),('astra_tarot30_requests','table','CREATE TABLE astra_tarot30_requests(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),offer_id TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,created_at INTEGER NOT NULL,original INTEGER NOT NULL CHECK(original IN(0,1)),PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))'),('astra_tarot30_run_delete','trigger','CREATE TRIGGER astra_tarot30_run_delete BEFORE DELETE ON astra_tarot30_cleanup_runs BEGIN SELECT RAISE(ABORT,''Cleanup aggregate proof immutable'');END'),('astra_tarot30_run_execute','trigger','CREATE TRIGGER astra_tarot30_run_execute AFTER INSERT ON astra_tarot30_cleanup_runs BEGIN
 INSERT INTO astra_tarot30_cleanup_claims SELECT o.offer_id,NEW.token,o.telegram_id,o.generation,o.created_at,o.expires_at,o.status FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=o.generation WHERE o.expires_at<=unixepoch()-NEW.retention_seconds AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''tarot25:''||o.offer_id) ORDER BY o.expires_at,o.offer_id LIMIT NEW.batch_limit;
 DELETE FROM astra_tarot25_offers29 WHERE offer_id IN(SELECT offer_id FROM astra_tarot30_cleanup_claims WHERE token=NEW.token);
 DELETE FROM astra_tarot30_quota WHERE(day,subject)IN(SELECT day,subject FROM astra_tarot30_quota WHERE day<date(unixepoch(),''unixepoch'',''+3 hours'') ORDER BY day,subject LIMIT(SELECT batch_limit-deleted_count FROM astra_tarot30_cleanup_runs WHERE token=NEW.token));
 UPDATE astra_tarot30_cleanup_runs SET finished_at=unixepoch() WHERE token=NEW.token;
END'),('astra_tarot30_run_insert','trigger','CREATE TRIGGER astra_tarot30_run_insert BEFORE INSERT ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token AND(revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds OR batch_limit<>NEW.batch_limit)) THEN RAISE(ABORT,''DRAFT_CLEANUP_TOKEN_MISMATCH'') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.finished_at<>0 OR NEW.deleted_count<>0 OR NEW.payload_bytes<>0 OR NEW.quota_deleted<>0 OR NEW.started_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=1 AND migration_done=1 AND cleanup_enabled=1 AND revision=NEW.revision AND retention_seconds=NEW.retention_seconds AND NEW.batch_limit<=batch_limit) THEN RAISE(ABORT,''DRAFT_CLEANUP_DISABLED_OR_MISMATCH'') END;
END'),('astra_tarot30_run_update','trigger','CREATE TRIGGER astra_tarot30_run_update BEFORE UPDATE ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.batch_limit<>OLD.batch_limit OR NEW.started_at<>OLD.started_at OR NEW.deleted_count<OLD.deleted_count OR NEW.payload_bytes<OLD.payload_bytes OR NEW.quota_deleted<OLD.quota_deleted OR NEW.deleted_count+NEW.quota_deleted>NEW.batch_limit OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch()) THEN RAISE(ABORT,''Cleanup run immutable or invalid'') END;
END'),('astra_tarot31_burst','table','CREATE TABLE astra_tarot31_burst(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,window INTEGER NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''integer'' AND used>=0),PRIMARY KEY(telegram_id,generation,window))'),('astra_tarot31_burst_delete','trigger','CREATE TRIGGER astra_tarot31_burst_delete BEFORE DELETE ON astra_tarot31_burst WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN
 SELECT CASE WHEN OLD.window>=unixepoch()/60-10 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE finished_at=0 AND started_at=unixepoch() AND deleted<limit_rows)THEN RAISE(ABORT,''BURST_DELETE_AUTHORITY'')END;
END'),('astra_tarot31_burst_erased','trigger','CREATE TRIGGER astra_tarot31_burst_erased AFTER DELETE ON astra_tarot31_burst WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN UPDATE astra_tarot31_gc SET deleted=deleted+1 WHERE finished_at=0 AND started_at=unixepoch();END'),('astra_tarot31_burst_insert','trigger','CREATE TRIGGER astra_tarot31_burst_insert BEFORE INSERT ON astra_tarot31_burst BEGIN
 SELECT CASE WHEN NEW.window<>unixepoch()/60 OR NEW.used<>1 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) WHERE i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND g.generation=i.generation AND i.created_at=unixepoch())THEN RAISE(ABORT,''BURST_AUTHORITY'')END;
END'),('astra_tarot31_burst_update','trigger','CREATE TRIGGER astra_tarot31_burst_update BEFORE UPDATE ON astra_tarot31_burst BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation OR NEW.window<>OLD.window OR NOT(NEW.used=OLD.used+1 AND NEW.window=unixepoch()/60 OR NEW.used=max(OLD.used-1,0) AND EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p JOIN astra_tarot31_intents i USING(offer_id) WHERE p.telegram_id=OLD.telegram_id AND p.generation=OLD.generation AND i.created_at/60=OLD.window AND p.created_at=unixepoch()))THEN RAISE(ABORT,''BURST_TRANSITION'')END;
END'),('astra_tarot31_complete','trigger','CREATE TRIGGER astra_tarot31_complete BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN NEW.enabled+NEW.questions_enabled+NEW.cleanup_enabled<>0 OR(SELECT count(*) FROM sqlite_master WHERE name IN(''astra_tarot31_complete_0'',''astra_tarot31_complete_1'',''astra_tarot31_complete_2'',''astra_tarot31_complete_3'',''astra_tarot31_complete_4'',''astra_tarot31_complete_5'',''astra_tarot31_complete_6'',''astra_tarot31_complete_7'',''astra_tarot31_complete_8'',''astra_tarot31_complete_9'',''astra_tarot31_complete_10'',''astra_tarot31_complete_11'',''astra_tarot31_complete_12'',''astra_tarot31_complete_13'',''astra_tarot31_complete_14'',''astra_tarot31_complete_15'',''astra_tarot31_complete_16'',''astra_tarot31_complete_17'',''astra_tarot31_complete_18'',''astra_tarot31_complete_19'',''astra_tarot31_complete_20''))<>21 THEN RAISE(ABORT,''Tarot31 completion gates'')END;END'),('astra_tarot31_complete_0','trigger','CREATE TRIGGER astra_tarot31_complete_0 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_activity_days'',''table'',1,431,''CREATE TABLE astra_activity_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND day GLOB ''''[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'''' AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 source TEXT NOT NULL CHECK(source IN (''''message'''',''''callback'''')),
 PRIMARY KEY(telegram_id,day)
)''),(''astra_activity_erase'',''trigger'',1,141,''CREATE TRIGGER astra_activity_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_activity_days WHERE telegram_id=OLD.telegram_id;
END''),(''astra_activity_guard'',''trigger'',1,329,''CREATE TRIGGER astra_activity_guard BEFORE INSERT ON astra_activity_days BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND zodiac IN (''''aries'''',''''taurus'''',''''gemini'''',''''cancer'''',''''leo'''',''''virgo'''',''''libra'''',''''scorpio'''',''''sagittarius'''',''''capricorn'''',''''aquarius'''',''''pisces''''))
 THEN RAISE(IGNORE) END;
END''),(''astra_all_orders26'',''view'',1,255,''CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id)''),(''astra_all_receipts26'',''view'',1,121,''CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26''),(''astra_bonus_aliases26'',''table'',1,327,''CREATE TABLE astra_bonus_aliases26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),
 owner_hash TEXT NOT NULL CHECK(length(owner_hash)=64),invitee_hash TEXT NOT NULL CHECK(length(invitee_hash)=64),PRIMARY KEY(telegram_id,key_id)
)''),(''astra_bonus_award_guard26'',''trigger'',1,6274,''CREATE TRIGGER astra_bonus_award_guard26 BEFORE INSERT ON astra_bonus_awards26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND notice_approved=1 AND active_key_id=NEW.key_id AND unsafe_until<=NEW.awarded_at)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 r JOIN astra_users u USING(telegram_id) WHERE r.telegram_id=NEW.telegram_id AND r.generation=NEW.generation AND r.seeded=1)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 s WHERE s.generation=NEW.subject_generation AND s.seeded=1)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE (k.key_id=NEW.key_id OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>NEW.awarded_at)) AND NOT EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=k.key_id)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''channel'''',''''referrer'''',''''invitee'''',''''inviter_channel'''') AND NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind NOT IN(''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_commands26 c JOIN astra_bonus_profiles26 s ON s.telegram_id=c.telegram_id WHERE s.generation=NEW.subject_generation AND ((NEW.kind IN(''''initial'''',''''legacy_initial'''') AND c.kind=''''initial'''') OR (NEW.kind=''''gpt6'''' AND c.kind=''''gpt6'''') OR (NEW.kind IN(''''channel'''',''''legacy_channel'''') AND c.kind=''''channel'''' AND c.verified_channel IS NOT NULL) OR (NEW.kind=''''legacy_daily'''' AND c.kind=''''legacy_daily'''') OR (NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''') AND c.kind=''''referral'''') OR (NEW.kind=''''inviter_channel'''' AND c.kind IN(''''referral'''',''''channel'''')))) THEN RAISE(ABORT,''''Award requires command envelope'''') END;
 SELECT CASE WHEN NEW.award_id<>''''grant26:''''||NEW.generation||'''':''''||NEW.kind||'''':''''||NEW.reference THEN RAISE(ABORT,''''Invalid award key'''') END;
 SELECT CASE WHEN (NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''') AND NEW.subject_generation<>NEW.reference) OR (NEW.kind NOT IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''') AND NEW.subject_generation<>NEW.generation) OR (NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') AND NEW.reference<>NEW.day) OR (NEW.kind NOT IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''',''''inviter_channel'''',''''daily'''',''''legacy_daily'''',''''weekly'''') AND NEW.reference<>''''once'''') THEN RAISE(ABORT,''''Invalid award subject/reference'''') END;
 SELECT CASE WHEN NEW.kind IN(''''initial'''',''''legacy_initial'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE generation=NEW.generation AND mode=CASE NEW.kind WHEN ''''initial'''' THEN ''''new'''' ELSE ''''legacy'''' END) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''gpt6'''' AND EXISTS(SELECT 1 FROM astra_shell_rewards WHERE telegram_id=NEW.telegram_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''channel'''',''''legacy_channel'''') AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac IS NOT NULL AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''legacy_daily'''',''''legacy_channel'''') AND EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR (start_day IS NOT NULL AND NEW.day>=start_day)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''legacy_daily'''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND last_gift_day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Award requires a policy day'''') END;
 SELECT CASE WHEN NEW.kind=''''first3'''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''first3'''')) THEN RAISE(IGNORE) END;
 SELECT CAS''),(''astra_bonus_award_guard26'',''trigger'',4001,6274,''E WHEN NEW.kind=''''weekly'''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''thirty'''' AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)<30 OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''thirty'''')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''referrer'''',''''legacy_referrer'''',''''invitee'''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee_generation=NEW.reference AND c.status=''''pending'''' AND i.zodiac IS NOT NULL AND ((NEW.kind IN(''''referrer'''',''''legacy_referrer'''') AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) OR (NEW.kind=''''invitee'''' AND c.invitee=NEW.telegram_id AND c.mode=''''new''''))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''inviter_channel'''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_awards26 a ON a.generation=c.invitee_generation AND a.kind=''''channel'''' AND a.amount=15 WHERE c.invitee_generation=NEW.reference AND c.status=''''paid'''' AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END WHERE s.generation=NEW.subject_generation AND f.purpose=CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END AND f.reference=CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END AND f.expires_at>NEW.awarded_at) THEN RAISE(IGNORE) END;
END''),(''astra_bonus_award_immutable26'',''trigger'',1,131,''CREATE TRIGGER astra_bonus_award_immutable26 BEFORE UPDATE ON astra_bonus_awards26 BEGIN SELECT RAISE(ABORT,''''Award immutable''''); END''),(''astra_bonus_award_post26'',''trigger'',1,2730,''CREATE TRIGGER astra_bonus_award_post26 AFTER INSERT ON astra_bonus_awards26 BEGIN
 DELETE FROM astra_bonus_fences26 WHERE key_id=NEW.key_id AND purpose=CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END AND reference=CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END AND expires_at<=NEW.awarded_at AND subject_hash IN(SELECT CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id);
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
 SELECT NEW.key_id,CASE WHEN CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END IN(''''inviter_referral'''',''''invitee_welcome'''',''''inviter_channel'''') THEN a.invitee_hash ELSE a.owner_hash END,CASE NEW.kind WHEN ''''legacy_initial'''' THEN ''''initial'''' WHEN ''''legacy_daily'''' THEN ''''daily'''' WHEN ''''legacy_channel'''' THEN ''''channel'''' WHEN ''''legacy_referrer'''' THEN ''''inviter_referral'''' WHEN ''''referrer'''' THEN ''''inviter_referral'''' WHEN ''''invitee'''' THEN ''''invitee_welcome'''' ELSE NEW.kind END,CASE WHEN NEW.kind IN(''''daily'''',''''legacy_daily'''',''''weekly'''') THEN NEW.day ELSE ''''once'''' END,NEW.awarded_at,NEW.awarded_at+2592000 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''''Award fence not committed'''') END;
 UPDATE astra_users SET balance=balance+NEW.amount,channel_rewarded=CASE WHEN NEW.kind IN(''''channel'''',''''legacy_channel'''') THEN 1 ELSE channel_rewarded END,last_gift_day=CASE WHEN NEW.kind=''''legacy_daily'''' THEN NEW.day ELSE last_gift_day END WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(NEW.award_id,NEW.telegram_id,NEW.amount,''''reward:v3:''''||NEW.kind);
 INSERT OR IGNORE INTO astra_shell_rewards(telegram_id,code) SELECT NEW.telegram_id,''''gpt6'''' WHERE NEW.kind=''''gpt6'''';
END''),(''astra_bonus_awards26'',''table'',1,813,''CREATE TABLE astra_bonus_awards26 (
 award_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,
 subject_generation TEXT NOT NULL,kind TEXT NOT NULL,day TEXT NOT NULL,amount INTEGER NOT NULL,key_id TEXT NOT NULL,reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,
 UNIQUE(generation,kind,reference),CHECK(length(day)=10 AND date(day,''''+0 days'''')=day),
 CHECK((kind IN(''''initial'''',''''gpt6'''',''''legacy_channel'''',''''legacy_referrer'''',''''inviter_channel'''') AND amount=5) OR (kind=''''legacy_initial'''' AND amount=2) OR
 (kind=''''daily'''' AND amount=2) OR(kind=''''legacy_daily'''' AND amount=1) OR(kind IN(''''first3'''',''''invitee'''') AND amount=3) OR(kind=''''weekly'''' AND amount=4) OR(kind=''''thirty'''' AND amount=6) OR(kind=''''channel'''' AND amount=15) OR(kind=''''referrer'''' AND amount=10))
)''),(''astra_bonus_command_guard26'',''trigger'',1,1269,''CREATE TRIGGER astra_bonus_command_guard26 BEFORE INSERT ON astra_bonus_commands26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE notice_approved=1 AND active_key_id IS NOT NULL AND unsafe_until<=NEW.awarded_at) OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=NEW.telegram_id AND seeded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''channel'''' AND (NEW.verified_channel IS NULL OR length(NEW.verified_channel)<6) THEN RAISE(ABORT,''''Verified membership required'''') END;
 -- Both referral credits must be eligible before either is posted. One existing right blocks the whole new pair.
 SELECT CASE WHEN NEW.kind=''''referral'''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_profiles26 p ON p.telegram_id=c.inviter AND p.generation=c.inviter_generation JOIN astra_users u ON u.telegram_id=c.invitee WHERE c.invitee=NEW.telegram_id AND c.status=''''pending'''' AND p.seeded=1 AND u.zodiac IS NOT NULL)
 OR EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=a.invitee_hash WHERE a.telegram_id=NEW.telegram_id AND f.purpose IN(''''inviter_referral'''',''''invitee_welcome'''') AND f.reference=''''once'''' AND f.expires_at>NEW.awarded_at)) THEN RAISE(IGNORE) END;
END''),(''astra_bonus_command_post26'',''trigger'',1,6703,''CREATE TRIGGER astra_bonus_command_post26 AFTER INSERT ON astra_bonus_commands26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':initial:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''initial'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''initial'''' AND r.mode=''''new'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_initial:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''legacy_initial'''',NEW.day,2,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''initial'''' AND r.mode=''''legacy'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':gpt6:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''gpt6'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''gpt6'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_daily:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''legacy_daily'''',NEW.day,1,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''legacy_daily'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':channel:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''channel'''',NEW.day,15,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''channel'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_channel:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''legacy_channel'''',NEW.day,5,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''channel'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':referrer:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''referrer'''',NEW.day,10,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''new'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':legacy_referrer:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''legacy_referrer'''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE inv''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 0'')END;END'),('astra_tarot31_complete_1','trigger','CREATE TRIGGER astra_tarot31_complete_1 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_bonus_command_post26'',''trigger'',4001,6703,''itee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''legacy'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':invitee:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''invitee'''',NEW.day,3,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''referral'''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''new'''');

 SELECT CASE WHEN NEW.kind=''''referral'''' AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 c WHERE c.invitee=NEW.telegram_id AND c.mode=''''new'''') AND ((SELECT count(*) FROM astra_bonus_awards26 a WHERE a.reference=(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND a.kind IN(''''referrer'''',''''invitee'''')) NOT IN(0,2)) THEN RAISE(ABORT,''''Referral pair incomplete'''') END;
 UPDATE astra_bonus_referrals26 SET status=''''paid'''',confirmed_day=NEW.day WHERE invitee=NEW.telegram_id AND NEW.kind=''''referral'''' AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a WHERE a.reference=invitee_generation AND a.kind IN(''''referrer'''',''''legacy_referrer''''));
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id AND status=''''paid'''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':inviter_channel:''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''inviter_channel'''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind IN(''''channel'''',''''referral''''));
 DELETE FROM astra_bonus_commands26 WHERE command_id=NEW.command_id;
END''),(''astra_bonus_commands26'',''table'',1,309,''CREATE TABLE astra_bonus_commands26 (
 command_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 kind TEXT NOT NULL CHECK(kind IN(''''initial'''',''''gpt6'''',''''referral'''',''''channel'''',''''legacy_daily'''')),day TEXT NOT NULL,awarded_at INTEGER NOT NULL,verified_channel TEXT
)''),(''astra_bonus_day_guard26'',''trigger'',1,977,''CREATE TRIGGER astra_bonus_day_guard26 BEFORE INSERT ON astra_bonus_days26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE enabled=1 AND activated=1 AND notice_approved=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy_events e JOIN astra_users u ON u.telegram_id=e.telegram_id WHERE e.update_id=NEW.event_id AND e.telegram_id=NEW.telegram_id AND e.day=NEW.day AND e.legacy=0 AND u.zodiac IS NOT NULL) THEN RAISE(ABORT,''''Durable private event required'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day>NEW.day) AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Out-of-order day'''') END;
 SELECT CASE WHEN NEW.streak<>coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=date(NEW.day,''''-1 day'''')),0)+1 THEN RAISE(ABORT,''''Invalid streak'''') END;
END''),(''astra_bonus_day_immutable26'',''trigger'',1,125,''CREATE TRIGGER astra_bonus_day_immutable26 BEFORE UPDATE ON astra_bonus_days26 BEGIN SELECT RAISE(ABORT,''''Day immutable''''); END''),(''astra_bonus_day_post26'',''trigger'',1,1799,''CREATE TRIGGER astra_bonus_day_post26 AFTER INSERT ON astra_bonus_days26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':daily:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''daily'''',NEW.day,2,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (1);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':first3:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''first3'''',NEW.day,3,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak>=3);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':weekly:''''||NEW.day,r.telegram_id,r.generation,r.generation,''''weekly'''',NEW.day,4,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak%7=0);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''grant26:''''||r.generation||'''':thirty:''''||''''once'''',r.telegram_id,r.generation,r.generation,''''thirty'''',NEW.day,6,p.active_key_id,''''once'''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)>=30);
END''),(''astra_bonus_days26'',''table'',1,354,''CREATE TABLE astra_bonus_days26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id),awarded_at INTEGER NOT NULL,PRIMARY KEY(telegram_id,day),CHECK(length(day)=10 AND date(day,''''+0 days'''')=day)
)''),(''astra_bonus_erase26'',''trigger'',1,488,''CREATE TRIGGER astra_bonus_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_bonus_commands26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_days26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_aliases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_awards26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_referrals26 WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_bonus_fences26'',''table'',1,487,''CREATE TABLE astra_bonus_fences26 (
 key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),subject_hash TEXT NOT NULL CHECK(length(subject_hash)=64),
 purpose TEXT NOT NULL CHECK(purpose IN(''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''gpt6'''',''''channel'''',''''invitee_welcome'''',''''inviter_referral'''',''''inviter_channel'''')),
 reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,expires_at INTEGER NOT NULL CHECK(expires_at=awarded_at+2592000),
 PRIMARY KEY(key_id,subject_hash,purpose,reference)
)''),(''astra_bonus_keys26'',''table'',1,137,''CREATE TABLE astra_bonus_keys26 (key_id TEXT PRIMARY KEY,check_hmac TEXT NOT NULL CHECK(length(check_hmac)=64),added_at INTEGER NOT NULL)''),(''astra_bonus_profiles26'',''table'',1,345,''CREATE TABLE astra_bonus_profiles26 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL UNIQUE,
 mode TEXT NOT NULL CHECK(mode IN(''''existing'''',''''legacy'''',''''new'''')),registered_day TEXT NOT NULL,seeded INTEGER NOT NULL DEFAULT 0 CHECK(seeded IN(0,1)),seed_cursor INTEGER NOT NULL DEFAULT 0
)''),(''astra_bonus_referral_immutable26'',''trigger'',1,480,''CREATE TRIGGER astra_bonus_referral_immutable26 BEFORE UPDATE ON astra_bonus_referrals26 WHEN NEW.invitee<>OLD.invitee OR NEW.invitee_generation<>OLD.invitee_generation OR NEW.inviter_generation IS NOT OLD.inviter_generation OR NEW.mode<>OLD.mode OR NEW.created_day<>OLD.created_day OR(NEW.inviter IS NOT OLD.inviter AND NEW.inviter IS NOT NULL) OR(OLD.status IN(''''paid'''',''''cancelled'''') AND NEW.status<>OLD.status) BEGIN SELECT RAISE(ABORT,''''Original referral contract immutable''''); END''),(''astra_bonus_referrals26'',''table'',1,468,''CREATE TABLE astra_bonus_referrals26 (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,inviter INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 inviter_generation TEXT,invitee_generation TEXT NOT NULL UNIQUE,mode TEXT NOT NULL CHECK(mode IN(''''legacy'''',''''new'''')),
 status TEXT NOT NULL CHECK(status IN(''''pending'''',''''paid'''',''''cancelled'''')),created_day TEXT NOT NULL,confirmed_day TEXT,CHECK(inviter IS NULL OR inviter<>invitee)
)''),(''astra_bonus_referrer_erasing26'',''trigger'',1,670,''CREATE TRIGGER astra_bonus_referrer_erasing26 BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_bonus_referrals26 SET inviter=NULL,status=CASE WHEN status=''''pending'''' THEN ''''cancelled'''' ELSE status END WHERE inviter=OLD.telegram_id;
 -- Never retain an un-HMACed deleted ID if observable old rights could not be seeded.
 UPDATE astra_patch26 SET unsafe_until=max(unsafe_until,unixepoch()+2592000) WHERE singleton=1 AND EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id AND seeded=0) AND EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id AND delta>0 AND reason<>''''opening'''' AND unixepoch(created_at)>unixepoch()-2592000);
END''),(''astra_broadcast_erase03'',''trigger'',1,149,''CREATE TRIGGER astra_broadcast_erase03 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_broadcast_guard03'',''trigger'',1,786,''CREATE TRIGGER astra_broadcast_guard03 BEFORE INSERT ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.state<>''''sending'''' OR NEW.attempts<>1 THEN RAISE(ABORT,''''New broadcast starts with one sending attempt'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_broadcast_jobs b WHERE b.telegram_id=NEW.telegram_id AND b.day=NEW.day)
  AND NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign AND u.notifications_enabled=1 AND(u.last_broadcast_day IS NULL OR u.last_broadcast_day<>NEW.day)) THEN RAISE(IGNORE) END;
END''),(''astra_broadcast_jobs'',''table'',1,219,''CREATE TABLE astra_broadcast_jobs (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  day TEXT NOT NULL,
  delivery TEXT NOT NULL DEFAULT ''''sending'''',
  PRIMARY KEY(telegram_id,day)
)''),(''astra_broadcast_legacy_guard03'',''trigger'',1,251,''CREATE TRIGGER astra_broadcast_legacy_guard03 BEFORE INSERT ON astra_broadcast_jobs
 WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day AND q.state=''''sending'''')
 BEGIN SELECT RAISE(IGNORE); END''),(''astra_broadcast_marker03'',''trigger'',1,193,''CREATE TRIGGER astra_broadcast_marker03 AFTER INSERT ON astra_broadcast_outbox03 BEGIN
 INSERT INTO astra_broadcast_jobs(telegram_id,day,delivery) VALUES(NEW.telegram_id,NEW.day,''''sending'''');
END''),(''astra_broadcast_outbox03'',''table'',1,692,''CREATE TABLE astra_broadcast_outbox03 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,sign TEXT NOT NULL,state TEXT NOT NULL CHECK(state IN(''''sending'''',''''sent'''',''''retry'''',''''blocked'''',''''failed'''',''''unknown'''',''''cancelled'''',''''expired'''')),
 attempts INTEGER NOT NULL CHECK(attempts BETWEEN 1 AND 3),token TEXT NOT NULL,
 not_before INTEGER NOT NULL DEFAULT 0,last_try_at INTEGER NOT NULL,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 2),
 last_code INTEGER,last_reason TEXT,updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(telegram_id,day),
 CHECK(length(day)=10 AND date(day,''''+0 days'''')=day)
)''),(''astra_broadcast_purge03'',''trigger'',1,175,''CREATE TRIGGER astra_broadcast_purge03 BEFORE DELETE ON astra_broadcast_jobs BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''),(''astra_broadcast_runtime03'',''table'',1,258,''CREATE TABLE astra_broadcast_runtime03 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,
 cooldown_until INTEGER NOT NULL DEFAULT 0,migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1))
)''),(''astra_broadcast_sync03'',''trigger'',1,723,''CREATE TRIGGER astra_broadcast_sync03 AFTER UPDATE ON astra_broadcast_outbox03 BEGIN
 UPDATE astra_broadcast_jobs SET delivery=CASE WHEN NEW.state IN(''''blocked'''',''''failed'''') THEN ''''rejected'''' ELSE NEW.state END WHERE telegram_id=NEW.telegram_id AND day=NEW.day;
 UPDATE astra_users SET last_broadcast_day=NEW.day WHERE telegram_id=NEW.telegram_id AND NEW.state=''''sent'''' AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_users SET notifications_enabled=0 WHERE telegram_id=NEW.telegram_id AND NEW.state=''''blocked'''' AND NEW.last_code=403 AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
END''),(''astra_broadcast_update_guard03'',''trigger'',1,642,''CREATE TRIGGER astra_broadcast_update_guard03 BEFORE UPDATE ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.day<>OLD.day OR NEW.generation<>OLD.generation OR NEW.sign<>OLD.sign THEN RAISE(ABORT,''''Broadcast identity immutable'''') END;
 SELECT CASE WHEN NEW.state=''''sending'''' AND (OLD.state<>''''retry'''' OR NEW.attempts<>OLD.attempts+1 OR NEW.token=OLD.token) THEN RAISE(ABORT,''''Only due retry can restart'''') END;
 SELECT CASE WHEN NEW.state<>''''sending'''' AND(OLD.state NOT IN(''''sending'''',''''retry'''') OR NEW.attempts<>OLD.attempts OR NEW.token<>OLD.token) THEN RAISE(ABORT,''''Broadcast terminal state immutable'''') END;
END''),(''astra_consent_complete28'',''trigger'',1,9571,''CREATE TRIGGER astra_consent_complete28 BEFORE UPDATE OF migration_done ON astra_consent_runtime28 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_consent_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_consent_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''''''Consent profile missing'''''''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''''''Consent starts pending'''''''') END;
END''''),(''''astra_consent_off28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''''),(''''astra_consent_runtime28'''',''''table'''',''''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''''''consent28-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''''),(''''astra_consent_sync28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''''''cancelled'''''''',last_reason=''''''''consent_revision_changed'''''''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''''''sending'''''''',''''''''retry'''''''');
END''''),(''''astra_consent_update28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''''''Consent identity immutable'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''''''daily-forecast-v1'''''''' AND NEW.source=''''''''explicit_private_button'''''''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''''''working'''''''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 1'')END;END'),('astra_tarot31_complete_10','trigger','CREATE TRIGGER astra_tarot31_complete_10 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_01'',''trigger'',8001,27587,''sage_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''''''''''''''daily-forecast-v1'''''''''''''''' AND NEW.source=''''''''''''''''explicit_private_button'''''''''''''''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''''''''''''''working'''''''''''''''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''''''''''''''Invalid consent transition'''''''''''''''') END;
END''''''''),(''''''''astra_delivery_capture_insert28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''''''''''sending'''''''''''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''''''),(''''''''astra_delivery_capture_update28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''''''''''sending'''''''''''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''''''),(''''''''astra_delivery_consent28'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''''''''''''''daily-forecast-v1''''''''''''''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''''''''),(''''''''astra_delivery_erase28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''''''''),(''''''''astra_delivery_guard_insert28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''''''''''sending'''''''''''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''''''''''daily-forecast-v1'''''''''''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''''''''''consent28-v1'''''''''''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''''''),(''''''''astra_delivery_guard_update28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''''''''''sending'''''''''''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''''''''''daily-forecast-v1'''''''''''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''''''''''consent28-v1'''''''''''''''' AND m.migration_don''),(''astra_tarot30_complete_part_01'',''trigger'',12001,27587,''e=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''''''),(''''''''astra_notification_consent28'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''''''''''''''daily-forecast-v1'''''''''''''''' AND consent_at>0 AND source=''''''''''''''''explicit_private_button'''''''''''''''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''''''''''''''*[^a-f0-9]*'''''''''''''''' AND pending_revision=revision AND pending_version=''''''''''''''''daily-forecast-v1'''''''''''''''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''''''''),(''''''''idx_consent28_active'''''''',''''''''index'''''''',''''''''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''''''''),(''''''''idx_consent28_pending'''''''',''''''''index'''''''',''''''''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL'''''''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''''''Consent schema definition mismatch'''''''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_runtime03 WHERE singleton=1 AND migration_done=1) THEN RAISE(ABORT,''''''''0027 incomplete'''''''') END;
END''''),(''''astra_consent_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_consent_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''''''Consent profile missing'''''''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''''''Consent starts pending'''''''') END;
END''''),(''''astra_consent_off28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''''),(''''astra_consent_runtime28'''',''''table'''',''''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''''''consent28-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
''),(''astra_tarot30_complete_part_01'',''trigger'',16001,27587,'')''''),(''''astra_consent_sync28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''''''cancelled'''''''',last_reason=''''''''consent_revision_changed'''''''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''''''sending'''''''',''''''''retry'''''''');
END''''),(''''astra_consent_update28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''''''Consent identity immutable'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''''''daily-forecast-v1'''''''' AND NEW.source=''''''''explicit_private_button'''''''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''''''working'''''''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''''''Invalid consent transition'''''''') END;
END''''),(''''astra_debt_repayment_guard'''',''''trigger'''',''''CREATE TRIGGER astra_debt_repayment_guard BEFORE INSERT ON astra_debt_repayments BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_wallet_ledger l JOIN astra_refund_accounts a ON a.payer_id=l.telegram_id JOIN astra_users u ON u.telegram_id=l.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE p.generation=NEW.generation AND NEW.credit_key=NEW.generation||'''''''':''''''''||NEW.ledger_key AND l.idempotency_key=NEW.ledger_key AND l.telegram_id=NEW.payer_id AND NEW.amount=min(l.delta,a.debt) AND l.delta>0 AND u.balance>=NEW.amount) THEN RAISE(ABORT,''''''''Invalid debt repayment'''''''') END;
END''''),(''''astra_debt_repayment_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_debt_repayment_immutable BEFORE UPDATE ON astra_debt_repayments BEGIN SELECT RAISE(ABORT,''''''''Debt repayment immutable''''''''); END''''),(''''astra_debt_repayment_post'''',''''trigger'''',''''CREATE TRIGGER astra_debt_repayment_post AFTER INSERT ON astra_debt_repayments BEGIN
 UPDATE astra_users SET balance=balance-NEW.amount WHERE telegram_id=NEW.payer_id;
 UPDATE astra_refund_accounts SET debt=debt-NEW.amount,updated_at=CURRENT_TIMESTAMP WHERE payer_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''debt:''''''''||NEW.credit_key,NEW.payer_id,-NEW.amount,''''''''refund:repayment'''''''');
END''''),(''''astra_debt_repayments'''',''''table'''',''''CREATE TABLE astra_debt_repayments (
 credit_key TEXT PRIMARY KEY, ledger_key TEXT NOT NULL, generation TEXT NOT NULL, payer_id INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_delivery_capture_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ''),(''astra_tarot30_complete_part_01'',''trigger'',20001,27587,''ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_capture_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_consent28'''',''''table'''',''''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''''''daily-forecast-v1''''''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''''),(''''astra_delivery_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''''),(''''astra_delivery_guard_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_delivery_guard_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_erase'''',''''trigger'''',''''CREATE TRIGGER astra_erase AFTER DELETE ON astra_users BEGIN
  UPDATE astra_operations SET source_id=NULL WHERE source_id=OLD.telegram_id;
  UPDATE astra_users SET referrer_id=NULL WHERE referrer_id=OLD.telegram_id;
  DELETE FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_tarot_requests WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_operations WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_update_jobs WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_broadcast_jobs WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_external_refunds'''',''''table'''',''''CREATE TABLE astra_external_refunds (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, order_id TEXT, payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''''''XTR''''''''), xtr INTEGER NOT NULL,
 source TEXT NOT NULL CHECK(source IN (''''''''api'''''''',''''''''message'''''''',''''''''reconcile'''''''')), created_''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 10'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/7' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_11','trigger','CREATE TRIGGER astra_tarot31_complete_11 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_01'',''trigger'',24001,27587,''at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_forecast_daily'''',''''table'''',''''CREATE TABLE astra_forecast_daily (
 sign TEXT NOT NULL CHECK(sign IN (''''''''aries'''''''',''''''''taurus'''''''',''''''''gemini'''''''',''''''''cancer'''''''',''''''''leo'''''''',''''''''virgo'''''''',''''''''libra'''''''',''''''''scorpio'''''''',''''''''sagittarius'''''''',''''''''capricorn'''''''',''''''''aquarius'''''''',''''''''pisces'''''''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day),
 locale TEXT NOT NULL CHECK(locale=''''''''ru''''''''),
 free_text TEXT NOT NULL CHECK(length(trim(free_text))>0),
 extended_text TEXT NOT NULL CHECK(length(trim(extended_text))>0),
 number INTEGER NOT NULL CHECK(number BETWEEN 1 AND 9),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''''''legacy-hash-v1''''''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(sign,day,locale)
)''''),(''''astra_forecast_daily_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_forecast_daily_immutable BEFORE UPDATE ON astra_forecast_daily BEGIN
 SELECT RAISE(ABORT,''''''''Forecast cache is immutable'''''''');
END''''),(''''astra_forecast_erase'''',''''trigger'''',''''CREATE TRIGGER astra_forecast_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_forecast_unlocks WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_forecast_guard'''',''''trigger'''',''''CREATE TRIGGER astra_forecast_guard BEFORE INSERT ON astra_forecast_unlocks BEGIN
 SELECT CASE WHEN NEW.price<>4 OR date(NEW.day,''''''''+0 days'''''''') IS NULL OR date(NEW.day,''''''''+0 days'''''''')<>NEW.day
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND balance>=4)
   THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_forecast_daily WHERE sign=NEW.sign AND day=NEW.day AND locale=NEW.locale)
   THEN RAISE(ABORT,''''''''Forecast snapshot missing'''''''') END;
END''''),(''''astra_forecast_post'''',''''trigger'''',''''CREATE TRIGGER astra_forecast_post AFTER INSERT ON astra_forecast_unlocks BEGIN
 UPDATE astra_users SET balance=balance-4 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
  VALUES(''''''''forecast:extended:''''''''||NEW.telegram_id||'''''''':''''''''||NEW.day,NULL,NEW.telegram_id,-4,''''''''forecast:extended'''''''');
END''''),(''''astra_forecast_unlock_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_forecast_unlock_immutable BEFORE UPDATE ON astra_forecast_unlocks BEGIN
 SELECT RAISE(ABORT,''''''''Paid forecast is immutable'''''''');
END''''),(''''astra_forecast_unlocks'''',''''table'''',''''CREATE TABLE astra_forecast_unlocks (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day),
 sign TEXT NOT NULL,
 locale TEXT NOT NULL CHECK(locale=''''''''ru''''''''),
 price INTEGER NOT NULL CHECK(price=4),
 result_text TEXT NOT NULL CHECK(length(trim(result_text))>0),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''''''legacy-hash-v1''''''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(telegram_id,day),
 FOREIGN KEY(sign,day,locale) REFERENCES astra_forecast_daily(sign,day,locale)
)'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 1 mismatch'''') END;
END''),(''astra_tarot30_complete_part_02'',''trigger'',1,28100,''CREATE TRIGGER astra_tarot30_complete_part_02 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_notification_consent28'''',''''table'''',''''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''''''daily-forecast-v1'''''''' AND consent_at>0 AND source=''''''''explicit_private_button'''''''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''''''*[^a-f0-9]*'''''''' AND pending_revision=revision AND pending_version=''''''''daily-forecast-v1'''''''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''''),(''''astra_old_day_disabled26'''',''''trigger'''',''''CREATE TRIGGER astra_old_day_disabled26 BEFORE INSERT ON astra_policy_days BEGIN SELECT RAISE(IGNORE); END''''),(''''astra_old_reward_disabled26'''',''''trigger'''',''''CREATE TRIGGER astra_old_reward_disabled26 BEFORE INSERT ON astra_reward_claims BEGIN SELECT RAISE(IGNORE); END''''),(''''astra_old_shell_disabled26'''',''''trigger'''',''''CREATE TRIGGER astra_old_shell_disabled26 BEFORE INSERT ON astra_shell_rewards
 WHEN NOT EXISTS(SELECT 1 FROM astra_bonus_awards26 WHERE telegram_id=NEW.telegram_id AND kind=''''''''gpt6'''''''') BEGIN SELECT RAISE(IGNORE); END''''),(''''astra_operation_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_operation_guard26 BEFORE INSERT ON astra_operations BEGIN
 SELECT CASE WHEN NEW.reason<>''''''''tarot'''''''' THEN RAISE(IGNORE) END;
 -- New -3 requests are obsolete. Fulfilment may only read a previously paid operation.
 SELECT RAISE(IGNORE);
END''''),(''''astra_operation_post'''',''''trigger'''',''''CREATE TRIGGER astra_operation_post AFTER INSERT ON astra_operations BEGIN
  UPDATE astra_users SET balance=balance+NEW.delta,
    last_gift_day=CASE WHEN NEW.reason=''''''''daily'''''''' THEN NEW.day ELSE last_gift_day END,
    channel_rewarded=CASE WHEN NEW.reason=''''''''channel'''''''' THEN 1 ELSE channel_rewarded END
    WHERE telegram_id=NEW.telegram_id;
  INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
    VALUES(NEW.operation_id,NEW.operation_id,NEW.telegram_id,NEW.delta,NEW.reason);
END''''),(''''astra_operations'''',''''table'''',''''CREATE TABLE astra_operations (
  operation_id TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  source_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
  reason TEXT NOT NULL CHECK(reason IN (''''''''daily'''''''',''''''''channel'''''''',''''''''referral'''''''',''''''''tarot'''''''')),
  delta INTEGER NOT NULL,
  day TEXT,
  result TEXT,
  delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN (''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''')),
  lease TEXT,
  lease_until INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK((reason=''''''''daily'''''''' AND delta=1 AND day IS NOT NULL) OR
        (reason IN (''''''''channel'''''''',''''''''referral'''''''') AND delta=5) OR
        (reason=''''''''tarot'''''''' AND delta=-3 AND r''),(''astra_tarot30_complete_part_02'',''trigger'',4001,28100,''esult IS NOT NULL))
)''''),(''''astra_orders_delete26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
END''''),(''''astra_orders_index_new26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_index_new26 AFTER INSERT ON astra_payment_orders26 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''''),(''''astra_orders_index_old26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_index_old26 AFTER INSERT ON astra_payment_orders BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''''),(''''astra_orders_insert26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders26(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,''''''''created''''''''),coalesce(NEW.delivery,''''''''pending''''''''),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END''''),(''''astra_orders_unindex_new26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_unindex_new26 AFTER DELETE ON astra_payment_orders26 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''''),(''''astra_orders_unindex_old26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_unindex_old26 AFTER DELETE ON astra_payment_orders BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''''),(''''astra_orders_update26'''',''''trigger'''',''''CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END''''),(''''astra_patch26'''',''''table'''',''''CREATE TABLE astra_patch26 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''policy-v3'''''''' CHECK(version=''''''''policy-v3''''''''),
 source_policy_idle INTEGER NOT NULL CHECK(source_policy_idle=1), enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 start_day TEXT,activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN(0,1)),notice_approved INTEGER NOT NULL DEFAULT 0 CHECK(notice_approved IN(0,1)),
 active_key_id TEXT, unsafe_until INTEGER NOT NULL DEFAULT 0,installed_at INTEGER NOT NULL DEFAULT(unixepoch()),migration_done INTEGER NOT NULL DEFAULT 0,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''''''+0 days'''''''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL),CHECK(enabled=0 OR (notice_approved=1 AND active_key_id IS NOT NULL))
)''''),(''''astra_patch_policy_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_patch_policy_guard''),(''astra_tarot30_complete_part_02'',''trigger'',8001,28100,''26 BEFORE UPDATE ON astra_patch26 WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR(OLD.activated=1 AND NEW.activated<>1) OR NEW.version<>OLD.version BEGIN SELECT RAISE(ABORT,''''''''Patch policy immutable''''''''); END''''),(''''astra_payment_anomalies'''',''''table'''',''''CREATE TABLE astra_payment_anomalies (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, payer_id INTEGER NOT NULL, payload TEXT NOT NULL, currency TEXT NOT NULL, xtr INTEGER NOT NULL,
 scope TEXT NOT NULL, reason TEXT NOT NULL, status TEXT NOT NULL DEFAULT ''''''''needs_review'''''''', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_payment_audit'''',''''table'''',''''CREATE TABLE astra_payment_audit (
 audit_id TEXT PRIMARY KEY,kind TEXT NOT NULL,charge_hash TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_payment_erase26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_erase26 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders26 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders26 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts26 r WHERE r.order_id=astra_payment_orders26.order_id);
END''''),(''''astra_payment_order_index26'''',''''table'''',''''CREATE TABLE astra_payment_order_index26 (seq INTEGER PRIMARY KEY AUTOINCREMENT,order_id TEXT NOT NULL UNIQUE)''''),(''''astra_payment_order_snapshot'''',''''trigger'''',''''CREATE TRIGGER astra_payment_order_snapshot BEFORE UPDATE ON astra_payment_orders WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''''''Order price snapshot immutable''''''''); END''''),(''''astra_payment_order_snapshot26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_order_snapshot26 BEFORE UPDATE ON astra_payment_orders26 WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''''''Order price snapshot immutable''''''''); END''''),(''''astra_payment_orders'''',''''table'''',''''CREATE TABLE astra_payment_orders (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''''''''stars-pack-v1''''''''), scope TEXT NOT NULL CHECK(scope IN (''''''''test'''''''',''''''''production'''''''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''''''created'''''''' CHECK(status IN (''''''''created'''''''',''''''''invoiced'''''''',''''''''confirmed'''''''',''''''''credited'''''''',''''''''refund_requested'''''''',''''''''refund_in_progress'''''''',''''''''refunded'''''''',''''''''needs_review'''''''')),
 delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN (''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''unknown'''''''',''''''''failed'''''''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=100) OR (package=25 AND xtr=25 AND dust=270) OR (package=50 AND xtr=50 AND dust=570))
)''''),(''''astra_payment_orders26'''',''''table'''',''''CREATE TABLE astra_payment_orders26 (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 11'')END;END'),('astra_tarot31_complete_12','trigger','CREATE TRIGGER astra_tarot31_complete_12 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_02'',''trigger'',12001,28100,'',
 price_version TEXT NOT NULL CHECK(price_version=''''''''stars-pack-v2''''''''), scope TEXT NOT NULL CHECK(scope IN (''''''''test'''''''',''''''''production'''''''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''''''created'''''''' CHECK(status IN (''''''''created'''''''',''''''''invoiced'''''''',''''''''confirmed'''''''',''''''''credited'''''''',''''''''refund_requested'''''''',''''''''refund_in_progress'''''''',''''''''refunded'''''''',''''''''needs_review'''''''')),
 delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN (''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''unknown'''''''',''''''''failed'''''''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=40) OR (package=25 AND xtr=25 AND dust=110) OR (package=50 AND xtr=50 AND dust=240))
)''''),(''''astra_payment_purge'''',''''trigger'''',''''CREATE TRIGGER astra_payment_purge BEFORE DELETE ON astra_payment_orders BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''''''Unresolved debt blocks payment erasure'''''''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts WHERE order_id=OLD.order_id;
END''''),(''''astra_payment_purge26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_purge26 BEFORE DELETE ON astra_payment_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts26 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''''''Unresolved debt blocks payment erasure'''''''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts26 WHERE order_id=OLD.order_id;
END''''),(''''astra_payment_purge_closed'''',''''trigger'''',''''CREATE TRIGGER astra_payment_purge_closed AFTER DELETE ON astra_payment_orders
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''''''now'''''''',''''''''-''''''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''''''' days'''''''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''''),(''''astra_payment_purge_closed26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_purge_closed26 AFTER DELETE ON astra_payment_orders26
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''''''now'''''''',''''''''-''''''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''''''' days'''''''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''''),(''''astra_payment_receipt_guard'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_guard BEFORE INSERT ON astra_payment_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_ha''),(''astra_tarot30_complete_part_02'',''trigger'',16001,28100,''sh=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''''''paid'''''''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_payment_orders o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_payment_orders o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''''''XTR'''''''') THEN RAISE(ABORT,''''''''Payment snapshot mismatch'''''''') END;
END''''),(''''astra_payment_receipt_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_guard26 BEFORE INSERT ON astra_payment_receipts26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''''''paid'''''''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''''''XTR'''''''') THEN RAISE(ABORT,''''''''Payment snapshot mismatch'''''''') END;
END''''),(''''astra_payment_receipt_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_immutable BEFORE UPDATE ON astra_payment_receipts BEGIN SELECT RAISE(ABORT,''''''''Payment proof immutable''''''''); END''''),(''''astra_payment_receipt_immutable26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_immutable26 BEFORE UPDATE ON astra_payment_receipts26 BEGIN SELECT RAISE(ABORT,''''''''Payment proof immutable''''''''); END''''),(''''astra_payment_receipt_post'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_post AFTER INSERT ON astra_payment_receipts BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''''''refunded'''''''' THEN 1 ELSE 0 END FROM astra_payment_orders WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''''''stars:''''''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''''''payment:stars'''''''' FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_payment_orders SET status=CASE WHEN NEW.kind=''''''''refunded'''''''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''''''refunded'''''''' WHEN (SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash)>0 THEN ''''''''credited'''''''' ELSE ''''''''needs_review'''''''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''''),(''''astra_payment_receipt_post26'''',''''trigger'''',''''CREATE TRIGGER astra_payment_receipt_post26 AFTER INSERT ON astra_payment_receipts26 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''''''refunded'''''''' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''''''stars:''''''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''''''payment:stars'''''''' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_all_orders26 SET status=CASE W''),(''astra_tarot30_complete_part_02'',''trigger'',20001,28100,''HEN NEW.kind=''''''''refunded'''''''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''''''refunded'''''''' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''''''''credited'''''''' ELSE ''''''''needs_review'''''''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''''),(''''astra_payment_receipts'''',''''table'''',''''CREATE TABLE astra_payment_receipts (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''''''XTR''''''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''''''paid'''''''',''''''''refunded'''''''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_payment_receipts26'''',''''table'''',''''CREATE TABLE astra_payment_receipts26 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders26(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''''''XTR''''''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''''''paid'''''''',''''''''refunded'''''''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_payment_tombstones'''',''''table'''',''''CREATE TABLE astra_payment_tombstones (charge_hash TEXT PRIMARY KEY CHECK(length(charge_hash)=64), xtr INTEGER NOT NULL CHECK(xtr>0), dust INTEGER NOT NULL CHECK(dust>=0), credited_dust INTEGER NOT NULL CHECK(credited_dust>=0 AND credited_dust<=dust), scope TEXT NOT NULL CHECK(scope IN (''''''''test'''''''',''''''''production'''''''')), refunded INTEGER NOT NULL DEFAULT 0 CHECK(refunded IN (0,1)), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''''),(''''astra_policy'''',''''table'''',''''CREATE TABLE astra_policy (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL DEFAULT ''''''''policy-v2'''''''' CHECK(version=''''''''policy-v2''''''''),
 enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)), start_day TEXT,
 activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN (0,1)), migration_done INTEGER NOT NULL DEFAULT 0,
 stars_enabled INTEGER NOT NULL DEFAULT 0 CHECK(stars_enabled IN (0,1)), payment_scope TEXT CHECK(payment_scope IN (''''''''test'''''''',''''''''production'''''''')),
 support TEXT, terms_version TEXT, retention_days INTEGER NOT NULL DEFAULT 0, verified_bot_id INTEGER,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''''''+0 days'''''''') IS NOT NULL AND date(start_day,''''''''+0 days'''''''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL)
)''''),(''''astra_policy_date_guard'''',''''trigger'''',''''CREATE TRIGGER astra_policy_date_guard BEFORE UPDATE ON astra_policy WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR (OLD.activated=1 AND NEW.activated<>1) OR (OLD.verified_bot_id IS NOT NULL AND (NEW.verified_bot_id IS NULL OR NEW.verified_bot_id<>OLD.verified_bot_id)) OR NEW.version<>OLD.version OR (OLD.payment_scope IS NOT NULL AND (NEW.payment_scope IS NULL OR NEW.payment_scope<>OLD.payment_scope)) BEGIN SELECT RAISE(ABORT,''''''''Policy cutover/scope immutable''''''''); END''''),(''''astra_policy_day_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_policy_day_immutable BEFORE UPDATE ON astra_policy_days BEGIN SELECT RAISE(ABORT,''''''''Policy day immutable''''''''); END''''),(''''astra_policy_days'''',''''table'''',''''CREATE TABLE astra_policy_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day), streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id), PRIMARY KEY(telegram_id,day)
)''''),(''''astra_policy_erase'''',''''trigger'''',''''CREATE TRIGGER astra_policy_erase AFTER DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''''''pending'''''''',''''''''eligible'''''''') THEN ''''''''cancelled'''''''' ELSE s''),(''astra_tarot30_complete_part_02'',''trigger'',24001,28100,''tatus END WHERE referrer=OLD.telegram_id;
 DELETE FROM astra_referral_payouts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_referral_contracts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_reward_claims WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_days WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_events WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_user_policy WHERE telegram_id=OLD.telegram_id;
 UPDATE astra_payment_orders SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts r WHERE r.order_id=astra_payment_orders.order_id);
END''''),(''''astra_policy_events'''',''''table'''',''''CREATE TABLE astra_policy_events (
 update_id INTEGER PRIMARY KEY, telegram_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT, source TEXT NOT NULL CHECK(source IN (''''''''message'''''''',''''''''callback'''''''',''''''''legacy'''''''')),
 legacy INTEGER NOT NULL CHECK(legacy IN (0,1)), processed INTEGER NOT NULL DEFAULT 0 CHECK(processed IN (0,1)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK(legacy=1 OR (telegram_id IS NOT NULL AND length(day)=10 AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day))
)''''),(''''astra_positive_debt'''',''''trigger'''',''''CREATE TRIGGER astra_positive_debt AFTER INSERT ON astra_wallet_ledger WHEN NEW.delta>0 AND EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0) BEGIN
 INSERT INTO astra_debt_repayments(credit_key,ledger_key,generation,payer_id,amount) SELECT p.generation||'''''''':''''''''||NEW.idempotency_key,NEW.idempotency_key,p.generation,NEW.telegram_id,min(NEW.delta,a.debt) FROM astra_refund_accounts a JOIN astra_user_policy p ON p.telegram_id=a.payer_id WHERE a.payer_id=NEW.telegram_id;
END''''),(''''astra_processed_updates'''',''''table'''',''''CREATE TABLE astra_processed_updates (
  update_id INTEGER PRIMARY KEY,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_receipts_insert26'''',''''trigger'''',''''CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
END''''),(''''astra_referral_contracts'''',''''table'''',''''CREATE TABLE astra_referral_contracts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 referrer INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''''''legacy'''''''',''''''''v2'''''''')),
 status TEXT NOT NULL CHECK(status IN (''''''''pending'''''''',''''''''eligible'''''''',''''''''paid'''''''',''''''''cancelled'''''''')), created_day TEXT NOT NULL, paid_day TEXT, CHECK(referrer IS NULL OR referrer<>invitee)
)''''),(''''astra_referral_payout_guard'''',''''trigger'''',''''CREATE TRIGGER astra_referral_payout_guard BEFORE INSERT ON astra_referral_payouts BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_referral_contracts c JOIN astra_users u ON u.telegram_id=c.referrer JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee=NEW.invitee AND c.mode=''''''''v2'''''''' AND c.status=''''''''eligible'''''''' AND i.zodiac IS NOT NULL AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=c.invitee)>=2)
 THEN RAISE(IGNORE) END;
END'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e''),(''astra_tarot30_complete_part_02'',''trigger'',28001,28100,''.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 2 mismatch'''') END;
END''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 12'')END;END'),('astra_tarot31_complete_13','trigger','CREATE TRIGGER astra_tarot31_complete_13 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_03'',''trigger'',1,13626,''CREATE TRIGGER astra_tarot30_complete_part_03 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_referral_payout_post'''',''''trigger'''',''''CREATE TRIGGER astra_referral_payout_post AFTER INSERT ON astra_referral_payouts BEGIN
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''''''reward:''''''''||p.generation||'''''''':referrer:''''''''||c.generation,c.referrer,p.generation,''''''''referrer'''''''',NEW.day,14,c.generation FROM astra_referral_contracts c JOIN astra_user_policy p ON p.telegram_id=c.referrer WHERE c.invitee=NEW.invitee;
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''''''reward:''''''''||generation||'''''''':invitee:''''''''||generation,invitee,generation,''''''''invitee'''''''',NEW.day,4,generation FROM astra_referral_contracts WHERE invitee=NEW.invitee;
 UPDATE astra_referral_contracts SET status=''''''''paid'''''''',paid_day=NEW.day WHERE invitee=NEW.invitee;
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.invitee;
END''''),(''''astra_referral_payouts'''',''''table'''',''''CREATE TABLE astra_referral_payouts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_referral_contracts(invitee) ON DELETE CASCADE,
 day TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_referrer_erasing'''',''''trigger'''',''''CREATE TRIGGER astra_referrer_erasing BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''''''pending'''''''',''''''''eligible'''''''') THEN ''''''''cancelled'''''''' ELSE status END WHERE referrer=OLD.telegram_id;
END''''),(''''astra_refund_account_erasing'''',''''trigger'''',''''CREATE TRIGGER astra_refund_account_erasing BEFORE DELETE ON astra_refund_accounts BEGIN
 SELECT CASE WHEN OLD.debt<>0 OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id) OR OLD.updated_at>=datetime(''''''''now'''''''',''''''''-''''''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''''''' days'''''''') THEN RAISE(ABORT,''''''''Refund account still required'''''''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_external_refunds WHERE payer_id=OLD.payer_id);
 DELETE FROM astra_refund_settlements WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_external_refunds WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_payment_anomalies WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_debt_repayments WHERE payer_id=OLD.payer_id;
END''''),(''''astra_refund_accounts'''',''''table'''',''''CREATE TABLE astra_refund_accounts (payer_id INTEGER PRIMARY KEY, debt INTEGER NOT NULL DEFAULT 0 CHECK(debt>=0), updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''''),(''''astra_refund_notice_guard'''',''''trigger'''',''''CREATE TRIGGER astra_refund_notice_guard BEFORE INSERT ON astra_external_refunds BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND refunded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_receipts26 r WHERE r.charge_hash=NEW.charge_hash AND (r.charge_id<>NEW.charge_id OR r.payer_id<>NEW.payer_id OR r.currency<>NEW.currency OR r.xtr<>NEW.xtr OR r.order_id<>NEW.order_id)) THEN RAISE(ABORT,''''''''Refund proof mismatch'''''''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) AND NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND payer_id=NEW.payer_id AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash AND payer_id=NEW.payer_id AND currency=NEW.currency AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND xtr=NEW.xtr AND scope=(SELECT payment_scope FROM astra_policy WHERE singleton=1)) THEN RAISE(ABORT,''''''''Refund needs known proof'''''''') END;
END''''),(''''astra_refund_notice_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_refund_notice_immutable BEFORE UPDATE ON astra_external_refunds BEGIN SELECT RAISE(ABORT,''''''''Refund notice immutable''''''''); END''''),(''''astra_refund_notice_post''''''),(''astra_tarot30_complete_part_03'',''trigger'',4001,13626,'',''''trigger'''',''''CREATE TRIGGER astra_refund_notice_post AFTER INSERT ON astra_external_refunds BEGIN
 INSERT OR IGNORE INTO astra_all_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind)
 SELECT NEW.charge_id,NEW.charge_hash,o.order_id,NEW.payer_id,NEW.currency,NEW.xtr,o.dust,''''''''refunded'''''''' FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=o.order_id);
 INSERT INTO astra_refund_settlements(charge_hash,payer_id,reversed_dust,removed,debt_added)
 SELECT NEW.charge_hash,NEW.payer_id,coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0),min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)-min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)) FROM (SELECT 1) d LEFT JOIN astra_all_receipts26 r ON r.charge_hash=NEW.charge_hash LEFT JOIN astra_users u ON u.telegram_id=NEW.payer_id LEFT JOIN astra_payment_tombstones t ON t.charge_hash=NEW.charge_hash;
 INSERT OR IGNORE INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,0,0,scope,1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_tombstones SET refunded=1 WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_all_orders26 SET status=''''''''refunded'''''''',updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id AND EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=NEW.order_id AND charge_hash=NEW.charge_hash);
 UPDATE astra_refund_requests SET status=''''''''refunded'''''''',lease_until=0,updated_at=CURRENT_TIMESTAMP WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_anomalies SET status=''''''''refunded'''''''' WHERE charge_hash=NEW.charge_hash;
END''''),(''''astra_refund_request_audit'''',''''trigger'''',''''CREATE TRIGGER astra_refund_request_audit AFTER UPDATE ON astra_refund_requests BEGIN
 INSERT INTO astra_payment_audit(audit_id,kind,charge_hash) VALUES(lower(hex(randomblob(16))),''''''''refund_state:''''''''||OLD.status||'''''''':''''''''||NEW.status,NEW.charge_hash);
END''''),(''''astra_refund_requests'''',''''table'''',''''CREATE TABLE astra_refund_requests (
 charge_hash TEXT PRIMARY KEY, status TEXT NOT NULL DEFAULT ''''''''requested'''''''' CHECK(status IN (''''''''requested'''''''',''''''''in_progress'''''''',''''''''needs_review'''''''',''''''''refunded'''''''')),
 lease TEXT, lease_until INTEGER NOT NULL DEFAULT 0, attempts INTEGER NOT NULL DEFAULT 0, last_error TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_refund_settlement_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_refund_settlement_immutable BEFORE UPDATE ON astra_refund_settlements BEGIN SELECT RAISE(ABORT,''''''''Refund settlement immutable''''''''); END''''),(''''astra_refund_settlement_post'''',''''trigger'''',''''CREATE TRIGGER astra_refund_settlement_post AFTER INSERT ON astra_refund_settlements BEGIN
 UPDATE astra_users SET balance=balance-NEW.removed WHERE telegram_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) SELECT ''''''''refund:''''''''||NEW.charge_hash,NEW.payer_id,-NEW.removed,''''''''refund:cash'''''''' WHERE EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id);
 INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(NEW.payer_id,NEW.debt_added) ON CONFLICT(payer_id) DO UPDATE SET debt=debt+excluded.debt,updated_at=CURRENT_TIMESTAMP;
END''''),(''''astra_refund_settlements'''',''''table'''',''''CREATE TABLE astra_refund_settlements (
 charge_hash TEXT PRIMARY KEY REFERENCES astra_external_refunds(charge_hash), payer_id INTEGER NOT NULL,
 reversed_dust INTEGER NOT NULL CHECK(reversed_dust>=0), removed INTEGER NOT NULL CHECK(removed>=0), debt_added INTEGER NOT NULL CHECK(debt_added>=0),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, CHECK(removed+debt_added=reversed_dust)
)''''),(''''astra_register26'''',''''trigger'''',''''CREATE TRIGGER astra_register26 AFTER INSERT ON astra_users BEGIN
 INSERT I''),(''astra_tarot30_complete_part_03'',''trigger'',8001,13626,''NTO astra_user_policy(telegram_id,generation,mode,registered_day) VALUES(NEW.telegram_id,lower(hex(randomblob(16))),''''''''legacy'''''''',date(NEW.created_at,''''''''+3 hours''''''''));
 UPDATE astra_users SET balance=0 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_bonus_profiles26(telegram_id,generation,mode,registered_day,seeded)
 SELECT telegram_id,generation,CASE WHEN EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR(start_day IS NOT NULL AND date(NEW.created_at,''''''''+3 hours'''''''')>=start_day)) THEN ''''''''new'''''''' ELSE ''''''''legacy'''''''' END,registered_day,1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''opening:''''''''||NEW.telegram_id,NEW.telegram_id,0,''''''''registration'''''''');
 INSERT INTO astra_bonus_referrals26(invitee,inviter,inviter_generation,invitee_generation,mode,status,created_day)
 SELECT NEW.telegram_id,NEW.referrer_id,i.generation,n.generation,CASE n.mode WHEN ''''''''new'''''''' THEN ''''''''new'''''''' ELSE ''''''''legacy'''''''' END,''''''''pending'''''''',n.registered_day FROM astra_bonus_profiles26 n JOIN astra_bonus_profiles26 i ON i.telegram_id=NEW.referrer_id WHERE n.telegram_id=NEW.telegram_id AND NEW.referrer_id<>NEW.telegram_id;
END''''),(''''astra_reward_claims'''',''''table'''',''''CREATE TABLE astra_reward_claims (
 claim_id TEXT PRIMARY KEY, telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, policy_version TEXT NOT NULL DEFAULT ''''''''policy-v2'''''''' CHECK(policy_version=''''''''policy-v2''''''''),
 kind TEXT NOT NULL CHECK(kind IN (''''''''initial'''''''',''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''',''''''''channel'''''''',''''''''referrer'''''''',''''''''invitee'''''''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day), amount INTEGER NOT NULL,
 reference TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(telegram_id,generation,kind,reference),
 CHECK((kind IN (''''''''initial'''''''',''''''''thirty'''''''') AND amount=12) OR (kind IN (''''''''daily'''''''',''''''''first3'''''''') AND amount=3) OR (kind=''''''''weekly'''''''' AND amount=5) OR (kind=''''''''channel'''''''' AND amount=8) OR (kind=''''''''referrer'''''''' AND amount=14) OR (kind=''''''''invitee'''''''' AND amount=4))
)''''),(''''astra_reward_guard'''',''''trigger'''',''''CREATE TRIGGER astra_reward_guard BEFORE INSERT ON astra_reward_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day)
 OR NOT EXISTS(SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id) WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''initial'''''''' AND NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND mode=''''''''v2'''''''') THEN RAISE(ABORT,''''''''Initial reward requires a new policy profile'''''''') END;
 SELECT CASE WHEN NEW.kind IN (''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''') AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''''''Reward requires a policy day'''''''') END;
 SELECT CASE WHEN NEW.kind=''''''''first3'''''''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) THEN RAISE(ABORT,''''''''Three-day condition missing'''''''') END;
 SELECT CASE WHEN NEW.kind=''''''''weekly'''''''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(ABORT,''''''''Weekly condition missing'''''''') END;
 SELECT CASE WHEN NEW.kind=''''''''thirty'''''''' AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day<=NEW.day)<30 THEN RAISE(ABORT,''''''''Thirty distinct dates required'''''''') END;
 SELECT CASE WHEN NEW.kind=''''''''channel'''''''' AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN (''''''''referrer'''''''',''''''''invitee'''''''') AND NOT EXISTS(SELECT 1 FROM astra_referral_payouts p JOIN astra_referral_contracts c ON c.invitee=p.invitee WHERE c.generation=NEW.reference AND c.mode=''''''''v2'''''''' AND c.status IN (''''''''pending'''''''',''''''''eligible'''''''') AND''),(''astra_tarot30_complete_part_03'',''trigger'',12001,13626,'' ((NEW.kind=''''''''referrer'''''''' AND c.referrer=NEW.telegram_id) OR (NEW.kind=''''''''invitee'''''''' AND c.invitee=NEW.telegram_id))) THEN RAISE(ABORT,''''''''Referral payout missing'''''''') END;
 SELECT CASE WHEN NEW.claim_id<>''''''''reward:''''''''||NEW.generation||'''''''':''''''''||NEW.kind||'''''''':''''''''||NEW.reference OR NEW.reference IS NULL OR (NEW.kind IN (''''''''daily'''''''',''''''''weekly'''''''') AND NEW.reference<>NEW.day) OR (NEW.kind IN (''''''''initial'''''''',''''''''first3'''''''',''''''''thirty'''''''',''''''''channel'''''''') AND NEW.reference<>''''''''once'''''''') THEN RAISE(ABORT,''''''''Noncanonical reward key'''''''') END;
END''''),(''''astra_reward_immutable'''',''''trigger'''',''''CREATE TRIGGER astra_reward_immutable BEFORE UPDATE ON astra_reward_claims BEGIN SELECT RAISE(ABORT,''''''''Reward claim immutable''''''''); END''''),(''''astra_shell_erase'''',''''trigger'''',''''CREATE TRIGGER astra_shell_erase AFTER DELETE ON astra_users BEGIN
  DELETE FROM astra_shell_rewards WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_shell_reward_guard'''',''''trigger'''',''''CREATE TRIGGER astra_shell_reward_guard BEFORE INSERT ON astra_shell_rewards BEGIN
  SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id)
    THEN RAISE(ABORT,''''''''Reward requires a profile'''''''') END;
END''''),(''''astra_shell_rewards'''',''''table'''',''''CREATE TABLE astra_shell_rewards (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  code TEXT NOT NULL CHECK(code=''''''''gpt6''''''''),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(telegram_id,code)
)'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 3 mismatch'''') END;
END''),(''astra_tarot30_complete_part_04'',''trigger'',1,24930,''CREATE TRIGGER astra_tarot30_complete_part_04 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_tarot25_complete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_complete29 BEFORE UPDATE OF migration_done ON astra_tarot25_runtime29 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN OLD.migration_done=0 AND NEW.enabled<>0 THEN RAISE(ABORT,''''''''Tarot migration must complete OFF'''''''') END;
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''''''astra_tarot25_erase29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''''''''),(''''''''astra_tarot25_ledger_delete29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''''''''''''''tarot:v25'''''''''''''''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''''''''''Erase Tarot ledger with profile'''''''''''''''');END''''''''),(''''''''astra_tarot25_ledger_guard29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''''''''''''''tarot:v25'''''''''''''''' OR NEW.idempotency_key LIKE ''''''''''''''''tarot25:%'''''''''''''''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''''''''''''''Tarot ledger already exists'''''''''''''''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''''''''''''''tarot:v25'''''''''''''''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''''''''''''''tarot25:''''''''''''''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''''''''''''''Tarot ledger requires paid snapshot'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_ledger_update29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''''''''''''''tarot:v25'''''''''''''''' OR OLD.idempotency_key LIKE ''''''''''''''''tarot25:%'''''''''''''''' OR NEW.reason=''''''''''''''''tarot:v25'''''''''''''''' OR NEW.idempotency_key LIKE ''''''''''''''''tarot25:%'''''''''''''''' BEGIN SELECT RAISE(ABORT,''''''''''''''''Tarot ledger immutable'''''''''''''''');END''''''''),(''''''''astra_tarot25_offer_delete29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''''''''''Erase Tarot offers with profile'''''''''''''''');END''''''''),(''''''''astra_tarot25_offer_guard29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''''''''''''''open'''''''''''''''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''''''''''''''general'''''''''''''''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''''''''''''''Tarot offer gate/authority mismatch'''''''''''''''') END;
 SELECT CASE WHEN NEW.deck_version<>''''''''''''''''rws78-v1'''''''''''''''' OR NEW.engine_version<>''''''''''''''''tarot25-v1'''''''''''''''' OR NEW.spread_version<>''''''''''''''''tarot25-spreads-v1'''''''''''''''' OR NEW.snapshot_version<>''''''''''''''''tarot25-snapshot-v1'''''''''''''''' THEN RAISE(ABORT,''''''''''''''''Unsupported Tarot reader'''''''''''''''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.snapshot_version''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.deck_version''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.engine_version''''''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 13'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/8' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_14','trigger','CREATE TRIGGER astra_tarot31_complete_14 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_04'',''trigger'',4001,24930,''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.spread_version''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.spread_id''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.theme''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.text''''''''''''''''),'''''''''''''''''''''''''''''''')<>NEW.result THEN RAISE(ABORT,''''''''''''''''Tarot snapshot metadata mismatch'''''''''''''''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''''''''''''''$.created_at'''''''''''''''') IS NOT ''''''''''''''''text'''''''''''''''' OR length(json_extract(NEW.snapshot_json,''''''''''''''''$.created_at''''''''''''''''))<>24 OR strftime(''''''''''''''''%Y-%m-%dT%H:%M:%fZ'''''''''''''''',json_extract(NEW.snapshot_json,''''''''''''''''$.created_at''''''''''''''''),''''''''''''''''+0 days'''''''''''''''') IS NOT json_extract(NEW.snapshot_json,''''''''''''''''$.created_at'''''''''''''''') THEN RAISE(ABORT,''''''''''''''''Invalid snapshot UTC'''''''''''''''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''''''''''''''$.cards''''''''''''''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''''''''''''''$.interpretation.positions''''''''''''''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''''''''''''''$.card_id'''''''''''''''')) FROM json_each(NEW.snapshot_json,''''''''''''''''$.cards''''''''''''''''))<>NEW.size THEN RAISE(ABORT,''''''''''''''''Invalid Tarot draw size/duplicates'''''''''''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''''''''''''''$.cards'''''''''''''''') d WHERE coalesce(json_extract(d.value,''''''''''''''''$.card_id''''''''''''''''),'''''''''''''''''''''''''''''''') NOT IN(''''''''''''''''major-00'''''''''''''''',''''''''''''''''major-01'''''''''''''''',''''''''''''''''major-02'''''''''''''''',''''''''''''''''major-03'''''''''''''''',''''''''''''''''major-04'''''''''''''''',''''''''''''''''major-05'''''''''''''''',''''''''''''''''major-06'''''''''''''''',''''''''''''''''major-07'''''''''''''''',''''''''''''''''major-08'''''''''''''''',''''''''''''''''major-09'''''''''''''''',''''''''''''''''major-10'''''''''''''''',''''''''''''''''major-11'''''''''''''''',''''''''''''''''major-12'''''''''''''''',''''''''''''''''major-13'''''''''''''''',''''''''''''''''major-14'''''''''''''''',''''''''''''''''major-15'''''''''''''''',''''''''''''''''major-16'''''''''''''''',''''''''''''''''major-17'''''''''''''''',''''''''''''''''major-18'''''''''''''''',''''''''''''''''major-19'''''''''''''''',''''''''''''''''major-20'''''''''''''''',''''''''''''''''major-21'''''''''''''''',''''''''''''''''wands-ace'''''''''''''''',''''''''''''''''wands-02'''''''''''''''',''''''''''''''''wands-03'''''''''''''''',''''''''''''''''wands-04'''''''''''''''',''''''''''''''''wands-05'''''''''''''''',''''''''''''''''wands-06'''''''''''''''',''''''''''''''''wands-07'''''''''''''''',''''''''''''''''wands-08'''''''''''''''',''''''''''''''''wands-09'''''''''''''''',''''''''''''''''wands-10'''''''''''''''',''''''''''''''''wands-page'''''''''''''''',''''''''''''''''wands-knight'''''''''''''''',''''''''''''''''wands-queen'''''''''''''''',''''''''''''''''wands-king'''''''''''''''',''''''''''''''''cups-ace'''''''''''''''',''''''''''''''''cups-02'''''''''''''''',''''''''''''''''cups-03'''''''''''''''',''''''''''''''''cups-04'''''''''''''''',''''''''''''''''cups-05'''''''''''''''',''''''''''''''''cups-06'''''''''''''''',''''''''''''''''cups-07'''''''''''''''',''''''''''''''''cups-08'''''''''''''''',''''''''''''''''cups-09'''''''''''''''',''''''''''''''''cups-10'''''''''''''''',''''''''''''''''cups-page'''''''''''''''',''''''''''''''''cups-knight'''''''''''''''',''''''''''''''''cups-queen'''''''''''''''',''''''''''''''''cups-king'''''''''''''''',''''''''''''''''swords-ace'''''''''''''''',''''''''''''''''swords-02'''''''''''''''',''''''''''''''''swords-03'''''''''''''''',''''''''''''''''swords-04'''''''''''''''',''''''''''''''''swords-05'''''''''''''''',''''''''''''''''swords-06'''''''''''''''',''''''''''''''''swords-07'''''''''''''''',''''''''''''''''swords-08'''''''''''''''',''''''''''''''''swords-09'''''''''''''''',''''''''''''''''swords-10'''''''''''''''',''''''''''''''''swords-page'''''''''''''''',''''''''''''''''swords-knight'''''''''''''''',''''''''''''''''swords-queen'''''''''''''''',''''''''''''''''swords-king'''''''''''''''',''''''''''''''''pentacles-ace'''''''''''''''',''''''''''''''''pentacles-02'''''''''''''''',''''''''''''''''pentacles-03'''''''''''''''',''''''''''''''''pentacles-04'''''''''''''''',''''''''''''''''pentacles-05'''''''''''''''',''''''''''''''''pentacles-06'''''''''''''''',''''''''''''''''pentacles-07'''''''''''''''',''''''''''''''''pentacles-08'''''''''''''''',''''''''''''''''pentacles-09'''''''''''''''',''''''''''''''''pentacles-10'''''''''''''''',''''''''''''''''pentacles-page'''''''''''''''',''''''''''''''''pentacles-knight'''''''''''''''',''''''''''''''''pentacles-queen'''''''''''''''',''''''''''''''''pentacles-king'''''''''''''''') OR json_type(d.value,''''''''''''''''$.reversed'''''''''''''''') NOT IN(''''''''''''''''true'''''''''''''''',''''''''''''''''false'''''''''''''''') OR json_type(d.value,''''''''''''''''$.reversed'''''''''''''''') IS NULL
 OR coalesce(json_extract(d.value,''''''''''''''''$.position_id''''''''''''''''),'''''''''''''''''''''''''''''''')<>(SELECT json_extract(positions_json,''''''''''''''''$[''''''''''''''''||d.key||'''''''''''''''']'''''''''''''''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.interpretation.positions[''''''''''''''''||d.key||''''''''''''''''].card_id''''''''''''''''),'''''''''''''''''''''''''''''''')<>json_extract(d.value,''''''''''''''''$.card_id'''''''''''''''')
 OR coalesce(json_extract(NEW.snapshot_json,''''''''''''''''$.interpretation.positions[''''''''''''''''||d.key||''''''''''''''''].position_id''''''''''''''''),'''''''''''''''''''''''''''''''')<>json_extract(d.value,''''''''''''''''$.position_id'''''''''''''''')
 OR json_extract(NEW.snapshot_json,''''''''''''''''$.interpretation.positions[''''''''''''''''||d.key||''''''''''''''''].reversed'''''''''''''''') IS NOT json_extract(d.value,''''''''''''''''$.reversed'''''''''''''''')) THEN RAISE(ABORT,''''''''''''''''Forged Tarot draw'''''''''''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''''''''''''''$.question'''''''''''''''')=''''''''''''''''null'''''''''''''''' AND json_type(NEW.snapshot_json,''''''''''''''''$.question_consent'''''''''''''''')=''''''''''''''''false'''''''''''''''') OR
 (json_type(NEW.snapshot_json,''''''''''''''''$.question'''''''''''''''')=''''''''''''''''text'''''''''''''''' AND length(trim(json_extract(NEW.snapshot_json,''''''''''''''''$.question''''''''''''''''))) BETWEEN 1 AND 500 AND''),(''astra_tarot30_complete_part_04'',''trigger'',8001,24930,'' json_type(NEW.snapshot_json,''''''''''''''''$.question_consent'''''''''''''''')=''''''''''''''''true'''''''''''''''')
 ),0) OR json_type(NEW.snapshot_json,''''''''''''''''$.question'''''''''''''''') IS NULL OR json_type(NEW.snapshot_json,''''''''''''''''$.question_consent'''''''''''''''') IS NULL THEN RAISE(ABORT,''''''''''''''''Question consent missing'''''''''''''''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''''''''''''''$.question'''''''''''''''')=''''''''''''''''null'''''''''''''''' THEN json_extract(NEW.snapshot_json,''''''''''''''''$.interpretation.text'''''''''''''''') ELSE ''''''''''''''''Вопрос: ''''''''''''''''||json_extract(NEW.snapshot_json,''''''''''''''''$.question'''''''''''''''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''''''''''''''$.interpretation.text'''''''''''''''') END THEN RAISE(ABORT,''''''''''''''''Tarot text mismatch'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_offer_update29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''''''''''''''cancelled'''''''''''''''' OR OLD.status<>''''''''''''''''open'''''''''''''''' BEGIN SELECT RAISE(ABORT,''''''''''''''''Tarot offer immutable'''''''''''''''');END''''''''),(''''''''astra_tarot25_offers29'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''''''''''''''*[^a-f0-9]*''''''''''''''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''''''''''''''general'''''''''''''''',''''''''''''''''relations'''''''''''''''',''''''''''''''''work'''''''''''''''',''''''''''''''''choice'''''''''''''''',''''''''''''''''resources'''''''''''''''',''''''''''''''''self'''''''''''''''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''''''''''''''open'''''''''''''''' CHECK(status IN(''''''''''''''''open'''''''''''''''',''''''''''''''''cancelled'''''''''''''''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''''''''),(''''''''astra_tarot25_price_delete29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''''''''''Tarot price version immutable'''''''''''''''');END''''''''),(''''''''astra_tarot25_price_guard29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''''''''''''''tarot25-prices-proposal-v1'''''''''''''''' OR NOT((NEW.spread_id=''''''''''''''''basic-3'''''''''''''''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''''''''''''''general'''''''''''''''' AND NEW.positions_json=''''''''''''''''["situation","obstacle","advice"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''relations-3'''''''''''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''''''''''relations'''''''''''''''' AND NEW.positions_json=''''''''''''''''["self","between","care"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''work-3'''''''''''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''''''''''work'''''''''''''''' AND NEW.positions_json=''''''''''''''''["task","means","practice"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''choice-3'''''''''''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.t''),(''astra_tarot30_complete_part_04'',''trigger'',12001,24930,''heme=''''''''''''''''choice'''''''''''''''' AND NEW.positions_json=''''''''''''''''["criterion","tension","test"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''depth-5'''''''''''''''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''''''''''''''general'''''''''''''''' AND NEW.positions_json=''''''''''''''''["resource","barrier","tendency","step","integration"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''depth-7'''''''''''''''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''''''''''''''general'''''''''''''''' AND NEW.positions_json=''''''''''''''''["core","roots","inner","outer","obstacle","support","direction"]'''''''''''''''') OR (NEW.spread_id=''''''''''''''''celtic-10'''''''''''''''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''''''''''''''general'''''''''''''''' AND NEW.positions_json=''''''''''''''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''''''''''''''')) THEN RAISE(ABORT,''''''''''''''''Unsupported Tarot price'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_price_update29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''''''''''Tarot price version immutable'''''''''''''''');END''''''''),(''''''''astra_tarot25_prices29'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''''''''),(''''''''astra_tarot25_purchase_delete29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''''''''''Erase paid Tarot with profile'''''''''''''''');END''''''''),(''''''''astra_tarot25_purchase_guard29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''''''''''tarot25:''''''''''''''''||NEW.offer_id) THEN RAISE(ABORT,''''''''''''''''Tarot debit already recorded'''''''''''''''') END;
 SELECT CASE WHEN NEW.delivery<>''''''''''''''''pending'''''''''''''''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''''''''''''''open'''''''''''''''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''''''''''''''Tarot purchase authority/funds/gate mismatch'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_purchase_post29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''''''''''tarot25:''''''''''''''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''''''''''''''tarot:v25'''''''''''''''');
END''''''''),(''''''''astra_tarot25_purchase_update29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR''),(''astra_tarot30_complete_part_04'',''trigger'',16001,24930,'' NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''''''''''''''Paid Tarot snapshot immutable'''''''''''''''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''''''''''''''pending'''''''''''''''',''''''''''''''''retry'''''''''''''''',''''''''''''''''unknown'''''''''''''''',''''''''''''''''sent'''''''''''''''',''''''''''''''''rejected'''''''''''''''') AND NEW.delivery=''''''''''''''''sending'''''''''''''''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''''''''''''''sending'''''''''''''''' AND NEW.delivery IN(''''''''''''''''sent'''''''''''''''',''''''''''''''''retry'''''''''''''''',''''''''''''''''unknown'''''''''''''''',''''''''''''''''rejected'''''''''''''''',''''''''''''''''cancelled'''''''''''''''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''''''''''''''pending'''''''''''''''',''''''''''''''''retry'''''''''''''''',''''''''''''''''unknown'''''''''''''''',''''''''''''''''rejected'''''''''''''''') AND NEW.delivery=''''''''''''''''cancelled'''''''''''''''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''''''''''''''Invalid Tarot delivery transition'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_purchases29'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''''''''''''''pending'''''''''''''''' CHECK(delivery IN(''''''''''''''''pending'''''''''''''''',''''''''''''''''sending'''''''''''''''',''''''''''''''''sent'''''''''''''''',''''''''''''''''retry'''''''''''''''',''''''''''''''''unknown'''''''''''''''',''''''''''''''''rejected'''''''''''''''',''''''''''''''''cancelled'''''''''''''''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''''''''),(''''''''astra_tarot25_runtime29'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''''''''''tarot25-policy-v1'''''''''''''''' CHECK(version=''''''''''''''''tarot25-policy-v1''''''''''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''''''''''''''tarot25-prices-proposal-v1'''''''''''''''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''''''''),(''''''''astra_tarot25_runtime_delete29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''''''''''''''Tarot runtime required'''''''''''''''');END''''''''),(''''''''astra_tarot25_runtime_guard29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''''''''''''''Tarot migration must finish before enable'''''''''''''''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''''''''''''''Invalid Tarot runtime transition'''''''''''''''') END;
END''''''''),(''''''''astra_tarot25_runtime_insert29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''''''''),(''''''''astra_tarot25_runtime_revision29'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_ver''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 14'')END;END'),('astra_tarot31_complete_15','trigger','CREATE TRIGGER astra_tarot31_complete_15 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_04'',''trigger'',20001,24930,''sion<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''''''''),(''''''''idx_tarot25_offers29_owner'''''''',''''''''index'''''''',''''''''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''''''''),(''''''''idx_tarot25_purchases29_owner'''''''',''''''''index'''''''',''''''''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)'''''''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''''''Tarot29 definition mismatch'''''''') END;
 SELECT CASE WHEN (WITH expected(price_version,spread_id,size,price,theme,positions_json) AS (VALUES (''''''''tarot25-prices-proposal-v1'''''''',''''''''basic-3'''''''',3,5,''''''''general'''''''',''''''''["situation","obstacle","advice"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''relations-3'''''''',3,8,''''''''relations'''''''',''''''''["self","between","care"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''work-3'''''''',3,8,''''''''work'''''''',''''''''["task","means","practice"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''choice-3'''''''',3,8,''''''''choice'''''''',''''''''["criterion","tension","test"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''depth-5'''''''',5,14,''''''''general'''''''',''''''''["resource","barrier","tendency","step","integration"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''depth-7'''''''',7,21,''''''''general'''''''',''''''''["core","roots","inner","outer","obstacle","support","direction"]''''''''),(''''''''tarot25-prices-proposal-v1'''''''',''''''''celtic-10'''''''',10,32,''''''''general'''''''',''''''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''''''')) SELECT count(*) FROM expected e LEFT JOIN astra_tarot25_prices29 t USING(price_version,spread_id) WHERE t.size IS NOT e.size OR t.price IS NOT e.price OR t.theme IS NOT e.theme OR t.positions_json IS NOT e.positions_json)>0 THEN RAISE(ABORT,''''''''Tarot29 price data mismatch'''''''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_consent_runtime28 WHERE singleton=1 AND migration_done=1) OR NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND migration_done=1) OR (SELECT count(*) FROM astra_tarot25_prices29)<>7 THEN RAISE(ABORT,''''''''Tarot29 prerequisites incomplete'''''''') END;
END''''),(''''astra_tarot25_erase29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_tarot25_ledger_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase Tarot ledger with profile'''''''');END''''),(''''astra_tarot25_ledger_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''''''Tarot ledger already exists'''''''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''''''tarot:v25'''''''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''''''tarot25:''''''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''''''Tarot ledger requires paid snapshot'''''''') END;
END''''),(''''astra_tarot25_ledger_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' OR OLD.idempotency_key LIKE ''''''''tarot25:%'''''''' OR NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot ledger immutable'''''''');END''''),(''''astra_tarot25_offer_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_wall''),(''astra_tarot30_complete_part_04'',''trigger'',24001,24930,''et_ledger WHERE idempotency_key=''''''''tarot25:''''''''||OLD.offer_id) OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_claims c JOIN astra_tarot30_cleanup_runs r ON r.token=c.token JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_user_policy p ON p.telegram_id=OLD.telegram_id WHERE c.offer_id=OLD.offer_id AND c.telegram_id=OLD.telegram_id AND c.generation=OLD.generation AND p.generation=OLD.generation AND c.created_at=OLD.created_at AND c.expires_at=OLD.expires_at AND c.status=OLD.status AND OLD.expires_at+s.retention_seconds<=unixepoch() AND s.cleanup_enabled=1 AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision) THEN RAISE(ABORT,''''''''DRAFT_DELETE_REQUIRES_CLEANUP_UNPAID_PROOF'''''''') END;
END'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 4 mismatch'''') END;
END''),(''astra_tarot30_complete_part_05'',''trigger'',1,28221,''CREATE TRIGGER astra_tarot30_complete_part_05 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_tarot25_offer_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''''''open'''''''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''''''general'''''''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''''''Tarot offer gate/authority mismatch'''''''') END;
 SELECT CASE WHEN NEW.deck_version<>''''''''rws78-v1'''''''' OR NEW.engine_version<>''''''''tarot25-v1'''''''' OR NEW.spread_version<>''''''''tarot25-spreads-v1'''''''' OR NEW.snapshot_version<>''''''''tarot25-snapshot-v1'''''''' THEN RAISE(ABORT,''''''''Unsupported Tarot reader'''''''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''''''$.snapshot_version''''''''),'''''''''''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.deck_version''''''''),'''''''''''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.engine_version''''''''),'''''''''''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_version''''''''),'''''''''''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_id''''''''),'''''''''''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''''''$.theme''''''''),'''''''''''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''''''$.text''''''''),'''''''''''''''')<>NEW.result THEN RAISE(ABORT,''''''''Tarot snapshot metadata mismatch'''''''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''''''$.created_at'''''''') IS NOT ''''''''text'''''''' OR length(json_extract(NEW.snapshot_json,''''''''$.created_at''''''''))<>24 OR strftime(''''''''%Y-%m-%dT%H:%M:%fZ'''''''',json_extract(NEW.snapshot_json,''''''''$.created_at''''''''),''''''''+0 days'''''''') IS NOT json_extract(NEW.snapshot_json,''''''''$.created_at'''''''') THEN RAISE(ABORT,''''''''Invalid snapshot UTC'''''''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''''''$.cards''''''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''''''$.interpretation.positions''''''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''''''$.card_id'''''''')) FROM json_each(NEW.snapshot_json,''''''''$.cards''''''''))<>NEW.size THEN RAISE(ABORT,''''''''Invalid Tarot draw size/duplicates'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''''''$.cards'''''''') d WHERE coalesce(json_extract(d.value,''''''''$.card_id''''''''),'''''''''''''''') NOT IN(''''''''major-00'''''''',''''''''major-01'''''''',''''''''major-02'''''''',''''''''major-03'''''''',''''''''major-04'''''''',''''''''major-05'''''''',''''''''major-06'''''''',''''''''major-07'''''''',''''''''major-08'''''''',''''''''major-09'''''''',''''''''major-10'''''''',''''''''major-11'''''''',''''''''major-12'''''''',''''''''major-13'''''''',''''''''major-14'''''''',''''''''major-15'''''''',''''''''major-16'''''''',''''''''major-17'''''''',''''''''major-18'''''''',''''''''major-19'''''''',''''''''major-20'''''''',''''''''major-21'''''''',''''''''wands-ace'''''''',''''''''wands-02'''''''',''''''''wands-03'''''''',''''''''wands-04'''''''',''''''''wands-05'''''''',''''''''wands-06'''''''',''''''''wands-07'''''''',''''''''wands-08'''''''',''''''''wands-09'''''''',''''''''wands-10'''''''',''''''''wands-page'''''''',''''''''wands-knight'''''''',''''''''wands-queen'''''''',''''''''wands-king'''''''',''''''''cups-ace'''''''',''''''''cups-02'''''''',''''''''cups-03'''''''',''''''''cups-04'''''''',''''''''cups-05'''''''',''''''''cups-06'''''''',''''''''cups-07'''''''',''''''''cups-08'''''''',''''''''cups-09'''''''',''''''''cups-10'''''''',''''''''cups-page'''''''',''''''''cups-knight'''''''',''''''''cups-queen'''''''',''''''''cups-king'''''''',''''''''swords-ace'''''''',''''''''swords-02'''''''',''''''''swords-03'''''''',''''''''swords-04'''''''',''''''''swords-05'''''''',''''''''swords-06'''''''',''''''''swords-07'''''''',''''''''swords-08'''''''',''''''''swords-09'''''''',''''''''swords-10'''''''',''''''''swords-page'''''''',''''''''swords-knight'''''''',''''''''swords-queen'''''''',''''''''swords-king'''''''',''''''''pentacles-ace'''''''',''''''''pentacles-02'''''''',''''''''pentacles-03'''''''',''''''''pentacles-04'''''''',''''''''pentacles-05'''''''',''''''''pentacles-06'''''''',''''''''pentacles-07'''''''',''''''''pentacles-08'''''''',''''''''pentacles-09'''''''',''''''''pentacles-10'''''''',''''''''penta''),(''astra_tarot30_complete_part_05'',''trigger'',4001,28221,''cles-page'''''''',''''''''pentacles-knight'''''''',''''''''pentacles-queen'''''''',''''''''pentacles-king'''''''') OR json_type(d.value,''''''''$.reversed'''''''') NOT IN(''''''''true'''''''',''''''''false'''''''') OR json_type(d.value,''''''''$.reversed'''''''') IS NULL
 OR coalesce(json_extract(d.value,''''''''$.position_id''''''''),'''''''''''''''')<>(SELECT json_extract(positions_json,''''''''$[''''''''||d.key||'''''''']'''''''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].card_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.card_id'''''''')
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].position_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.position_id'''''''')
 OR json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].reversed'''''''') IS NOT json_extract(d.value,''''''''$.reversed'''''''')) THEN RAISE(ABORT,''''''''Forged Tarot draw'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''false'''''''') OR
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''text'''''''' AND length(trim(json_extract(NEW.snapshot_json,''''''''$.question''''''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''true'''''''')
 ),0) OR json_type(NEW.snapshot_json,''''''''$.question'''''''') IS NULL OR json_type(NEW.snapshot_json,''''''''$.question_consent'''''''') IS NULL THEN RAISE(ABORT,''''''''Question consent missing'''''''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' THEN json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') ELSE ''''''''Вопрос: ''''''''||json_extract(NEW.snapshot_json,''''''''$.question'''''''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') END THEN RAISE(ABORT,''''''''Tarot text mismatch'''''''') END;
END''''),(''''astra_tarot25_offer_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''''''cancelled'''''''' OR OLD.status<>''''''''open'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot offer immutable'''''''');END''''),(''''astra_tarot25_offers29'''',''''table'''',''''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''''''*[^a-f0-9]*''''''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''''''general'''''''',''''''''relations'''''''',''''''''work'''''''',''''''''choice'''''''',''''''''resources'''''''',''''''''self'''''''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''''''open'''''''' CHECK(status IN(''''''''open'''''''',''''''''cancelled'''''''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN''),(''astra_tarot30_complete_part_05'',''trigger'',8001,28221,'' KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''''),(''''astra_tarot25_price_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_price_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''''''tarot25-prices-proposal-v1'''''''' OR NOT((NEW.spread_id=''''''''basic-3'''''''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["situation","obstacle","advice"]'''''''') OR (NEW.spread_id=''''''''relations-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''relations'''''''' AND NEW.positions_json=''''''''["self","between","care"]'''''''') OR (NEW.spread_id=''''''''work-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''work'''''''' AND NEW.positions_json=''''''''["task","means","practice"]'''''''') OR (NEW.spread_id=''''''''choice-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''choice'''''''' AND NEW.positions_json=''''''''["criterion","tension","test"]'''''''') OR (NEW.spread_id=''''''''depth-5'''''''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["resource","barrier","tendency","step","integration"]'''''''') OR (NEW.spread_id=''''''''depth-7'''''''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["core","roots","inner","outer","obstacle","support","direction"]'''''''') OR (NEW.spread_id=''''''''celtic-10'''''''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''''''')) THEN RAISE(ABORT,''''''''Unsupported Tarot price'''''''') END;
END''''),(''''astra_tarot25_price_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_prices29'''',''''table'''',''''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''''),(''''astra_tarot25_purchase_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase paid Tarot with profile'''''''');END''''),(''''astra_tarot25_purchase_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''tarot25:''''''''||NEW.offer_id) THEN RAISE(ABORT,''''''''Tarot debit already recorded'''''''') END;
 SELECT CASE WHEN NEW.delivery<>''''''''pending'''''''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''''''open'''''''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.re''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 15'')END;END'),('astra_tarot31_complete_16','trigger','CREATE TRIGGER astra_tarot31_complete_16 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_05'',''trigger'',12001,28221,''vision=o.policy_revision) THEN RAISE(ABORT,''''''''Tarot purchase authority/funds/gate mismatch'''''''') END;
END''''),(''''astra_tarot25_purchase_post29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''tarot25:''''''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''''''tarot:v25'''''''');
END''''),(''''astra_tarot25_purchase_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''''''Paid Tarot snapshot immutable'''''''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''sent'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''sending'''''''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''''''sending'''''''' AND NEW.delivery IN(''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''cancelled'''''''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''''''Invalid Tarot delivery transition'''''''') END;
END''''),(''''astra_tarot25_purchases29'''',''''table'''',''''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN(''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''''),(''''astra_tarot25_runtime29'''',''''table'''',''''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''tarot25-policy-v1'''''''' CHECK(version=''''''''tarot25-policy-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''''''tarot25-prices-proposal-v1'''''''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''''),(''''astra_tarot25_runtime_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''''''Tarot runtime required'''''''');END''''),(''''astra_tarot25_runtime_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''''''Tarot migration m''),(''astra_tarot30_complete_part_05'',''trigger'',16001,28221,''ust finish before enable'''''''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''''''Invalid Tarot runtime transition'''''''') END;
END''''),(''''astra_tarot25_runtime_insert29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''''),(''''astra_tarot25_runtime_revision29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''''),(''''astra_tarot30_binding_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_binding_delete BEFORE DELETE ON astra_tarot30_bindings WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase draft binding with profile'''''''');END''''),(''''astra_tarot30_binding_guard'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_binding_guard BEFORE INSERT ON astra_tarot30_bindings BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day AND subject<>NEW.subject) THEN RAISE(ABORT,''''''''DRAFT_SUBJECT_MISMATCH'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot30_policy r ON r.singleton=1 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.write_enabled=1) THEN RAISE(ABORT,''''''''DRAFT_BINDING_AUTHORITY'''''''') END;
END''''),(''''astra_tarot30_binding_seed'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_binding_seed AFTER INSERT ON astra_tarot30_bindings BEGIN
 INSERT INTO astra_tarot30_quota(day,subject,used)SELECT NEW.day,NEW.subject,max(coalesce((SELECT used FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject),0),count(*)) FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND original=1 AND created_at>=unixepoch(NEW.day||''''''''T00:00:00'''''''')-10800 AND created_at<unixepoch(NEW.day||''''''''T00:00:00'''''''')+75600 ON CONFLICT(day,subject)DO UPDATE SET used=max(used,excluded.used);
END''''),(''''astra_tarot30_binding_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_binding_update BEFORE UPDATE ON astra_tarot30_bindings BEGIN SELECT RAISE(ABORT,''''''''Draft binding immutable'''''''');END''''),(''''astra_tarot30_bindings'''',''''table'''',''''CREATE TABLE astra_tarot30_bindings(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,day TEXT NOT NULL REFERENCES astra_tarot30_days(day),subject TEXT NOT NULL CHECK(length(subject)=64 AND subject NOT GLOB ''''''''*[^a-f0-9]*''''''''),PRIMARY KEY(telegram_id,generation,day))''''),(''''astra_tarot30_claim_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_claim_delete BEFORE DELETE ON astra_tarot30_cleanup_claims WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) BEGIN SELECT RAISE(ABORT,''''''''Cleanup claim requires atomic erase'''''''');END''''),(''''astra_tarot30_claim_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_claim_update BEFORE UPDATE ON astra_tarot30_cleanup_claims BEGIN SELECT RAISE(ABORT,''''''''Cleanup claim immutable'''''''');END''''),(''''astra_tarot30_cleanup_claim'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_cleanup_claim BEFORE INSERT ON astra_tarot30_cleanup_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot25_offers29 o ON o.offer_id=NEW.offer_id JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u''),(''astra_tarot30_complete_part_05'',''trigger'',20001,28221,''.telegram_id WHERE r.token=NEW.token AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.created_at=NEW.created_at AND o.expires_at=NEW.expires_at AND o.status=NEW.status AND o.expires_at+s.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''tarot25:''''''''||o.offer_id) AND(SELECT count(*) FROM astra_tarot30_cleanup_claims WHERE token=r.token)<r.batch_limit) THEN RAISE(ABORT,''''''''DRAFT_CLEANUP_CLAIM_REFUSED'''''''') END;
END''''),(''''astra_tarot30_cleanup_claims'''',''''table'''',''''CREATE TABLE astra_tarot30_cleanup_claims(offer_id TEXT PRIMARY KEY NOT NULL,token TEXT NOT NULL REFERENCES astra_tarot30_cleanup_runs(token),telegram_id INTEGER NOT NULL,generation TEXT NOT NULL,created_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,status TEXT NOT NULL)''''),(''''astra_tarot30_cleanup_runs'''',''''table'''',''''CREATE TABLE astra_tarot30_cleanup_runs(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''''''''*[^a-f0-9]*''''''''),revision INTEGER NOT NULL,retention_seconds INTEGER NOT NULL,batch_limit INTEGER NOT NULL CHECK(typeof(batch_limit)=''''''''integer'''''''' AND batch_limit BETWEEN 1 AND 20),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted_count INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted_count)=''''''''integer'''''''' AND deleted_count BETWEEN 0 AND 20),payload_bytes INTEGER NOT NULL DEFAULT 0 CHECK(typeof(payload_bytes)=''''''''integer'''''''' AND payload_bytes>=0),quota_deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(quota_deleted)=''''''''integer'''''''' AND quota_deleted BETWEEN 0 AND 20))''''),(''''astra_tarot30_day_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_day_delete BEFORE DELETE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''''''Draft day proof immutable'''''''');END''''),(''''astra_tarot30_day_insert'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_day_insert BEFORE INSERT ON astra_tarot30_days BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day AND key_fingerprint<>NEW.key_fingerprint) THEN RAISE(ABORT,''''''''DRAFT_KEY_CHANGED_TODAY'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') THEN RAISE(ABORT,''''''''DRAFT_CLOCK_MISMATCH'''''''') END;
END''''),(''''astra_tarot30_day_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_day_update BEFORE UPDATE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''''''Draft day key immutable'''''''');END''''),(''''astra_tarot30_days'''',''''table'''',''''CREATE TABLE astra_tarot30_days(day TEXT PRIMARY KEY NOT NULL CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''') IS day),key_fingerprint TEXT NOT NULL CHECK(length(key_fingerprint)=64 AND key_fingerprint NOT GLOB ''''''''*[^a-f0-9]*''''''''))''''),(''''astra_tarot30_erase'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot30_requests WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot30_bindings WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_tarot30_gate'''',''''table'''',''''CREATE TABLE astra_tarot30_gate(ok INTEGER NOT NULL CHECK(ok=1))''''),(''''astra_tarot30_offer_admission'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_offer_admission BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR(telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=1 AND migration_done=1 AND write_enabled=1) THEN RAISE(ABORT,''''''''DRAFT_STORAGE_DISABLED'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN RAISE(A''),(''astra_tarot30_complete_part_05'',''trigger'',24001,28221,''BORT,''''''''DRAFT_REQUEST_SEEN'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 o WHERE o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.policy_revision=NEW.policy_revision AND o.price_version=NEW.price_version AND o.status=''''''''open'''''''' AND o.expires_at>unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''''''''DRAFT_REUSE_WINNER'''''''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_tarot30_quota q ON q.day=b.day AND q.subject=b.subject JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.telegram_id=NEW.telegram_id AND b.generation=NEW.generation AND p.generation=b.generation AND b.day=date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') AND q.used<(SELECT daily_limit FROM astra_tarot30_policy)) THEN RAISE(ABORT,''''''''DRAFT_DAILY_LIMIT'''''''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''''''$.question'''''''') IS NOT ''''''''null'''''''' OR json_type(NEW.snapshot_json,''''''''$.question_consent'''''''') IS NOT ''''''''false'''''''' THEN RAISE(ABORT,''''''''DRAFT_QUESTIONS_DISABLED'''''''') END;
 SELECT CASE WHEN (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+2*(length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''''''''DRAFT_STORAGE_SOFT_CAP'''''''') END;
END''''),(''''astra_tarot30_offer_erased'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_offer_erased AFTER DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 UPDATE astra_tarot30_cleanup_runs SET deleted_count=deleted_count+1,payload_bytes=payload_bytes+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)) WHERE token=(SELECT token FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id);
 DELETE FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id;
END''''),(''''astra_tarot30_offer_post'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_offer_post AFTER INSERT ON astra_tarot25_offers29 BEGIN
 UPDATE astra_tarot30_quota SET used=used+1 WHERE day=date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') AND subject=(SELECT subject FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours''''''''));
 INSERT INTO astra_tarot30_requests VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme,NEW.created_at,1);
END''''),(''''astra_tarot30_policy'''',''''table'''',''''CREATE TABLE astra_tarot30_policy(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''tarot30-local-proposal-v1'''''''' CHECK(version=''''''''tarot30-local-proposal-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),write_enabled INTEGER NOT NULL DEFAULT 0 CHECK(write_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),
 retention_seconds INTEGER NOT NULL DEFAULT 86400 CHECK(typeof(retention_seconds)=''''''''integer'''''''' AND retention_seconds BETWEEN 3600 AND 2592000),daily_limit INTEGER NOT NULL DEFAULT 3 CHECK(typeof(daily_limit)=''''''''integer'''''''' AND daily_limit BETWEEN 1 AND 10000),
 batch_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(batch_limit)=''''''''integer'''''''' AND batch_limit BETWEEN 1 AND 20),soft_cap_bytes INTEGER NOT NULL DEFAULT 350000000 CHECK(typeof(soft_cap_bytes)=''''''''integer'''''''' AND soft_cap_bytes BETWEEN 1048576 AND 450000000),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''''''''integer'''''''' AND revision>=0)
)''''),(''''astra_tarot30_policy_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_policy_delete BEFORE DELETE ON astra_tarot30_policy BEGIN SELECT RAISE(ABORT,''''''''Retention policy required'''''''');END''''),(''''astra_tarot30_policy_insert'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_policy_insert BEFORE INSERT ON astra_tarot30_policy WHEN EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNO''),(''astra_tarot30_complete_part_05'',''trigger'',28001,28221,''RE);END'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 5 mismatch'''') END;
END''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 16'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/9' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_17','trigger','CREATE TRIGGER astra_tarot31_complete_17 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_06'',''trigger'',1,17019,''CREATE TRIGGER astra_tarot30_complete_part_06 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_tarot30_policy_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_policy_update BEFORE UPDATE ON astra_tarot30_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR (OLD.migration_done=1 AND NEW.migration_done<>1) OR NEW.revision<OLD.revision OR ((NEW.write_enabled=1 OR NEW.cleanup_enabled=1) AND NEW.migration_done<>1) THEN RAISE(ABORT,''''''''Invalid retention policy transition'''''''') END;
 SELECT CASE WHEN (NEW.retention_seconds<>OLD.retention_seconds OR NEW.daily_limit<>OLD.daily_limit OR NEW.batch_limit<>OLD.batch_limit OR NEW.soft_cap_bytes<>OLD.soft_cap_bytes) AND (OLD.write_enabled=1 OR OLD.cleanup_enabled=1 OR NEW.write_enabled=1 OR NEW.cleanup_enabled=1 OR NEW.revision<>OLD.revision+1) THEN RAISE(ABORT,''''''''Close storage gates and revise policy before changes'''''''') END;
END''''),(''''astra_tarot30_quota'''',''''table'''',''''CREATE TABLE astra_tarot30_quota(day TEXT NOT NULL,subject TEXT NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''''''''integer'''''''' AND used>=0),PRIMARY KEY(day,subject))''''),(''''astra_tarot30_quota_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_quota_delete BEFORE DELETE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN OLD.day>=date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND r.deleted_count+r.quota_deleted<r.batch_limit) THEN RAISE(ABORT,''''''''Draft quota cleanup not authorized'''''''') END;
END''''),(''''astra_tarot30_quota_erased'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_quota_erased AFTER DELETE ON astra_tarot30_quota BEGIN
 UPDATE astra_tarot30_cleanup_runs SET quota_deleted=quota_deleted+1 WHERE finished_at=0 AND started_at=unixepoch();
END''''),(''''astra_tarot30_quota_insert'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_quota_insert BEFORE INSERT ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject AND used>NEW.used) THEN RAISE(ABORT,''''''''Draft quota cannot reset'''''''') END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.day=NEW.day AND b.subject=NEW.subject AND p.generation=b.generation) THEN RAISE(ABORT,''''''''DRAFT_QUOTA_AUTHORITY'''''''') END;
END''''),(''''astra_tarot30_quota_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_quota_update BEFORE UPDATE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN NEW.day<>OLD.day OR NEW.subject<>OLD.subject OR NEW.used<OLD.used OR NEW.day<>date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') THEN RAISE(ABORT,''''''''Draft quota cannot reset'''''''') END;
END''''),(''''astra_tarot30_request_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_request_delete BEFORE DELETE ON astra_tarot30_requests WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase draft request proofs with profile'''''''');END''''),(''''astra_tarot30_request_guard'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_request_guard BEFORE INSERT ON astra_tarot30_requests WHEN(SELECT migration_done FROM astra_tarot30_policy)=1 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND request_key=NEW.request_key AND update_id=NEW.update_id AND offer_id=NEW.offer_id AND spread_id=NEW.spread_id AND theme=NEW.theme) THEN RAISE(IGNORE) ELSE RAISE(ABORT,''''''''DRAFT_REQUEST_SEEN'''''''') END END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_''),(''astra_tarot30_complete_part_06'',''trigger'',4001,17019,''users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.status=''''''''open'''''''' AND o.expires_at>unixepoch() AND o.policy_revision=(SELECT revision FROM astra_tarot25_runtime29 WHERE singleton=1) AND o.price_version=(SELECT price_version FROM astra_tarot25_runtime29 WHERE singleton=1) AND NEW.created_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE migration_done=1 AND write_enabled=1) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''''''''DRAFT_REQUEST_AUTHORITY'''''''') END;
 SELECT CASE WHEN NEW.original=1 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id AND request_key=NEW.request_key AND update_id=NEW.update_id) THEN RAISE(ABORT,''''''''DRAFT_REQUEST_ORIGINAL'''''''') END;
 SELECT CASE WHEN (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+8192>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''''''''DRAFT_STORAGE_SOFT_CAP'''''''') END;
END''''),(''''astra_tarot30_request_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_request_update BEFORE UPDATE ON astra_tarot30_requests BEGIN SELECT RAISE(ABORT,''''''''Draft request proof immutable'''''''');END''''),(''''astra_tarot30_requests'''',''''table'''',''''CREATE TABLE astra_tarot30_requests(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),offer_id TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,created_at INTEGER NOT NULL,original INTEGER NOT NULL CHECK(original IN(0,1)),PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))''''),(''''astra_tarot30_run_delete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_run_delete BEFORE DELETE ON astra_tarot30_cleanup_runs BEGIN SELECT RAISE(ABORT,''''''''Cleanup aggregate proof immutable'''''''');END''''),(''''astra_tarot30_run_execute'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_run_execute AFTER INSERT ON astra_tarot30_cleanup_runs BEGIN
 INSERT INTO astra_tarot30_cleanup_claims SELECT o.offer_id,NEW.token,o.telegram_id,o.generation,o.created_at,o.expires_at,o.status FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=o.generation WHERE o.expires_at<=unixepoch()-NEW.retention_seconds AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''tarot25:''''''''||o.offer_id) ORDER BY o.expires_at,o.offer_id LIMIT NEW.batch_limit;
 DELETE FROM astra_tarot25_offers29 WHERE offer_id IN(SELECT offer_id FROM astra_tarot30_cleanup_claims WHERE token=NEW.token);
 DELETE FROM astra_tarot30_quota WHERE(day,subject)IN(SELECT day,subject FROM astra_tarot30_quota WHERE day<date(unixepoch(),''''''''unixepoch'''''''',''''''''+3 hours'''''''') ORDER BY day,subject LIMIT(SELECT batch_limit-deleted_count FROM astra_tarot30_cleanup_runs WHERE token=NEW.token));
 UPDATE astra_tarot30_cleanup_runs SET finished_at=unixepoch() WHERE token=NEW.token;
END''''),(''''astra_tarot30_run_insert'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_run_insert BEFORE INSERT ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token AND(revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds OR batch_limit<>NEW.batch_limit)) THEN RAISE(ABORT,''''''''DRAFT_CLEANUP_TOKEN_MISMATCH'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.finished_at<>0 OR NEW.deleted_count<>0 OR NEW.payload_bytes<>0 OR NEW.quota_deleted<>0 OR NEW.started_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot30_policy ''),(''astra_tarot30_complete_part_06'',''trigger'',8001,17019,''WHERE singleton=1 AND migration_done=1 AND cleanup_enabled=1 AND revision=NEW.revision AND retention_seconds=NEW.retention_seconds AND NEW.batch_limit<=batch_limit) THEN RAISE(ABORT,''''''''DRAFT_CLEANUP_DISABLED_OR_MISMATCH'''''''') END;
END''''),(''''astra_tarot30_run_update'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_run_update BEFORE UPDATE ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.batch_limit<>OLD.batch_limit OR NEW.started_at<>OLD.started_at OR NEW.deleted_count<OLD.deleted_count OR NEW.payload_bytes<OLD.payload_bytes OR NEW.quota_deleted<OLD.quota_deleted OR NEW.deleted_count+NEW.quota_deleted>NEW.batch_limit OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch()) THEN RAISE(ABORT,''''''''Cleanup run immutable or invalid'''''''') END;
END''''),(''''astra_tarot_erase26'''',''''trigger'''',''''CREATE TRIGGER astra_tarot_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot_purchases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot_offers26 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_tarot_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_tarot_guard26 BEFORE INSERT ON astra_tarot_purchases26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot_offers26 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=p.generation AND o.price=NEW.price AND u.balance>=NEW.price) THEN RAISE(IGNORE) END;
END''''),(''''astra_tarot_immutable26'''',''''trigger'''',''''CREATE TRIGGER astra_tarot_immutable26 BEFORE UPDATE ON astra_tarot_purchases26 WHEN NEW.offer_id<>OLD.offer_id OR NEW.telegram_id<>OLD.telegram_id OR NEW.price<>OLD.price OR NEW.result<>OLD.result OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''''''Paid Tarot immutable''''''''); END''''),(''''astra_tarot_offers26'''',''''table'''',''''CREATE TABLE astra_tarot_offers26 (
 offer_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,
 price INTEGER NOT NULL DEFAULT 5 CHECK(price=5),created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,UNIQUE(telegram_id,generation,request_key)
)''''),(''''astra_tarot_post26'''',''''trigger'''',''''CREATE TRIGGER astra_tarot_post26 AFTER INSERT ON astra_tarot_purchases26 BEGIN
 UPDATE astra_users SET balance=balance-5 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''tarot26:''''''''||NEW.offer_id,NEW.telegram_id,-5,''''''''tarot:v2'''''''');
END''''),(''''astra_tarot_purchases26'''',''''table'''',''''CREATE TABLE astra_tarot_purchases26 (
 offer_id TEXT PRIMARY KEY REFERENCES astra_tarot_offers26(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 price INTEGER NOT NULL CHECK(price=5),result TEXT NOT NULL CHECK(length(trim(result))>0),delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN(''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''')),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_tarot_requests'''',''''table'''',''''CREATE TABLE astra_tarot_requests (
  request_key TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  operation_id TEXT NOT NULL
)''''),(''''astra_update_jobs'''',''''table'''',''''CREATE TABLE astra_update_jobs (
  update_id INTEGER PRIMARY KEY,
  telegram_id INTEGER,
  status TEXT NOT NULL DEFAULT ''''''''working'''''''' CHECK(status IN (''''''''working'''''''',''''''''done'''''''')),
  lease TEXT NOT NULL,
  lease_until INTEGER NOT NULL,
  notification_target INTEGER,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_user_policy'''',''''table'''',''''CREATE TABLE astra_user_policy (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''''''legacy'''''''',''''''''v2'''''''')), registered_day TE''),(''astra_tarot30_complete_part_06'',''trigger'',12001,17019,''XT NOT NULL
)''''),(''''astra_users'''',''''table'''',''''CREATE TABLE astra_users (
  telegram_id INTEGER PRIMARY KEY,
  zodiac TEXT,
  balance INTEGER NOT NULL DEFAULT 2 CHECK (balance >= 0),
  referrer_id INTEGER,
  referral_rewarded INTEGER NOT NULL DEFAULT 0,
  channel_rewarded INTEGER NOT NULL DEFAULT 0,
  notifications_enabled INTEGER NOT NULL DEFAULT 1,
  last_gift_day TEXT,
  last_broadcast_day TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''astra_wallet_ledger'''',''''table'''',''''CREATE TABLE astra_wallet_ledger (
  idempotency_key TEXT PRIMARY KEY,
  operation_id TEXT UNIQUE REFERENCES astra_operations(operation_id) ON DELETE CASCADE,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  delta INTEGER NOT NULL,
  reason TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''''),(''''idx_astra_broadcast'''',''''index'''',''''CREATE INDEX idx_astra_broadcast
  ON astra_users (notifications_enabled, last_broadcast_day, telegram_id)''''),(''''idx_astra_jobs_owner'''',''''index'''',''''CREATE INDEX idx_astra_jobs_owner ON astra_update_jobs(telegram_id)''''),(''''idx_astra_ledger_history'''',''''index'''',''''CREATE INDEX idx_astra_ledger_history
 ON astra_wallet_ledger(telegram_id,created_at DESC,idempotency_key DESC)''''),(''''idx_astra_ledger_owner'''',''''index'''',''''CREATE INDEX idx_astra_ledger_owner ON astra_wallet_ledger(telegram_id)''''),(''''idx_astra_ops_owner'''',''''index'''',''''CREATE INDEX idx_astra_ops_owner ON astra_operations(telegram_id, reason, delivery)''''),(''''idx_astra_tarot_requests_owner'''',''''index'''',''''CREATE INDEX idx_astra_tarot_requests_owner ON astra_tarot_requests(telegram_id)''''),(''''idx_bonus_awards26_owner'''',''''index'''',''''CREATE INDEX idx_bonus_awards26_owner ON astra_bonus_awards26(telegram_id,kind,day)''''),(''''idx_bonus_fences26_expiry'''',''''index'''',''''CREATE INDEX idx_bonus_fences26_expiry ON astra_bonus_fences26(expires_at)''''),(''''idx_broadcast_jobs_day03'''',''''index'''',''''CREATE INDEX idx_broadcast_jobs_day03 ON astra_broadcast_jobs(day,telegram_id)''''),(''''idx_broadcast_outbox03_due'''',''''index'''',''''CREATE INDEX idx_broadcast_outbox03_due ON astra_broadcast_outbox03(day,state,not_before,telegram_id)''''),(''''idx_consent28_active'''',''''index'''',''''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''''),(''''idx_consent28_pending'''',''''index'''',''''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL''''),(''''idx_forecast_daily_day'''',''''index'''',''''CREATE INDEX idx_forecast_daily_day ON astra_forecast_daily(day)''''),(''''idx_forecast_unlocks_day'''',''''index'''',''''CREATE INDEX idx_forecast_unlocks_day ON astra_forecast_unlocks(day)''''),(''''idx_payment_orders26_owner'''',''''index'''',''''CREATE INDEX idx_payment_orders26_owner ON astra_payment_orders26(payer_id,created_at DESC,order_id DESC)''''),(''''idx_payment_orders_owner'''',''''index'''',''''CREATE INDEX idx_payment_orders_owner ON astra_payment_orders(payer_id,created_at DESC,order_id DESC)''''),(''''idx_policy_events_owner'''',''''index'''',''''CREATE INDEX idx_policy_events_owner ON astra_policy_events(telegram_id,processed,day,update_id)''''),(''''idx_reward_claims_owner'''',''''index'''',''''CREATE INDEX idx_reward_claims_owner ON astra_reward_claims(telegram_id,kind,day)''''),(''''idx_tarot25_offers29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''''),(''''idx_tarot25_purchases29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)''''),(''''idx_tarot30_cleanup'''',''''index'''',''''CREATE INDEX idx_tarot30_cleanup ON astra_tarot25_offers29(expires_at,offer_id)''''),(''''idx_tarot30_requests_day'''',''''index'''',''''CREATE INDEX idx_tarot30_requests_day ON astra_tarot30_requests(telegram_id,generation,created_at,original)''''),(''''idx_tarot30_requests_offer'''',''''index'''',''''CREATE INDEX idx_tarot30_requests_offer ON astra_tarot30_requests(offer_id)''''),(''''idx_tarot30_reuse'''',''''index'''',''''CREATE INDEX idx_tarot30_reuse ON astra_tarot25_offers29(telegram_id,generation,spread_id,theme''),(''astra_tarot30_complete_part_06'',''trigger'',16001,17019,'',status,expires_at)''''),(''''idx_tarot_purchases26_owner'''',''''index'''',''''CREATE INDEX idx_tarot_purchases26_owner ON astra_tarot_purchases26(telegram_id,created_at,offer_id)''''),(''''astra_tarot30_complete'''',''''trigger'''',''''CREATE TRIGGER astra_tarot30_complete BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN NEW.write_enabled<>0 OR NEW.cleanup_enabled<>0 OR (SELECT count(*) FROM sqlite_master WHERE type=''''''''trigger'''''''' AND name IN(''''''''astra_tarot30_complete_part_00'''''''',''''''''astra_tarot30_complete_part_01'''''''',''''''''astra_tarot30_complete_part_02'''''''',''''''''astra_tarot30_complete_part_03'''''''',''''''''astra_tarot30_complete_part_04'''''''',''''''''astra_tarot30_complete_part_05'''''''',''''''''astra_tarot30_complete_part_06''''''''))<>7 THEN RAISE(ABORT,''''''''Retention30 full completion checks and OFF gates required'''''''') END;
END'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 6 mismatch'''') END;
END''),(''astra_tarot30_day_delete'',''trigger'',1,133,''CREATE TRIGGER astra_tarot30_day_delete BEFORE DELETE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''Draft day proof immutable'''');END''),(''astra_tarot30_day_insert'',''trigger'',1,467,''CREATE TRIGGER astra_tarot30_day_insert BEFORE INSERT ON astra_tarot30_days BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day AND key_fingerprint<>NEW.key_fingerprint) THEN RAISE(ABORT,''''DRAFT_KEY_CHANGED_TODAY'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_days WHERE day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') THEN RAISE(ABORT,''''DRAFT_CLOCK_MISMATCH'''') END;
END''),(''astra_tarot30_day_update'',''trigger'',1,131,''CREATE TRIGGER astra_tarot30_day_update BEFORE UPDATE ON astra_tarot30_days BEGIN SELECT RAISE(ABORT,''''Draft day key immutable'''');END''),(''astra_tarot30_days'',''table'',1,222,''CREATE TABLE astra_tarot30_days(day TEXT PRIMARY KEY NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS day),key_fingerprint TEXT NOT NULL CHECK(length(key_fingerprint)=64 AND key_fingerprint NOT GLOB ''''*[^a-f0-9]*''''))''),(''astra_tarot30_erase'',''trigger'',1,214,''CREATE TRIGGER astra_tarot30_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot30_requests WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot30_bindings WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot30_gate'',''table'',1,64,''CREATE TABLE astra_tarot30_gate(ok INTEGER NOT NULL CHECK(ok=1))''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 17'')END;END'),('astra_tarot31_complete_18','trigger','CREATE TRIGGER astra_tarot31_complete_18 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_offer_admission'',''trigger'',1,2127,''CREATE TRIGGER astra_tarot30_offer_admission BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id)THEN RAISE(IGNORE)END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE i.offer_id=NEW.offer_id AND i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND i.request_key=NEW.request_key AND i.update_id=NEW.update_id AND i.spread_id=NEW.spread_id AND i.theme=NEW.theme AND i.price=NEW.price AND i.policy_revision=NEW.policy_revision AND i.state=''''sealing'''' AND i.lease_until>unixepoch() AND i.expires_at>unixepoch() AND p.enabled=1 AND p.revision=i.intent_revision AND s.write_enabled=1 AND json_extract(NEW.snapshot_json,''''$.created_at'''')=strftime(''''%Y-%m-%dT%H:%M:%fZ'''',i.created_at,''''unixepoch'''') AND json_extract(NEW.snapshot_json,''''$.question'''') IS(SELECT text FROM astra_tarot31_questions WHERE offer_id=i.offer_id))THEN RAISE(ABORT,''''INTENT_SEAL_AUTHORITY'''')END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''$.question'''')=''''text'''' AND NOT EXISTS(SELECT 1 FROM astra_tarot31_questions q WHERE q.offer_id=NEW.offer_id AND q.text=json_extract(NEW.snapshot_json,''''$.question'''') AND q.policy_version=json_extract(NEW.snapshot_json,''''$.question_proof.policy_version'''') AND q.consented_at=json_extract(NEW.snapshot_json,''''$.question_proof.consented_at'''') AND q.consent_update=json_extract(NEW.snapshot_json,''''$.question_proof.consent_update'''') AND q.consent_message=json_extract(NEW.snapshot_json,''''$.question_proof.consent_message''''))THEN RAISE(ABORT,''''QUESTION_PROOF_MISMATCH'''')END;
 SELECT CASE WHEN NEW.engine_version<>''''tarot25-v2'''' OR json_extract(NEW.snapshot_json,''''$.text_version'''') IS NOT ''''rws78-interpretation-v2'''' THEN RAISE(ABORT,''''INTENT_TEXT_VERSION'''')END;
 SELECT CASE WHEN(SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+2*(length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy)THEN RAISE(ABORT,''''DRAFT_STORAGE_SOFT_CAP'''')END;
END''),(''astra_tarot30_offer_erased'',''trigger'',1,494,''CREATE TRIGGER astra_tarot30_offer_erased AFTER DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 UPDATE astra_tarot30_cleanup_runs SET deleted_count=deleted_count+1,payload_bytes=payload_bytes+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)) WHERE token=(SELECT token FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id);
 DELETE FROM astra_tarot30_cleanup_claims WHERE offer_id=OLD.offer_id;
END''),(''astra_tarot30_offer_post'',''trigger'',1,351,''CREATE TRIGGER astra_tarot30_offer_post AFTER INSERT ON astra_tarot25_offers29 BEGIN
 INSERT INTO astra_tarot30_requests VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme,NEW.created_at,1);
 UPDATE astra_tarot31_intents SET state=''''sealed'''',lease=NULL,lease_until=0 WHERE offer_id=NEW.offer_id;
END''),(''astra_tarot30_policy'',''table'',1,995,''CREATE TABLE astra_tarot30_policy(
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot30-local-proposal-v1'''' CHECK(version=''''tarot30-local-proposal-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),write_enabled INTEGER NOT NULL DEFAULT 0 CHECK(write_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),
 retention_seconds INTEGER NOT NULL DEFAULT 86400 CHECK(typeof(retention_seconds)=''''integer'''' AND retention_seconds BETWEEN 3600 AND 2592000),daily_limit INTEGER NOT NULL DEFAULT 3 CHECK(typeof(daily_limit)=''''integer'''' AND daily_limit BETWEEN 1 AND 10000),
 batch_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(batch_limit)=''''integer'''' AND batch_limit BETWEEN 1 AND 20),soft_cap_bytes INTEGER NOT NULL DEFAULT 350000000 CHECK(typeof(soft_cap_bytes)=''''integer'''' AND soft_cap_bytes BETWEEN 1048576 AND 450000000),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''''integer'''' AND revision>=0)
)''),(''astra_tarot30_policy_delete'',''trigger'',1,138,''CREATE TRIGGER astra_tarot30_policy_delete BEFORE DELETE ON astra_tarot30_policy BEGIN SELECT RAISE(ABORT,''''Retention policy required'''');END''),(''astra_tarot30_policy_insert'',''trigger'',1,189,''CREATE TRIGGER astra_tarot30_policy_insert BEFORE INSERT ON astra_tarot30_policy WHEN EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''),(''astra_tarot30_policy_update'',''trigger'',1,773,''CREATE TRIGGER astra_tarot30_policy_update BEFORE UPDATE ON astra_tarot30_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR (OLD.migration_done=1 AND NEW.migration_done<>1) OR NEW.revision<OLD.revision OR ((NEW.write_enabled=1 OR NEW.cleanup_enabled=1) AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Invalid retention policy transition'''') END;
 SELECT CASE WHEN (NEW.retention_seconds<>OLD.retention_seconds OR NEW.daily_limit<>OLD.daily_limit OR NEW.batch_limit<>OLD.batch_limit OR NEW.soft_cap_bytes<>OLD.soft_cap_bytes) AND (OLD.write_enabled=1 OR OLD.cleanup_enabled=1 OR NEW.write_enabled=1 OR NEW.cleanup_enabled=1 OR NEW.revision<>OLD.revision+1) THEN RAISE(ABORT,''''Close storage gates and revise policy before changes'''') END;
END''),(''astra_tarot30_quota'',''table'',1,162,''CREATE TABLE astra_tarot30_quota(day TEXT NOT NULL,subject TEXT NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''''integer'''' AND used>=0),PRIMARY KEY(day,subject))''),(''astra_tarot30_quota_delete'',''trigger'',1,470,''CREATE TRIGGER astra_tarot30_quota_delete BEFORE DELETE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN OLD.day>=date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND r.deleted_count+r.quota_deleted<r.batch_limit) THEN RAISE(ABORT,''''Draft quota cleanup not authorized'''') END;
END''),(''astra_tarot30_quota_erased'',''trigger'',1,204,''CREATE TRIGGER astra_tarot30_quota_erased AFTER DELETE ON astra_tarot30_quota BEGIN
 UPDATE astra_tarot30_cleanup_runs SET quota_deleted=quota_deleted+1 WHERE finished_at=0 AND started_at=unixepoch();
END''),(''astra_tarot30_quota_insert'',''trigger'',1,585,''CREATE TRIGGER astra_tarot30_quota_insert BEFORE INSERT ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject AND used>NEW.used) THEN RAISE(ABORT,''''Draft quota cannot reset'''') END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_tarot30_bindings b JOIN astra_users u USING(telegram_id) JOIN astra_user_policy p USING(telegram_id) WHERE b.day=NEW.day AND b.subject=NEW.subject AND p.generation=b.generation) THEN RAISE(ABORT,''''DRAFT_QUOTA_AUTHORITY'''') END;
END''),(''astra_tarot30_quota_update'',''trigger'',1,275,''CREATE TRIGGER astra_tarot30_quota_update BEFORE UPDATE ON astra_tarot30_quota BEGIN
 SELECT CASE WHEN NEW.day<>OLD.day OR NEW.subject<>OLD.subject OR NEW.used<OLD.used OR NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') THEN RAISE(ABORT,''''Draft quota cannot reset'''') END;
END''),(''astra_tarot30_request_delete'',''trigger'',1,228,''CREATE TRIGGER astra_tarot30_request_delete BEFORE DELETE ON astra_tarot30_requests WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase draft request proofs with profile'''');END''),(''astra_tarot30_request_guard'',''trigger'',1,1918,''CREATE TRIGGER astra_tarot30_request_guard BEFORE INSERT ON astra_tarot30_requests WHEN(SELECT migration_done FROM astra_tarot30_policy)=1 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id)) THEN CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND request_key=NEW.request_key AND update_id=NEW.update_id AND offer_id=NEW.offer_id AND spread_id=NEW.spread_id AND theme=NEW.theme) THEN RAISE(IGNORE) ELSE RAISE(ABORT,''''DRAFT_REQUEST_SEEN'''') END END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.status=''''open'''' AND o.expires_at>unixepoch() AND o.policy_revision=(SELECT revision FROM astra_tarot25_runtime29 WHERE singleton=1) AND o.price_version=(SELECT price_version FROM astra_tarot25_runtime29 WHERE singleton=1) AND NEW.created_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE migration_done=1 AND write_enabled=1) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id)) THEN RAISE(ABORT,''''DRAFT_REQUEST_AUTHORITY'''') END;
 SELECT CASE WHEN NEW.original=1 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id AND request_key=NEW.request_key AND update_id=NEW.update_id) THEN RAISE(ABORT,''''DRAFT_REQUEST_ORIGINAL'''') END;
 SELECT CASE WHEN (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+8192>(SELECT soft_cap_bytes FROM astra_tarot30_policy) THEN RAISE(ABORT,''''DRAFT_STORAGE_SOFT_CAP'''') END;
END''),(''astra_tarot30_request_update'',''trigger'',1,145,''CREATE TRIGGER astra_tarot30_request_update BEFORE UPDATE ON astra_tarot30_requests BEGIN SELECT RAISE(ABORT,''''Draft request proof immutable'''');END''),(''astra_tarot30_requests'',''table'',1,496,''CREATE TABLE astra_tarot30_requests(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),offer_id TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,created_at INTEGER NOT NULL,original INTEGER NOT NULL CHECK(original IN(0,1)),PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))''),(''astra_tarot30_run_delete'',''trigger'',1,149,''CREATE TRIGGER astra_tarot30_run_delete BEFORE DELETE ON astra_tarot30_cleanup_runs BEGIN SELECT RAISE(ABORT,''''Cleanup aggregate proof immutable'''');END''),(''astra_tarot30_run_execute'',''trigger'',1,1158,''CREATE TRIGGER astra_tarot30_run_execute AFTER INSERT ON astra_tarot30_cleanup_runs BEGIN
 INSERT INTO astra_tarot30_cleanup_claims SELECT o.offer_id,NEW.token,o.telegram_id,o.generation,o.created_at,o.expires_at,o.status FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id AND p.generation=o.generation WHERE o.expires_at<=unixepoch()-NEW.retention_seconds AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||o.offer_id) ORDER BY o.expires_at,o.offer_id LIMIT NEW.batch_limit;
 DELETE FROM astra_tarot25_offers29 WHERE offer_id IN(SELECT offer_id FROM astra_tarot30_cleanup_claims WHERE token=NEW.token);
 DELETE FROM astra_tarot30_quota WHERE(day,subject)IN(SELECT day,subject FROM astra_tarot30_quota WHERE day<date(unixepoch(),''''unixepoch'''',''''+3 hours'''') ORDER BY day,subject LIMIT(SELECT batch_limit-deleted_count FROM astra_tarot30_cleanup_runs WHERE token=NEW.token));
 UPDATE astra_tarot30_cleanup_runs SET finished_at=unixepoch() WHERE token=NEW.token;
END''),(''astra_tarot30_run_insert'',''trigger'',1,867,''CREATE TRIGGER astra_tarot30_run_insert BEFORE INSERT ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token AND(revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds OR batch_limit<>NEW.batch_limit)) THEN RAISE(ABORT,''''DRAFT_CLEANUP_TOKEN_MISMATCH'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs WHERE token=NEW.token) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.finished_at<>0 OR NEW.deleted_count<>0 OR NEW.payload_bytes<>0 OR NEW.quota_deleted<>0 OR NEW.started_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot30_policy WHERE singleton=1 AND migration_done=1 AND cleanup_enabled=1 AND revision=NEW.revision AND retention_seconds=NEW.retention_seconds AND NEW.batch_limit<=batch_limit) THEN RAISE(ABORT,''''DRAFT_CLEANUP_DISABLED_OR_MISMATCH'''') END;
END''),(''astra_tarot30_run_update'',''trigger'',1,588,''CREATE TRIGGER astra_tarot30_run_update BEFORE UPDATE ON astra_tarot30_cleanup_runs BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.batch_limit<>OLD.batch_limit OR NEW.started_at<>OLD.started_at OR NEW.deleted_count<OLD.deleted_count OR NEW.payload_bytes<OLD.payload_bytes OR NEW.quota_deleted<OLD.quota_deleted OR NEW.deleted_count+NEW.quota_deleted>NEW.batch_limit OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch()) THEN RAISE(ABORT,''''Cleanup run immutable or invalid'''') END;
END''),(''astra_tarot31_burst'',''table'',1,271,''CREATE TABLE astra_tarot31_burst(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,window INTEGER NOT NULL,used INTEGER NOT NULL CHECK(typeof(used)=''''integer'''' AND used>=0),PRIMARY KEY(telegram_id,generation,window))''),(''astra_tarot31_burst_delete'',''trigger'',1,370,''CREATE TRIGGER astra_tarot31_burst_delete BEFORE DELETE ON astra_tarot31_burst WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN
 SELECT CASE WHEN OLD.window>=unixepoch()/60-10 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE finished_at=0 AND started_at=unixepoch() AND deleted<limit_rows)THEN RAISE(ABORT,''''BURST_DELETE_AUTHORITY'''')END;
END''),(''astra_tarot31_burst_erased'',''trigger'',1,252,''CREATE TRIGGER astra_tarot31_burst_erased AFTER DELETE ON astra_tarot31_burst WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN UPDATE astra_tarot31_gc SET deleted=deleted+1 WHERE finished_at=0 AND started_at=unixepoch();END''),(''astra_tarot31_burst_insert'',''trigger'',1,411,''CREATE TRIGGER astra_tarot31_burst_insert BEFORE INSERT ON astra_tarot31_burst BEGIN
 SELECT CASE WHEN NEW.window<>unixepoch()/60 OR NEW.used<>1 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) WHERE i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND g.generation=i.generation AND i.created_at=unixepoch())THEN RAISE(ABORT,''''BURST_AUTHORITY'''')END;
END''),(''astra_tarot31_burst_update'',''trigger'',1,554,''CREATE TRIGGER astra_tarot31_burst_update BEFORE UPDATE ON astra_tarot31_burst BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation OR NEW.window<>OLD.window OR NOT(NEW.used=OLD.used+1 AND NEW.window=unixepoch()/60 OR NEW.used=max(OLD.used-1,0) AND EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p JOIN astra_tarot31_intents i USING(offer_id) WHERE p.telegram_id=OLD.telegram_id AND p.generation=OLD.generation AND i.created_at/60=OLD.window AND p.created_at=unixepoch()))THEN RAISE(ABORT,''''BURST_TRANSITION'''')END;
END''),(''astra_tarot31_erase'',''trigger'',1,281,''CREATE TRIGGER astra_tarot31_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot31_intents WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot31_receipts WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot31_burst WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot31_gate'',''table'',1,64,''CREATE TABLE astra_tarot31_gate(ok INTEGER NOT NULL CHECK(ok=1))''),(''astra_tarot31_gc'',''table'',1,601,''CREATE TABLE astra_tarot31_gc(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''''*[^a-f0-9]*''''),limit_rows INTEGER NOT NULL CHECK(typeof(limit_rows)=''''integer'''' AND limit_rows BETWEEN 1 AND 20),revision INTEGER NOT NULL CHECK(typeof(revision)=''''integer'''' AND revision>=0),retention_seconds INTEGER NOT NULL CHECK(typeof(retention_seconds)=''''integer'''' AND retention_seconds BETWEEN 3600 AND 2592000),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted)=''''integer'''' AND deleted BETWEEN 0 AND 20))''),(''astra_tarot31_gc_delete'',''trigger'',1,127,''CREATE TRIGGER astra_tarot31_gc_delete BEFORE DELETE ON astra_tarot31_gc BEGIN SELECT RAISE(ABORT,''''GC aggregate immutable'''');END''),(''astra_tarot31_gc_execute'',''trigger'',1,919,''CREATE TRIGGER astra_tarot31_gc_execute AFTER INSERT ON astra_tarot31_gc BEGIN
 DELETE FROM astra_tarot31_intents WHERE offer_id IN(SELECT i.offer_id FROM astra_tarot31_intents i JOIN astra_users u USING(telegram_id) JOIN astra_user_policy g USING(telegram_id) WHERE g.generation=i.generation AND i.state<>''''paid'''' AND i.expires_at+NEW.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=i.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=i.offer_id)ORDER BY i.expires_at,i.offer_id LIMIT NEW.limit_rows);
 DELETE FROM astra_tarot31_burst WHERE(telegram_id,generation,window)IN(SELECT telegram_id,generation,window FROM astra_tarot31_burst WHERE window<unixepoch()/60-10 ORDER BY window LIMIT(SELECT limit_rows-deleted FROM astra_tarot31_gc WHERE token=NEW.token));
 UPDATE astra_tarot31_gc SET finished_at=unixepoch()WHERE token=NEW.token;
END''),(''astra_tarot31_gc_insert'',''trigger'',1,829,''CREATE TRIGGER astra_tarot31_gc_insert BEFORE INSERT ON astra_tarot31_gc BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE token=NEW.token AND(limit_rows<>NEW.limit_rows OR revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds))THEN RAISE(ABORT,''''GC_TOKEN_MISMATCH'''')END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE token=NEW.token)THEN RAISE(IGNORE)END;
 SELECT CASE WHEN NEW.started_at<>unixepoch() OR NEW.finished_at<>0 OR NEW.deleted<>0 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_policy p JOIN astra_tarot30_policy s ON s.singleton=1 WHERE p.singleton=1 AND p.migration_done=1 AND p.cleanup_enabled=1 AND s.cleanup_enabled=1 AND NEW.revision=p.revision AND NEW.retention_seconds=s.retention_seconds AND NEW.limit_rows<=s.batch_limit)THEN RAISE(ABORT,''''INTENT_GC_DISABLED'''')END;
END''),(''astra_tarot31_gc_update'',''trigger'',1,438,''CREATE TRIGGER astra_tarot31_gc_update BEFORE UPDATE ON astra_tarot31_gc BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.limit_rows<>OLD.limit_rows OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.started_at<>OLD.started_at OR NEW.deleted<OLD.deleted OR NEW.deleted>NEW.limit_rows OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch())THEN RAISE(ABORT,''''GC immutable'''')END;
END''),(''astra_tarot31_intent_delete'',''trigger'',1,678,''CREATE TRIGGER astra_tarot31_intent_delete BEFORE DELETE ON astra_tarot31_intents WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN
 SELECT CASE WHEN OLD.state=''''paid'''' OR EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR OLD.expires_at+(SELECT retention_seconds FROM astra_tarot30_policy)>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot31_gc r JOIN astra_tarot31_policy p ON p.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.deleted<r.limit_rows AND p.cleanup_enabled=1)THEN RAISE(ABORT,''''INTENT_DELETE_AUTHORITY'''')END;
END''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 18'')END;END'),('astra_tarot31_complete_19','trigger','CREATE TRIGGER astra_tarot31_complete_19 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot31_intent_erased'',''trigger'',1,323,''CREATE TRIGGER astra_tarot31_intent_erased AFTER DELETE ON astra_tarot31_intents BEGIN
 DELETE FROM astra_tarot31_questions WHERE offer_id=OLD.offer_id;
 UPDATE astra_tarot31_gc SET deleted=deleted+1 WHERE finished_at=0 AND started_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id);
END''),(''astra_tarot31_intent_insert'',''trigger'',1,1900,''CREATE TRIGGER astra_tarot31_intent_insert BEFORE INSERT ON astra_tarot31_intents BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))THEN RAISE(ABORT,''''INTENT_REQUEST_SEEN'''') END;
 SELECT CASE WHEN NEW.state<>''''quoted'''' OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.created_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id WHERE u.telegram_id=NEW.telegram_id AND g.generation=NEW.generation AND r.enabled=1 AND r.migration_done=1 AND s.migration_done=1 AND s.write_enabled=1 AND p.migration_done=1 AND p.enabled=1 AND p.revision=NEW.intent_revision AND r.revision=NEW.policy_revision AND NEW.price_version=t.price_version AND NEW.price=t.price AND(t.theme=''''general'''' OR t.theme=NEW.theme))THEN RAISE(ABORT,''''INTENT_GATE_OR_OWNER'''')END;
 SELECT CASE WHEN(SELECT count(*) FROM astra_tarot31_intents WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''quoted'''',''''sealing'''',''''sealed'''') AND expires_at>unixepoch())>=(SELECT max_open FROM astra_tarot31_policy)THEN RAISE(ABORT,''''INTENT_OPEN_LIMIT'''')END;
 SELECT CASE WHEN coalesce((SELECT used FROM astra_tarot31_burst WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND window=unixepoch()/60),0)>=(SELECT burst_limit FROM astra_tarot31_policy)THEN RAISE(ABORT,''''INTENT_BURST_LIMIT'''')END;
 SELECT CASE WHEN(SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy)THEN RAISE(ABORT,''''DRAFT_STORAGE_SOFT_CAP'''')END;
END''),(''astra_tarot31_intent_post'',''trigger'',1,388,''CREATE TRIGGER astra_tarot31_intent_post AFTER INSERT ON astra_tarot31_intents BEGIN
 INSERT INTO astra_tarot31_receipts VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme);
 INSERT INTO astra_tarot31_burst VALUES(NEW.telegram_id,NEW.generation,unixepoch()/60,1)ON CONFLICT(telegram_id,generation,window)DO UPDATE SET used=used+1;
END''),(''astra_tarot31_intent_update'',''trigger'',1,2062,''CREATE TRIGGER astra_tarot31_intent_update BEFORE UPDATE ON astra_tarot31_intents BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.intent_revision IS NOT OLD.intent_revision OR NEW.seed IS NOT OLD.seed OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at THEN RAISE(ABORT,''''Intent identity immutable'''')END;
 SELECT CASE WHEN NOT((OLD.state=''''quoted'''' OR(OLD.state=''''sealing'''' AND OLD.lease_until<=unixepoch()))AND NEW.state=''''sealing'''' AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until=unixepoch()+30 AND OLD.expires_at>unixepoch() AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot31_policy p ON p.singleton=1 WHERE u.telegram_id=OLD.telegram_id AND g.generation=OLD.generation AND u.balance>=OLD.price AND r.enabled=1 AND r.revision=OLD.policy_revision AND s.write_enabled=1 AND p.enabled=1 AND p.revision=OLD.intent_revision) AND NOT EXISTS(SELECT 1 FROM astra_tarot31_questions WHERE offer_id=OLD.offer_id AND text IS NULL)
 OR OLD.state=''''sealing'''' AND NEW.state=''''sealed'''' AND NEW.lease IS NULL AND NEW.lease_until=0 AND EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id)
 OR OLD.state=''''sealed'''' AND NEW.state=''''paid'''' AND NEW.lease IS NULL AND NEW.lease_until=0 AND EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id)
 OR OLD.state IN(''''quoted'''',''''sealed'''') AND NEW.state=''''cancelled'''' AND NEW.lease IS NULL AND NEW.lease_until=0 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id))THEN RAISE(ABORT,''''INTENT_STATE_OR_FUNDS'''')END;
END''),(''astra_tarot31_intents'',''table'',1,1036,''CREATE TABLE astra_tarot31_intents(offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''*[^a-f0-9]*''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key)BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(typeof(update_id)=''''integer'''' AND update_id>=0),spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''general'''',''''relations'''',''''work'''',''''choice'''',''''resources'''')),price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,intent_revision INTEGER NOT NULL,seed TEXT NOT NULL CHECK(length(seed)=64 AND seed NOT GLOB ''''*[^a-f0-9]*''''),state TEXT NOT NULL DEFAULT ''''quoted'''' CHECK(state IN(''''quoted'''',''''sealing'''',''''sealed'''',''''paid'''',''''cancelled'''')),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL CHECK(expires_at=created_at+900),UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))''),(''astra_tarot31_policy'',''table'',1,733,''CREATE TABLE astra_tarot31_policy(singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot31-v1'''' CHECK(version=''''tarot31-v1''''),migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),questions_enabled INTEGER NOT NULL DEFAULT 0 CHECK(questions_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),max_open INTEGER NOT NULL DEFAULT 5 CHECK(typeof(max_open)=''''integer'''' AND max_open BETWEEN 1 AND 20),burst_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(burst_limit)=''''integer'''' AND burst_limit BETWEEN 4 AND 100),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''''integer'''' AND revision>=0))''),(''astra_tarot31_policy_delete'',''trigger'',1,130,''CREATE TRIGGER astra_tarot31_policy_delete BEFORE DELETE ON astra_tarot31_policy BEGIN SELECT RAISE(ABORT,''''Policy31 required'''');END''),(''astra_tarot31_policy_insert'',''trigger'',1,158,''CREATE TRIGGER astra_tarot31_policy_insert BEFORE INSERT ON astra_tarot31_policy WHEN EXISTS(SELECT 1 FROM astra_tarot31_policy)BEGIN SELECT RAISE(IGNORE);END''),(''astra_tarot31_policy_update'',''trigger'',1,678,''CREATE TRIGGER astra_tarot31_policy_update BEFORE UPDATE ON astra_tarot31_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR(OLD.migration_done=1 AND NEW.migration_done<>1) OR((NEW.enabled OR NEW.questions_enabled OR NEW.cleanup_enabled)AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Policy31 transition'''') END;
 SELECT CASE WHEN(NEW.max_open<>OLD.max_open OR NEW.burst_limit<>OLD.burst_limit)AND(NEW.enabled OR OLD.enabled OR NEW.cleanup_enabled OR OLD.cleanup_enabled OR NEW.questions_enabled OR OLD.questions_enabled OR NEW.revision<>OLD.revision+1)THEN RAISE(ABORT,''''Policy31 close gates and revise'''') END;
END''),(''astra_tarot31_purchase_guard'',''trigger'',1,608,''CREATE TRIGGER astra_tarot31_purchase_guard BEFORE INSERT ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE offer_id=NEW.offer_id)AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id)BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE i.offer_id=NEW.offer_id AND i.state=''''sealed'''' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.revision=i.intent_revision AND s.write_enabled=1)THEN RAISE(ABORT,''''INTENT_PAYMENT_GATE'''')END;
END''),(''astra_tarot31_purchase_post'',''trigger'',1,541,''CREATE TRIGGER astra_tarot31_purchase_post AFTER INSERT ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_tarot31_intents WHERE offer_id=NEW.offer_id)BEGIN
 UPDATE astra_tarot31_intents SET state=''''paid'''',lease=NULL,lease_until=0 WHERE offer_id=NEW.offer_id;
 UPDATE astra_tarot31_burst SET used=max(used-1,0)WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND window=(SELECT created_at/60 FROM astra_tarot31_intents WHERE offer_id=NEW.offer_id);
 DELETE FROM astra_tarot31_questions WHERE offer_id=NEW.offer_id;
END''),(''astra_tarot31_question_delete'',''trigger'',1,286,''CREATE TRIGGER astra_tarot31_question_delete BEFORE DELETE ON astra_tarot31_questions WHEN EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_users u USING(telegram_id) WHERE i.offer_id=OLD.offer_id AND i.state IN(''''sealing'''',''''sealed''''))BEGIN SELECT RAISE(ABORT,''''Question sealed'''');END''),(''astra_tarot31_question_insert'',''trigger'',1,994,''CREATE TRIGGER astra_tarot31_question_insert BEFORE INSERT ON astra_tarot31_questions BEGIN
 SELECT CASE WHEN NEW.consented_at<>unixepoch() OR NEW.text IS NOT NULL OR NEW.text_update IS NOT NULL OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.enabled=1 AND s.write_enabled=1 AND i.offer_id=NEW.offer_id AND g.generation=i.generation AND i.state=''''quoted'''' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.questions_enabled=1) OR EXISTS(SELECT 1 FROM astra_tarot31_questions q JOIN astra_tarot31_intents x ON x.offer_id=q.offer_id JOIN astra_tarot31_intents i ON i.offer_id=NEW.offer_id WHERE x.telegram_id=i.telegram_id AND x.generation=i.generation AND x.state=''''quoted'''' AND x.expires_at>unixepoch() AND q.text IS NULL AND x.offer_id<>i.offer_id)THEN RAISE(ABORT,''''QUESTION_CONSENT_AUTHORITY'''')END;
END''),(''astra_tarot31_question_update'',''trigger'',1,855,''CREATE TRIGGER astra_tarot31_question_update BEFORE UPDATE ON astra_tarot31_questions BEGIN
 SELECT CASE WHEN NEW.offer_id<>OLD.offer_id OR NEW.policy_version<>OLD.policy_version OR NEW.consented_at<>OLD.consented_at OR NEW.consent_update<>OLD.consent_update OR NEW.consent_message<>OLD.consent_message OR OLD.text IS NOT NULL OR NEW.text IS NULL OR NEW.text_update IS NULL OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.enabled=1 AND s.write_enabled=1 AND i.offer_id=NEW.offer_id AND i.generation=g.generation AND i.state=''''quoted'''' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.questions_enabled=1)THEN RAISE(ABORT,''''QUESTION_IMMUTABLE_OR_EXPIRED'''')END;
END''),(''astra_tarot31_questions'',''table'',1,665,''CREATE TABLE astra_tarot31_questions(offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot31_intents(offer_id)ON DELETE CASCADE,policy_version TEXT NOT NULL CHECK(policy_version=''''tarot-question-consent-v1''''),consented_at INTEGER NOT NULL DEFAULT(unixepoch()),consent_update INTEGER NOT NULL CHECK(typeof(consent_update)=''''integer'''' AND consent_update>=0),consent_message INTEGER NOT NULL CHECK(typeof(consent_message)=''''integer'''' AND consent_message>0),text TEXT CHECK(text IS NULL OR(length(text)BETWEEN 1 AND 500 AND length(CAST(text AS BLOB))<=2000)),text_update INTEGER CHECK(text_update IS NULL OR(typeof(text_update)=''''integer'''' AND text_update>consent_update)))''),(''astra_tarot31_receipt_delete'',''trigger'',1,214,''CREATE TRIGGER astra_tarot31_receipt_delete BEFORE DELETE ON astra_tarot31_receipts WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN SELECT RAISE(ABORT,''''Erase receipt with profile'''');END''),(''astra_tarot31_receipt_insert'',''trigger'',1,592,''CREATE TRIGGER astra_tarot31_receipt_insert BEFORE INSERT ON astra_tarot31_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i WHERE i.offer_id=NEW.offer_id AND i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND i.request_key=NEW.request_key AND i.update_id=NEW.update_id AND i.spread_id=NEW.spread_id AND i.theme=NEW.theme)THEN RAISE(ABORT,''''INTENT_RECEIPT_AUTHORITY'''')END;
END''),(''astra_tarot31_receipt_update'',''trigger'',1,140,''CREATE TRIGGER astra_tarot31_receipt_update BEFORE UPDATE ON astra_tarot31_receipts BEGIN SELECT RAISE(ABORT,''''Intent receipt immutable'''');END''),(''astra_tarot31_receipts'',''table'',1,359,''CREATE TABLE astra_tarot31_receipts(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,update_id INTEGER NOT NULL,offer_id TEXT NOT NULL UNIQUE,spread_id TEXT NOT NULL,theme TEXT NOT NULL,PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))''),(''astra_tarot_erase26'',''trigger'',1,213,''CREATE TRIGGER astra_tarot_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot_purchases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot_offers26 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot_guard26'',''trigger'',1,423,''CREATE TRIGGER astra_tarot_guard26 BEFORE INSERT ON astra_tarot_purchases26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot_offers26 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=p.generation AND o.price=NEW.price AND u.balance>=NEW.price) THEN RAISE(IGNORE) END;
END''),(''astra_tarot_immutable26'',''trigger'',1,285,''CREATE TRIGGER astra_tarot_immutable26 BEFORE UPDATE ON astra_tarot_purchases26 WHEN NEW.offer_id<>OLD.offer_id OR NEW.telegram_id<>OLD.telegram_id OR NEW.price<>OLD.price OR NEW.result<>OLD.result OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Paid Tarot immutable''''); END''),(''astra_tarot_offers26'',''table'',1,342,''CREATE TABLE astra_tarot_offers26 (
 offer_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,
 price INTEGER NOT NULL DEFAULT 5 CHECK(price=5),created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,UNIQUE(telegram_id,generation,request_key)
)''),(''astra_tarot_post26'',''trigger'',1,299,''CREATE TRIGGER astra_tarot_post26 AFTER INSERT ON astra_tarot_purchases26 BEGIN
 UPDATE astra_users SET balance=balance-5 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''tarot26:''''||NEW.offer_id,NEW.telegram_id,-5,''''tarot:v2'''');
END''),(''astra_tarot_purchases26'',''table'',1,503,''CREATE TABLE astra_tarot_purchases26 (
 offer_id TEXT PRIMARY KEY REFERENCES astra_tarot_offers26(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 price INTEGER NOT NULL CHECK(price=5),result TEXT NOT NULL CHECK(length(trim(result))>0),delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN(''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''')),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_tarot_requests'',''table'',1,184,''CREATE TABLE astra_tarot_requests (
  request_key TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  operation_id TEXT NOT NULL
)''),(''astra_update_jobs'',''table'',1,308,''CREATE TABLE astra_update_jobs (
  update_id INTEGER PRIMARY KEY,
  telegram_id INTEGER,
  status TEXT NOT NULL DEFAULT ''''working'''' CHECK(status IN (''''working'''',''''done'''')),
  lease TEXT NOT NULL,
  lease_until INTEGER NOT NULL,
  notification_target INTEGER,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_user_policy'',''table'',1,236,''CREATE TABLE astra_user_policy (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''legacy'''',''''v2'''')), registered_day TEXT NOT NULL
)''),(''astra_users'',''table'',1,409,''CREATE TABLE astra_users (
  telegram_id INTEGER PRIMARY KEY,
  zodiac TEXT,
  balance INTEGER NOT NULL DEFAULT 2 CHECK (balance >= 0),
  referrer_id INTEGER,
  referral_rewarded INTEGER NOT NULL DEFAULT 0,
  channel_rewarded INTEGER NOT NULL DEFAULT 0,
  notifications_enabled INTEGER NOT NULL DEFAULT 1,
  last_gift_day TEXT,
  last_broadcast_day TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_wallet_ledger'',''table'',1,349,''CREATE TABLE astra_wallet_ledger (
  idempotency_key TEXT PRIMARY KEY,
  operation_id TEXT UNIQUE REFERENCES astra_operations(operation_id) ON DELETE CASCADE,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  delta INTEGER NOT NULL,
  reason TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''idx_astra_broadcast'',''index'',1,106,''CREATE INDEX idx_astra_broadcast
  ON astra_users (notifications_enabled, last_broadcast_day, telegram_id)''),(''idx_astra_jobs_owner'',''index'',1,67,''CREATE INDEX idx_astra_jobs_owner ON astra_update_jobs(telegram_id)''),(''idx_astra_ledger_history'',''index'',1,111,''CREATE INDEX idx_astra_ledger_history
 ON astra_wallet_ledger(telegram_id,created_at DESC,idempotency_key DESC)''),(''idx_astra_ledger_owner'',''index'',1,71,''CREATE INDEX idx_astra_ledger_owner ON astra_wallet_ledger(telegram_id)''),(''idx_astra_ops_owner'',''index'',1,83,''CREATE INDEX idx_astra_ops_owner ON astra_operations(telegram_id, reason, delivery)''),(''idx_astra_tarot_requests_owner'',''index'',1,80,''CREATE INDEX idx_astra_tarot_requests_owner ON astra_tarot_requests(telegram_id)''),(''idx_bonus_awards26_owner'',''index'',1,83,''CREATE INDEX idx_bonus_awards26_owner ON astra_bonus_awards26(telegram_id,kind,day)''),(''idx_bonus_fences26_expiry'',''index'',1,74,''CREATE INDEX idx_bonus_fences26_expiry ON astra_bonus_fences26(expires_at)''),(''idx_broadcast_jobs_day03'',''index'',1,78,''CREATE INDEX idx_broadcast_jobs_day03 ON astra_broadcast_jobs(day,telegram_id)''),(''idx_broadcast_outbox03_due'',''index'',1,101,''CREATE INDEX idx_broadcast_outbox03_due ON astra_broadcast_outbox03(day,state,not_before,telegram_id)''),(''idx_consent28_active'',''index'',1,150,''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''),(''idx_consent28_pending'',''index'',1,117,''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL''),(''idx_forecast_daily_day'',''index'',1,64,''CREATE INDEX idx_forecast_daily_day ON astra_forecast_daily(day)''),(''idx_forecast_unlocks_day'',''index'',1,68,''CREATE INDEX idx_forecast_unlocks_day ON astra_forecast_unlocks(day)''),(''idx_payment_orders26_owner'',''index'',1,105,''CREATE INDEX idx_payment_orders26_owner ON astra_payment_orders26(payer_id,created_at DESC,order_id DESC)''),(''idx_payment_orders_owner'',''index'',1,101,''CREATE INDEX idx_payment_orders_owner ON astra_payment_orders(payer_id,created_at DESC,order_id DESC)''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 19'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/10' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_2','trigger','CREATE TRIGGER astra_tarot31_complete_2 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_consent_complete28'',''trigger'',4001,9571,''NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''''''Invalid consent transition'''''''') END;
END''''),(''''astra_delivery_capture_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_capture_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''''),(''''astra_delivery_consent28'''',''''table'''',''''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''''''daily-forecast-v1''''''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''''),(''''astra_delivery_erase28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''''),(''''astra_delivery_guard_insert28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_delivery_guard_update28'''',''''trigger'''',''''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''''''sending'''''''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''''''daily-forecast-v1'''''''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''''''consent28-v1'''''''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''''),(''''astra_notification_consent28'''',''''table'''',''''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NO''),(''astra_consent_complete28'',''trigger'',8001,9571,''T NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''''''daily-forecast-v1'''''''' AND consent_at>0 AND source=''''''''explicit_private_button'''''''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''''''*[^a-f0-9]*'''''''' AND pending_revision=revision AND pending_version=''''''''daily-forecast-v1'''''''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''''),(''''idx_consent28_active'''',''''index'''',''''CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL''''),(''''idx_consent28_pending'''',''''index'''',''''CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''Consent schema definition mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_runtime03 WHERE singleton=1 AND migration_done=1) THEN RAISE(ABORT,''''0027 incomplete'''') END;
END''),(''astra_consent_erase28'',''trigger'',1,225,''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_consent_insert28'',''trigger'',1,454,''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''Consent profile missing'''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''Consent starts pending'''') END;
END''),(''astra_consent_off28'',''trigger'',1,491,''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''),(''astra_consent_runtime28'',''table'',1,303,''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''consent28-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''),(''astra_consent_sync28'',''trigger'',1,590,''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''cancelled'''',last_reason=''''consent_revision_changed'''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''sending'''',''''retry'''');
END''),(''astra_consent_update28'',''trigger'',1,1606,''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''Consent identity immutable'''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NULL AND NEW.consent_version=''''daily-forecast-v1'''' AND NEW.source=''''explicit_private_button'''' AND NEW.consent_at=unixepoch()
 AND OLD.pending_hash IS NOT NULL AND OLD.pending_revision=OLD.revision AND OLD.pending_version=NEW.consent_version AND OLD.pending_expires_at>unixepoch() AND OLD.pending_message_id=NEW.grant_message_id
 AND EXISTS(SELECT 1 FROM astra_update_jobs j WHERE j.update_id=NEW.grant_update_id AND j.telegram_id=NEW.telegram_id AND j.status=''''working'''')
 AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation))
 ),0) THEN RAISE(ABORT,''''Invalid consent transition'''') END;
END''),(''astra_debt_repayment_guard'',''trigger'',1,599,''CREATE TRIGGER astra_debt_repayment_guard BEFORE INSERT ON astra_debt_repayments BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_wallet_ledger l JOIN astra_refund_accounts a ON a.payer_id=l.telegram_id JOIN astra_users u ON u.telegram_id=l.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE p.generation=NEW.generation AND NEW.credit_key=NEW.generation||'''':''''||NEW.ledger_key AND l.idempotency_key=NEW.ledger_key AND l.telegram_id=NEW.payer_id AND NEW.amount=min(l.delta,a.debt) AND l.delta>0 AND u.balance>=NEW.amount) THEN RAISE(ABORT,''''Invalid debt repayment'''') END;
END''),(''astra_debt_repayment_immutable'',''trigger'',1,142,''CREATE TRIGGER astra_debt_repayment_immutable BEFORE UPDATE ON astra_debt_repayments BEGIN SELECT RAISE(ABORT,''''Debt repayment immutable''''); END''),(''astra_debt_repayment_post'',''trigger'',1,436,''CREATE TRIGGER astra_debt_repayment_post AFTER INSERT ON astra_debt_repayments BEGIN
 UPDATE astra_users SET balance=balance-NEW.amount WHERE telegram_id=NEW.payer_id;
 UPDATE astra_refund_accounts SET debt=debt-NEW.amount,updated_at=CURRENT_TIMESTAMP WHERE payer_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''debt:''''||NEW.credit_key,NEW.payer_id,-NEW.amount,''''refund:repayment'''');
END''),(''astra_debt_repayments'',''table'',1,239,''CREATE TABLE astra_debt_repayments (
 credit_key TEXT PRIMARY KEY, ledger_key TEXT NOT NULL, generation TEXT NOT NULL, payer_id INTEGER NOT NULL, amount INTEGER NOT NULL CHECK(amount>0), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_delivery_capture_insert28'',''trigger'',1,504,''CREATE TRIGGER astra_delivery_capture_insert28 AFTER INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_capture_update28'',''trigger'',1,504,''CREATE TRIGGER astra_delivery_capture_update28 AFTER UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 INSERT INTO astra_delivery_consent28(telegram_id,day,generation,revision,consent_version) SELECT NEW.telegram_id,NEW.day,NEW.generation,c.revision,c.consent_version FROM astra_notification_consent28 c WHERE c.telegram_id=NEW.telegram_id
 ON CONFLICT(telegram_id,day) DO UPDATE SET generation=excluded.generation,revision=excluded.revision,consent_version=excluded.consent_version;
END''),(''astra_delivery_consent28'',''table'',1,400,''CREATE TABLE astra_delivery_consent28 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,revision INTEGER NOT NULL,consent_version TEXT NOT NULL CHECK(consent_version=''''daily-forecast-v1''''),
 PRIMARY KEY(telegram_id,day),FOREIGN KEY(telegram_id,day) REFERENCES astra_broadcast_outbox03(telegram_id,day) ON DELETE CASCADE
)''),(''astra_delivery_erase28'',''trigger'',1,177,''CREATE TRIGGER astra_delivery_erase28 AFTER DELETE ON astra_broadcast_outbox03 BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''),(''astra_delivery_guard_insert28'',''trigger'',1,658,''CREATE TRIGGER astra_delivery_guard_insert28 BEFORE INSERT ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_delivery_guard_update28'',''trigger'',1,658,''CREATE TRIGGER astra_delivery_guard_update28 BEFORE UPDATE ON astra_broadcast_outbox03 WHEN NEW.state=''''sending'''' BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_notification_consent28 c USING(telegram_id)
 JOIN astra_consent_runtime28 m ON m.singleton=1
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND c.generation=p.generation AND u.notifications_enabled=1
 AND c.consent_version=''''daily-forecast-v1'''' AND c.consent_at IS NOT NULL AND c.revoked_at IS NULL AND m.version=''''consent28-v1'''' AND m.migration_done=1 AND m.delivery_quarantined=0) THEN RAISE(IGNORE) END;
END''),(''astra_erase'',''trigger'',1,561,''CREATE TRIGGER astra_erase AFTER DELETE ON astra_users BEGIN
  UPDATE astra_operations SET source_id=NULL WHERE source_id=OLD.telegram_id;
  UPDATE astra_users SET referrer_id=NULL WHERE referrer_id=OLD.telegram_id;
  DELETE FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_tarot_requests WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_operations WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_update_jobs WHERE telegram_id=OLD.telegram_id;
  DELETE FROM astra_broadcast_jobs WHERE telegram_id=OLD.telegram_id;
END''),(''astra_external_refunds'',''table'',1,326,''CREATE TABLE astra_external_refunds (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, order_id TEXT, payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL,
 source TEXT NOT NULL CHECK(source IN (''''api'''',''''message'''',''''reconcile'''')), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_forecast_daily'',''table'',1,878,''CREATE TABLE astra_forecast_daily (
 sign TEXT NOT NULL CHECK(sign IN (''''aries'''',''''taurus'''',''''gemini'''',''''cancer'''',''''leo'''',''''virgo'''',''''libra'''',''''scorpio'''',''''sagittarius'''',''''capricorn'''',''''aquarius'''',''''pisces'''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 locale TEXT NOT NULL CHECK(locale=''''ru''''),
 free_text TEXT NOT NULL CHECK(length(trim(free_text))>0),
 extended_text TEXT NOT NULL CHECK(length(trim(extended_text))>0),
 number INTEGER NOT NULL CHECK(number BETWEEN 1 AND 9),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''legacy-hash-v1''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(sign,day,locale)
)''),(''astra_forecast_daily_immutable'',''trigger'',1,145,''CREATE TRIGGER astra_forecast_daily_immutable BEFORE UPDATE ON astra_forecast_daily BEGIN
 SELECT RAISE(ABORT,''''Forecast cache is immutable'''');
END''),(''astra_forecast_erase'',''trigger'',1,144,''CREATE TRIGGER astra_forecast_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_forecast_unlocks WHERE telegram_id=OLD.telegram_id;
END''),(''astra_forecast_guard'',''trigger'',1,484,''CREATE TRIGGER astra_forecast_guard BEFORE INSERT ON astra_forecast_unlocks BEGIN
 SELECT CASE WHEN NEW.price<>4 OR date(NEW.day,''''+0 days'''') IS NULL OR date(NEW.day,''''+0 days'''')<>NEW.day
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND balance>=4)
   THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_forecast_daily WHERE sign=NEW.sign AND day=NEW.day AND locale=NEW.locale)
   THEN RAISE(ABORT,''''Forecast snapshot missing'''') END;
END''),(''astra_forecast_post'',''trigger'',1,355,''CREATE TRIGGER astra_forecast_post AFTER INSERT ON astra_forecast_unlocks BEGIN
 UPDATE astra_users SET balance=balance-4 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
  VALUES(''''forecast:extended:''''||NEW.telegram_id||'''':''''||NEW.day,NULL,NEW.telegram_id,-4,''''forecast:extended'''');
END''),(''astra_forecast_unlock_immutable'',''trigger'',1,147,''CREATE TRIGGER astra_forecast_unlock_immutable BEFORE UPDATE ON astra_forecast_unlocks BEGIN
 SELECT RAISE(ABORT,''''Paid forecast is immutable'''');
END''),(''astra_forecast_unlocks'',''table'',1,836,''CREATE TABLE astra_forecast_unlocks (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day),
 sign TEXT NOT NULL,
 locale TEXT NOT NULL CHECK(locale=''''ru''''),
 price INTEGER NOT NULL CHECK(price=4),
 result_text TEXT NOT NULL CHECK(length(trim(result_text))>0),
 engine_version TEXT NOT NULL CHECK(length(engine_version)>0),
 content_version TEXT NOT NULL CHECK(length(content_version)>0),
 number_algorithm_version TEXT NOT NULL CHECK(number_algorithm_version=''''legacy-hash-v1''''),
 source_tags TEXT NOT NULL CHECK(json_valid(source_tags)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(telegram_id,day),
 FOREIGN KEY(sign,day,locale) REFERENCES astra_forecast_daily(sign,day,locale)
)''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 2'')END;END'),('astra_tarot31_complete_20','trigger','CREATE TRIGGER astra_tarot31_complete_20 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''idx_policy_events_owner'',''index'',1,96,''CREATE INDEX idx_policy_events_owner ON astra_policy_events(telegram_id,processed,day,update_id)''),(''idx_reward_claims_owner'',''index'',1,81,''CREATE INDEX idx_reward_claims_owner ON astra_reward_claims(telegram_id,kind,day)''),(''idx_tarot25_offers29_owner'',''index'',1,109,''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''),(''idx_tarot25_purchases29_owner'',''index'',1,125,''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)''),(''idx_tarot30_cleanup'',''index'',1,79,''CREATE INDEX idx_tarot30_cleanup ON astra_tarot25_offers29(expires_at,offer_id)''),(''idx_tarot30_requests_day'',''index'',1,107,''CREATE INDEX idx_tarot30_requests_day ON astra_tarot30_requests(telegram_id,generation,created_at,original)''),(''idx_tarot30_requests_offer'',''index'',1,75,''CREATE INDEX idx_tarot30_requests_offer ON astra_tarot30_requests(offer_id)''),(''idx_tarot30_reuse'',''index'',1,114,''CREATE INDEX idx_tarot30_reuse ON astra_tarot25_offers29(telegram_id,generation,spread_id,theme,status,expires_at)''),(''idx_tarot31_intent_owner'',''index'',1,103,''CREATE INDEX idx_tarot31_intent_owner ON astra_tarot31_intents(telegram_id,generation,state,expires_at)''),(''idx_tarot_purchases26_owner'',''index'',1,100,''CREATE INDEX idx_tarot_purchases26_owner ON astra_tarot_purchases26(telegram_id,created_at,offer_id)''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 20'')END;END'),('astra_tarot31_complete_3','trigger','CREATE TRIGGER astra_tarot31_complete_3 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_notification_consent28'',''table'',1,1531,''CREATE TABLE astra_notification_consent28 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0),
 consent_version TEXT, consent_at INTEGER, source TEXT, grant_update_id INTEGER, grant_message_id INTEGER, revoked_at INTEGER,
 pending_hash TEXT, pending_revision INTEGER, pending_version TEXT, pending_created_at INTEGER, pending_expires_at INTEGER, pending_message_id INTEGER,
 CHECK((consent_version IS NULL AND consent_at IS NULL AND source IS NULL AND grant_update_id IS NULL AND grant_message_id IS NULL) OR
 (consent_version IS NOT NULL AND consent_at IS NOT NULL AND source IS NOT NULL AND grant_update_id IS NOT NULL AND grant_message_id IS NOT NULL AND consent_version=''''daily-forecast-v1'''' AND consent_at>0 AND source=''''explicit_private_button'''' AND grant_update_id>=0 AND grant_message_id>0)),
 CHECK((pending_hash IS NULL AND pending_revision IS NULL AND pending_version IS NULL AND pending_created_at IS NULL AND pending_expires_at IS NULL AND pending_message_id IS NULL) OR
 (pending_hash IS NOT NULL AND pending_revision IS NOT NULL AND pending_version IS NOT NULL AND pending_created_at IS NOT NULL AND pending_expires_at IS NOT NULL AND length(pending_hash)=64 AND pending_hash NOT GLOB ''''*[^a-f0-9]*'''' AND pending_revision=revision AND pending_version=''''daily-forecast-v1'''' AND pending_created_at>0 AND pending_expires_at=pending_created_at+900 AND (pending_message_id IS NULL OR pending_message_id>0)))
)''),(''astra_old_day_disabled26'',''trigger'',1,106,''CREATE TRIGGER astra_old_day_disabled26 BEFORE INSERT ON astra_policy_days BEGIN SELECT RAISE(IGNORE); END''),(''astra_old_reward_disabled26'',''trigger'',1,111,''CREATE TRIGGER astra_old_reward_disabled26 BEFORE INSERT ON astra_reward_claims BEGIN SELECT RAISE(IGNORE); END''),(''astra_old_shell_disabled26'',''trigger'',1,213,''CREATE TRIGGER astra_old_shell_disabled26 BEFORE INSERT ON astra_shell_rewards
 WHEN NOT EXISTS(SELECT 1 FROM astra_bonus_awards26 WHERE telegram_id=NEW.telegram_id AND kind=''''gpt6'''') BEGIN SELECT RAISE(IGNORE); END''),(''astra_operation_guard26'',''trigger'',1,255,''CREATE TRIGGER astra_operation_guard26 BEFORE INSERT ON astra_operations BEGIN
 SELECT CASE WHEN NEW.reason<>''''tarot'''' THEN RAISE(IGNORE) END;
 -- New -3 requests are obsolete. Fulfilment may only read a previously paid operation.
 SELECT RAISE(IGNORE);
END''),(''astra_operation_post'',''trigger'',1,511,''CREATE TRIGGER astra_operation_post AFTER INSERT ON astra_operations BEGIN
  UPDATE astra_users SET balance=balance+NEW.delta,
    last_gift_day=CASE WHEN NEW.reason=''''daily'''' THEN NEW.day ELSE last_gift_day END,
    channel_rewarded=CASE WHEN NEW.reason=''''channel'''' THEN 1 ELSE channel_rewarded END
    WHERE telegram_id=NEW.telegram_id;
  INSERT INTO astra_wallet_ledger(idempotency_key,operation_id,telegram_id,delta,reason)
    VALUES(NEW.operation_id,NEW.operation_id,NEW.telegram_id,NEW.delta,NEW.reason);
END''),(''astra_operations'',''table'',1,772,''CREATE TABLE astra_operations (
  operation_id TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  source_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
  reason TEXT NOT NULL CHECK(reason IN (''''daily'''',''''channel'''',''''referral'''',''''tarot'''')),
  delta INTEGER NOT NULL,
  day TEXT,
  result TEXT,
  delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''')),
  lease TEXT,
  lease_until INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK((reason=''''daily'''' AND delta=1 AND day IS NOT NULL) OR
        (reason IN (''''channel'''',''''referral'''') AND delta=5) OR
        (reason=''''tarot'''' AND delta=-3 AND result IS NOT NULL))
)''),(''astra_orders_delete26'',''trigger'',1,214,''CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
END''),(''astra_orders_index_new26'',''trigger'',1,160,''CREATE TRIGGER astra_orders_index_new26 AFTER INSERT ON astra_payment_orders26 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''),(''astra_orders_index_old26'',''trigger'',1,158,''CREATE TRIGGER astra_orders_index_old26 AFTER INSERT ON astra_payment_orders BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END''),(''astra_orders_insert26'',''trigger'',1,853,''CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders26(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,''''created''''),coalesce(NEW.delivery,''''pending''''),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END''),(''astra_orders_unindex_new26'',''trigger'',1,159,''CREATE TRIGGER astra_orders_unindex_new26 AFTER DELETE ON astra_payment_orders26 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''),(''astra_orders_unindex_old26'',''trigger'',1,157,''CREATE TRIGGER astra_orders_unindex_old26 AFTER DELETE ON astra_payment_orders BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END''),(''astra_orders_update26'',''trigger'',1,1076,''CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END''),(''astra_patch26'',''table'',1,791,''CREATE TABLE astra_patch26 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''policy-v3'''' CHECK(version=''''policy-v3''''),
 source_policy_idle INTEGER NOT NULL CHECK(source_policy_idle=1), enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 start_day TEXT,activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN(0,1)),notice_approved INTEGER NOT NULL DEFAULT 0 CHECK(notice_approved IN(0,1)),
 active_key_id TEXT, unsafe_until INTEGER NOT NULL DEFAULT 0,installed_at INTEGER NOT NULL DEFAULT(unixepoch()),migration_done INTEGER NOT NULL DEFAULT 0,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''+0 days'''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL),CHECK(enabled=0 OR (notice_approved=1 AND active_key_id IS NOT NULL))
)''),(''astra_patch_policy_guard26'',''trigger'',1,290,''CREATE TRIGGER astra_patch_policy_guard26 BEFORE UPDATE ON astra_patch26 WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR(OLD.activated=1 AND NEW.activated<>1) OR NEW.version<>OLD.version BEGIN SELECT RAISE(ABORT,''''Patch policy immutable''''); END''),(''astra_payment_anomalies'',''table'',1,332,''CREATE TABLE astra_payment_anomalies (
 charge_hash TEXT PRIMARY KEY, charge_id TEXT NOT NULL, payer_id INTEGER NOT NULL, payload TEXT NOT NULL, currency TEXT NOT NULL, xtr INTEGER NOT NULL,
 scope TEXT NOT NULL, reason TEXT NOT NULL, status TEXT NOT NULL DEFAULT ''''needs_review'''', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_audit'',''table'',1,150,''CREATE TABLE astra_payment_audit (
 audit_id TEXT PRIMARY KEY,kind TEXT NOT NULL,charge_hash TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_erase26'',''trigger'',1,329,''CREATE TRIGGER astra_payment_erase26 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders26 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders26 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts26 r WHERE r.order_id=astra_payment_orders26.order_id);
END''),(''astra_payment_order_index26'',''table'',1,110,''CREATE TABLE astra_payment_order_index26 (seq INTEGER PRIMARY KEY AUTOINCREMENT,order_id TEXT NOT NULL UNIQUE)''),(''astra_payment_order_snapshot'',''trigger'',1,481,''CREATE TRIGGER astra_payment_order_snapshot BEFORE UPDATE ON astra_payment_orders WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Order price snapshot immutable''''); END''),(''astra_payment_order_snapshot26'',''trigger'',1,485,''CREATE TRIGGER astra_payment_order_snapshot26 BEFORE UPDATE ON astra_payment_orders26 WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''''Order price snapshot immutable''''); END''),(''astra_payment_orders'',''table'',1,1158,''CREATE TABLE astra_payment_orders (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''''stars-pack-v1''''), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''created'''' CHECK(status IN (''''created'''',''''invoiced'''',''''confirmed'''',''''credited'''',''''refund_requested'''',''''refund_in_progress'''',''''refunded'''',''''needs_review'''')),
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''unknown'''',''''failed'''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=100) OR (package=25 AND xtr=25 AND dust=270) OR (package=50 AND xtr=50 AND dust=570))
)''),(''astra_payment_orders26'',''table'',1,1159,''CREATE TABLE astra_payment_orders26 (
 order_id TEXT PRIMARY KEY, payload TEXT NOT NULL UNIQUE CHECK(length(CAST(payload AS BLOB))<=128),
 owner_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL, payer_id INTEGER NOT NULL,
 request_key TEXT NOT NULL, package INTEGER NOT NULL, xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 price_version TEXT NOT NULL CHECK(price_version=''''stars-pack-v2''''), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')),
 terms_version TEXT NOT NULL, retention_days INTEGER NOT NULL CHECK(retention_days BETWEEN 180 AND 3650),
 status TEXT NOT NULL DEFAULT ''''created'''' CHECK(status IN (''''created'''',''''invoiced'''',''''confirmed'''',''''credited'''',''''refund_requested'''',''''refund_in_progress'''',''''refunded'''',''''needs_review'''')),
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN (''''pending'''',''''sending'''',''''sent'''',''''unknown'''',''''failed'''')),
 invoice_lease TEXT, precheckout_id TEXT UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(payer_id,request_key), CHECK((package=10 AND xtr=10 AND dust=40) OR (package=25 AND xtr=25 AND dust=110) OR (package=50 AND xtr=50 AND dust=240))
)''),(''astra_payment_purge'',''trigger'',1,931,''CREATE TRIGGER astra_payment_purge BEFORE DELETE ON astra_payment_orders BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''Unresolved debt blocks payment erasure'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts WHERE order_id=OLD.order_id;
END''),(''astra_payment_purge26'',''trigger'',1,947,''CREATE TRIGGER astra_payment_purge26 BEFORE DELETE ON astra_payment_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts26 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''''Unresolved debt blocks payment erasure'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts26 WHERE order_id=OLD.order_id;
END''),(''astra_payment_purge_closed'',''trigger'',1,432,''CREATE TRIGGER astra_payment_purge_closed AFTER DELETE ON astra_payment_orders
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''),(''astra_payment_purge_closed26'',''trigger'',1,436,''CREATE TRIGGER astra_payment_purge_closed26 AFTER DELETE ON astra_payment_orders26
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END''),(''astra_payment_receipt_guard'',''trigger'',1,766,''CREATE TRIGGER astra_payment_receipt_guard BEFORE INSERT ON astra_payment_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''paid'''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_payment_orders o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_payment_orders o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''XTR'''') THEN RAISE(ABORT,''''Payment snapshot mismatch'''') END;
END''),(''astra_payment_receipt_guard26'',''trigger'',1,766,''CREATE TRIGGER astra_payment_receipt_guard26 BEFORE INSERT ON astra_payment_receipts26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''''paid'''' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''''XTR'''') THEN RAISE(ABORT,''''Payment snapshot mismatch'''') END;
END''),(''astra_payment_receipt_immutable'',''trigger'',1,143,''CREATE TRIGGER astra_payment_receipt_immutable BEFORE UPDATE ON astra_payment_receipts BEGIN SELECT RAISE(ABORT,''''Payment proof immutable''''); END''),(''astra_payment_receipt_immutable26'',''trigger'',1,147,''CREATE TRIGGER astra_payment_receipt_immutable26 BEFORE UPDATE ON astra_payment_receipts26 BEGIN SELECT RAISE(ABORT,''''Payment proof immutable''''); END''),(''astra_payment_receipt_post'',''trigger'',1,1197,''CREATE TRIGGER astra_payment_receipt_post AFTER INSERT ON astra_payment_receipts BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''refunded'''' THEN 1 ELSE 0 END FROM astra_payment_orders WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''stars:''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''payment:stars'''' FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_payment_orders SET status=CASE WHEN NEW.kind=''''refunded'''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''refunded'''' WHEN (SELECT credited_dust FROM astra_payment_receipts WHERE charge_hash=NEW.charge_hash)>0 THEN ''''credited'''' ELSE ''''needs_review'''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 3'')END;END'),('astra_tarot31_complete_4','trigger','CREATE TRIGGER astra_tarot31_complete_4 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_payment_receipt_post26'',''trigger'',1,1189,''CREATE TRIGGER astra_payment_receipt_post26 AFTER INSERT ON astra_payment_receipts26 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''''refunded'''' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''''stars:''''||NEW.charge_hash,NEW.payer_id,credited_dust,''''payment:stars'''' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''''refunded'''' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''''refunded'''' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''''credited'''' ELSE ''''needs_review'''' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END''),(''astra_payment_receipts'',''table'',1,474,''CREATE TABLE astra_payment_receipts (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''paid'''',''''refunded'''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_receipts26'',''table'',1,478,''CREATE TABLE astra_payment_receipts26 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders26(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''''XTR''''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''''paid'''',''''refunded'''')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_payment_tombstones'',''table'',1,424,''CREATE TABLE astra_payment_tombstones (charge_hash TEXT PRIMARY KEY CHECK(length(charge_hash)=64), xtr INTEGER NOT NULL CHECK(xtr>0), dust INTEGER NOT NULL CHECK(dust>=0), credited_dust INTEGER NOT NULL CHECK(credited_dust>=0 AND credited_dust<=dust), scope TEXT NOT NULL CHECK(scope IN (''''test'''',''''production'''')), refunded INTEGER NOT NULL DEFAULT 0 CHECK(refunded IN (0,1)), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''),(''astra_policy'',''table'',1,757,''CREATE TABLE astra_policy (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL DEFAULT ''''policy-v2'''' CHECK(version=''''policy-v2''''),
 enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)), start_day TEXT,
 activated INTEGER NOT NULL DEFAULT 0 CHECK(activated IN (0,1)), migration_done INTEGER NOT NULL DEFAULT 0,
 stars_enabled INTEGER NOT NULL DEFAULT 0 CHECK(stars_enabled IN (0,1)), payment_scope TEXT CHECK(payment_scope IN (''''test'''',''''production'''')),
 support TEXT, terms_version TEXT, retention_days INTEGER NOT NULL DEFAULT 0, verified_bot_id INTEGER,
 CHECK(start_day IS NULL OR (length(start_day)=10 AND date(start_day,''''+0 days'''') IS NOT NULL AND date(start_day,''''+0 days'''')=start_day)),
 CHECK(activated=0 OR start_day IS NOT NULL)
)''),(''astra_policy_date_guard'',''trigger'',1,517,''CREATE TRIGGER astra_policy_date_guard BEFORE UPDATE ON astra_policy WHEN (OLD.start_day IS NOT NULL AND (NEW.start_day IS NULL OR NEW.start_day<>OLD.start_day)) OR (OLD.activated=1 AND NEW.activated<>1) OR (OLD.verified_bot_id IS NOT NULL AND (NEW.verified_bot_id IS NULL OR NEW.verified_bot_id<>OLD.verified_bot_id)) OR NEW.version<>OLD.version OR (OLD.payment_scope IS NOT NULL AND (NEW.payment_scope IS NULL OR NEW.payment_scope<>OLD.payment_scope)) BEGIN SELECT RAISE(ABORT,''''Policy cutover/scope immutable''''); END''),(''astra_policy_day_immutable'',''trigger'',1,130,''CREATE TRIGGER astra_policy_day_immutable BEFORE UPDATE ON astra_policy_days BEGIN SELECT RAISE(ABORT,''''Policy day immutable''''); END''),(''astra_policy_days'',''table'',1,365,''CREATE TABLE astra_policy_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day), streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id), PRIMARY KEY(telegram_id,day)
)''),(''astra_policy_erase'',''trigger'',1,888,''CREATE TRIGGER astra_policy_erase AFTER DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''pending'''',''''eligible'''') THEN ''''cancelled'''' ELSE status END WHERE referrer=OLD.telegram_id;
 DELETE FROM astra_referral_payouts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_referral_contracts WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_reward_claims WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_days WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_policy_events WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_user_policy WHERE telegram_id=OLD.telegram_id;
 UPDATE astra_payment_orders SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts r WHERE r.order_id=astra_payment_orders.order_id);
END''),(''astra_policy_events'',''table'',1,520,''CREATE TABLE astra_policy_events (
 update_id INTEGER PRIMARY KEY, telegram_id INTEGER REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT, source TEXT NOT NULL CHECK(source IN (''''message'''',''''callback'''',''''legacy'''')),
 legacy INTEGER NOT NULL CHECK(legacy IN (0,1)), processed INTEGER NOT NULL DEFAULT 0 CHECK(processed IN (0,1)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CHECK(legacy=1 OR (telegram_id IS NOT NULL AND length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day))
)''),(''astra_positive_debt'',''trigger'',1,505,''CREATE TRIGGER astra_positive_debt AFTER INSERT ON astra_wallet_ledger WHEN NEW.delta>0 AND EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=NEW.telegram_id AND debt>0) BEGIN
 INSERT INTO astra_debt_repayments(credit_key,ledger_key,generation,payer_id,amount) SELECT p.generation||'''':''''||NEW.idempotency_key,NEW.idempotency_key,p.generation,NEW.telegram_id,min(NEW.delta,a.debt) FROM astra_refund_accounts a JOIN astra_user_policy p ON p.telegram_id=a.payer_id WHERE a.payer_id=NEW.telegram_id;
END''),(''astra_processed_updates'',''table'',1,127,''CREATE TABLE astra_processed_updates (
  update_id INTEGER PRIMARY KEY,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_receipts_insert26'',''trigger'',1,870,''CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
END''),(''astra_referral_contracts'',''table'',1,453,''CREATE TABLE astra_referral_contracts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 referrer INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''''legacy'''',''''v2'''')),
 status TEXT NOT NULL CHECK(status IN (''''pending'''',''''eligible'''',''''paid'''',''''cancelled'''')), created_day TEXT NOT NULL, paid_day TEXT, CHECK(referrer IS NULL OR referrer<>invitee)
)''),(''astra_referral_payout_guard'',''trigger'',1,450,''CREATE TRIGGER astra_referral_payout_guard BEFORE INSERT ON astra_referral_payouts BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_referral_contracts c JOIN astra_users u ON u.telegram_id=c.referrer JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee=NEW.invitee AND c.mode=''''v2'''' AND c.status=''''eligible'''' AND i.zodiac IS NOT NULL AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=c.invitee)>=2)
 THEN RAISE(IGNORE) END;
END''),(''astra_referral_payout_post'',''trigger'',1,839,''CREATE TRIGGER astra_referral_payout_post AFTER INSERT ON astra_referral_payouts BEGIN
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''reward:''''||p.generation||'''':referrer:''''||c.generation,c.referrer,p.generation,''''referrer'''',NEW.day,14,c.generation FROM astra_referral_contracts c JOIN astra_user_policy p ON p.telegram_id=c.referrer WHERE c.invitee=NEW.invitee;
 INSERT INTO astra_reward_claims(claim_id,telegram_id,generation,kind,day,amount,reference)
 SELECT ''''reward:''''||generation||'''':invitee:''''||generation,invitee,generation,''''invitee'''',NEW.day,4,generation FROM astra_referral_contracts WHERE invitee=NEW.invitee;
 UPDATE astra_referral_contracts SET status=''''paid'''',paid_day=NEW.day WHERE invitee=NEW.invitee;
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.invitee;
END''),(''astra_referral_payouts'',''table'',1,203,''CREATE TABLE astra_referral_payouts (
 invitee INTEGER PRIMARY KEY REFERENCES astra_referral_contracts(invitee) ON DELETE CASCADE,
 day TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_referrer_erasing'',''trigger'',1,242,''CREATE TRIGGER astra_referrer_erasing BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_referral_contracts SET referrer=NULL,status=CASE WHEN status IN (''''pending'''',''''eligible'''') THEN ''''cancelled'''' ELSE status END WHERE referrer=OLD.telegram_id;
END''),(''astra_refund_account_erasing'',''trigger'',1,754,''CREATE TRIGGER astra_refund_account_erasing BEFORE DELETE ON astra_refund_accounts BEGIN
 SELECT CASE WHEN OLD.debt<>0 OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id) OR OLD.updated_at>=datetime(''''now'''',''''-''''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'''' days'''') THEN RAISE(ABORT,''''Refund account still required'''') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_external_refunds WHERE payer_id=OLD.payer_id);
 DELETE FROM astra_refund_settlements WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_external_refunds WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_payment_anomalies WHERE payer_id=OLD.payer_id;
 DELETE FROM astra_debt_repayments WHERE payer_id=OLD.payer_id;
END''),(''astra_refund_accounts'',''table'',1,165,''CREATE TABLE astra_refund_accounts (payer_id INTEGER PRIMARY KEY, debt INTEGER NOT NULL DEFAULT 0 CHECK(debt>=0), updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)''),(''astra_refund_notice_guard'',''trigger'',1,1107,''CREATE TRIGGER astra_refund_notice_guard BEFORE INSERT ON astra_external_refunds BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND refunded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_receipts26 r WHERE r.charge_hash=NEW.charge_hash AND (r.charge_id<>NEW.charge_id OR r.payer_id<>NEW.payer_id OR r.currency<>NEW.currency OR r.xtr<>NEW.xtr OR r.order_id<>NEW.order_id)) THEN RAISE(ABORT,''''Refund proof mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) AND NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND payer_id=NEW.payer_id AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash AND payer_id=NEW.payer_id AND currency=NEW.currency AND xtr=NEW.xtr) AND NOT EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash AND xtr=NEW.xtr AND scope=(SELECT payment_scope FROM astra_policy WHERE singleton=1)) THEN RAISE(ABORT,''''Refund needs known proof'''') END;
END''),(''astra_refund_notice_immutable'',''trigger'',1,141,''CREATE TRIGGER astra_refund_notice_immutable BEFORE UPDATE ON astra_external_refunds BEGIN SELECT RAISE(ABORT,''''Refund notice immutable''''); END''),(''astra_refund_notice_post'',''trigger'',1,1878,''CREATE TRIGGER astra_refund_notice_post AFTER INSERT ON astra_external_refunds BEGIN
 INSERT OR IGNORE INTO astra_all_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind)
 SELECT NEW.charge_id,NEW.charge_hash,o.order_id,NEW.payer_id,NEW.currency,NEW.xtr,o.dust,''''refunded'''' FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND NOT EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=o.order_id);
 INSERT INTO astra_refund_settlements(charge_hash,payer_id,reversed_dust,removed,debt_added)
 SELECT NEW.charge_hash,NEW.payer_id,coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0),min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)-min(coalesce(u.balance,0),coalesce(r.credited_dust,CASE WHEN t.refunded=0 THEN t.credited_dust ELSE 0 END,0)) FROM (SELECT 1) d LEFT JOIN astra_all_receipts26 r ON r.charge_hash=NEW.charge_hash LEFT JOIN astra_users u ON u.telegram_id=NEW.payer_id LEFT JOIN astra_payment_tombstones t ON t.charge_hash=NEW.charge_hash;
 INSERT OR IGNORE INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,0,0,scope,1 FROM astra_payment_anomalies WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_tombstones SET refunded=1 WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_all_orders26 SET status=''''refunded'''',updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id AND EXISTS(SELECT 1 FROM astra_all_receipts26 WHERE order_id=NEW.order_id AND charge_hash=NEW.charge_hash);
 UPDATE astra_refund_requests SET status=''''refunded'''',lease_until=0,updated_at=CURRENT_TIMESTAMP WHERE charge_hash=NEW.charge_hash;
 UPDATE astra_payment_anomalies SET status=''''refunded'''' WHERE charge_hash=NEW.charge_hash;
END''),(''astra_refund_request_audit'',''trigger'',1,246,''CREATE TRIGGER astra_refund_request_audit AFTER UPDATE ON astra_refund_requests BEGIN
 INSERT INTO astra_payment_audit(audit_id,kind,charge_hash) VALUES(lower(hex(randomblob(16))),''''refund_state:''''||OLD.status||'''':''''||NEW.status,NEW.charge_hash);
END''),(''astra_refund_requests'',''table'',1,393,''CREATE TABLE astra_refund_requests (
 charge_hash TEXT PRIMARY KEY, status TEXT NOT NULL DEFAULT ''''requested'''' CHECK(status IN (''''requested'''',''''in_progress'''',''''needs_review'''',''''refunded'''')),
 lease TEXT, lease_until INTEGER NOT NULL DEFAULT 0, attempts INTEGER NOT NULL DEFAULT 0, last_error TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)''),(''astra_refund_settlement_immutable'',''trigger'',1,151,''CREATE TRIGGER astra_refund_settlement_immutable BEFORE UPDATE ON astra_refund_settlements BEGIN SELECT RAISE(ABORT,''''Refund settlement immutable''''); END''),(''astra_refund_settlement_post'',''trigger'',1,575,''CREATE TRIGGER astra_refund_settlement_post AFTER INSERT ON astra_refund_settlements BEGIN
 UPDATE astra_users SET balance=balance-NEW.removed WHERE telegram_id=NEW.payer_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) SELECT ''''refund:''''||NEW.charge_hash,NEW.payer_id,-NEW.removed,''''refund:cash'''' WHERE EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id);
 INSERT INTO astra_refund_accounts(payer_id,debt) VALUES(NEW.payer_id,NEW.debt_added) ON CONFLICT(payer_id) DO UPDATE SET debt=debt+excluded.debt,updated_at=CURRENT_TIMESTAMP;
END''),(''astra_refund_settlements'',''table'',1,390,''CREATE TABLE astra_refund_settlements (
 charge_hash TEXT PRIMARY KEY REFERENCES astra_external_refunds(charge_hash), payer_id INTEGER NOT NULL,
 reversed_dust INTEGER NOT NULL CHECK(reversed_dust>=0), removed INTEGER NOT NULL CHECK(removed>=0), debt_added INTEGER NOT NULL CHECK(debt_added>=0),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, CHECK(removed+debt_added=reversed_dust)
)''),(''astra_register26'',''trigger'',1,1238,''CREATE TRIGGER astra_register26 AFTER INSERT ON astra_users BEGIN
 INSERT INTO astra_user_policy(telegram_id,generation,mode,registered_day) VALUES(NEW.telegram_id,lower(hex(randomblob(16))),''''legacy'''',date(NEW.created_at,''''+3 hours''''));
 UPDATE astra_users SET balance=0 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_bonus_profiles26(telegram_id,generation,mode,registered_day,seeded)
 SELECT telegram_id,generation,CASE WHEN EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR(start_day IS NOT NULL AND date(NEW.created_at,''''+3 hours'''')>=start_day)) THEN ''''new'''' ELSE ''''legacy'''' END,registered_day,1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''opening:''''||NEW.telegram_id,NEW.telegram_id,0,''''registration'''');
 INSERT INTO astra_bonus_referrals26(invitee,inviter,inviter_generation,invitee_generation,mode,status,created_day)
 SELECT NEW.telegram_id,NEW.referrer_id,i.generation,n.generation,CASE n.mode WHEN ''''new'''' THEN ''''new'''' ELSE ''''legacy'''' END,''''pending'''',n.registered_day FROM astra_bonus_profiles26 n JOIN astra_bonus_profiles26 i ON i.telegram_id=NEW.referrer_id WHERE n.telegram_id=NEW.telegram_id AND NEW.referrer_id<>NEW.telegram_id;
END''),(''astra_reward_claims'',''table'',1,852,''CREATE TABLE astra_reward_claims (
 claim_id TEXT PRIMARY KEY, telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL, policy_version TEXT NOT NULL DEFAULT ''''policy-v2'''' CHECK(policy_version=''''policy-v2''''),
 kind TEXT NOT NULL CHECK(kind IN (''''initial'''',''''daily'''',''''first3'''',''''weekly'''',''''thirty'''',''''channel'''',''''referrer'''',''''invitee'''')),
 day TEXT NOT NULL CHECK(length(day)=10 AND date(day,''''+0 days'''') IS NOT NULL AND date(day,''''+0 days'''')=day), amount INTEGER NOT NULL,
 reference TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE(telegram_id,generation,kind,reference),
 CHECK((kind IN (''''initial'''',''''thirty'''') AND amount=12) OR (kind IN (''''daily'''',''''first3'''') AND amount=3) OR (kind=''''weekly'''' AND amount=5) OR (kind=''''channel'''' AND amount=8) OR (kind=''''referrer'''' AND amount=14) OR (kind=''''invitee'''' AND amount=4))
)''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 4'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/11' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_5','trigger','CREATE TRIGGER astra_tarot31_complete_5 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_reward_guard'',''trigger'',1,2288,''CREATE TRIGGER astra_reward_guard BEFORE INSERT ON astra_reward_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day)
 OR NOT EXISTS(SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id) WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''initial'''' AND NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.telegram_id AND mode=''''v2'''') THEN RAISE(ABORT,''''Initial reward requires a new policy profile'''') END;
 SELECT CASE WHEN NEW.kind IN (''''daily'''',''''first3'''',''''weekly'''',''''thirty'''') AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''Reward requires a policy day'''') END;
 SELECT CASE WHEN NEW.kind=''''first3'''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) THEN RAISE(ABORT,''''Three-day condition missing'''') END;
 SELECT CASE WHEN NEW.kind=''''weekly'''' AND NOT EXISTS(SELECT 1 FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(ABORT,''''Weekly condition missing'''') END;
 SELECT CASE WHEN NEW.kind=''''thirty'''' AND (SELECT count(*) FROM astra_policy_days WHERE telegram_id=NEW.telegram_id AND day<=NEW.day)<30 THEN RAISE(ABORT,''''Thirty distinct dates required'''') END;
 SELECT CASE WHEN NEW.kind=''''channel'''' AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN (''''referrer'''',''''invitee'''') AND NOT EXISTS(SELECT 1 FROM astra_referral_payouts p JOIN astra_referral_contracts c ON c.invitee=p.invitee WHERE c.generation=NEW.reference AND c.mode=''''v2'''' AND c.status IN (''''pending'''',''''eligible'''') AND ((NEW.kind=''''referrer'''' AND c.referrer=NEW.telegram_id) OR (NEW.kind=''''invitee'''' AND c.invitee=NEW.telegram_id))) THEN RAISE(ABORT,''''Referral payout missing'''') END;
 SELECT CASE WHEN NEW.claim_id<>''''reward:''''||NEW.generation||'''':''''||NEW.kind||'''':''''||NEW.reference OR NEW.reference IS NULL OR (NEW.kind IN (''''daily'''',''''weekly'''') AND NEW.reference<>NEW.day) OR (NEW.kind IN (''''initial'''',''''first3'''',''''thirty'''',''''channel'''') AND NEW.reference<>''''once'''') THEN RAISE(ABORT,''''Noncanonical reward key'''') END;
END''),(''astra_reward_immutable'',''trigger'',1,130,''CREATE TRIGGER astra_reward_immutable BEFORE UPDATE ON astra_reward_claims BEGIN SELECT RAISE(ABORT,''''Reward claim immutable''''); END''),(''astra_shell_erase'',''trigger'',1,139,''CREATE TRIGGER astra_shell_erase AFTER DELETE ON astra_users BEGIN
  DELETE FROM astra_shell_rewards WHERE telegram_id=OLD.telegram_id;
END''),(''astra_shell_reward_guard'',''trigger'',1,232,''CREATE TRIGGER astra_shell_reward_guard BEFORE INSERT ON astra_shell_rewards BEGIN
  SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id)
    THEN RAISE(ABORT,''''Reward requires a profile'''') END;
END''),(''astra_shell_rewards'',''table'',1,249,''CREATE TABLE astra_shell_rewards (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  code TEXT NOT NULL CHECK(code=''''gpt6''''),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(telegram_id,code)
)''),(''astra_tarot25_complete29'',''trigger'',1,20677,''CREATE TRIGGER astra_tarot25_complete29 BEFORE UPDATE OF migration_done ON astra_tarot25_runtime29 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN OLD.migration_done=0 AND NEW.enabled<>0 THEN RAISE(ABORT,''''Tarot migration must complete OFF'''') END;
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_tarot25_erase29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_tarot25_ledger_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase Tarot ledger with profile'''''''');END''''),(''''astra_tarot25_ledger_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''''''Tarot ledger already exists'''''''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''''''tarot:v25'''''''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''''''tarot25:''''''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''''''Tarot ledger requires paid snapshot'''''''') END;
END''''),(''''astra_tarot25_ledger_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''''''tarot:v25'''''''' OR OLD.idempotency_key LIKE ''''''''tarot25:%'''''''' OR NEW.reason=''''''''tarot:v25'''''''' OR NEW.idempotency_key LIKE ''''''''tarot25:%'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot ledger immutable'''''''');END''''),(''''astra_tarot25_offer_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase Tarot offers with profile'''''''');END''''),(''''astra_tarot25_offer_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''''''open'''''''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''''''general'''''''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''''''Tarot offer gate/authority mismatch'''''''') END;
 SELECT CASE WHEN NEW.deck_version<>''''''''rws78-v1'''''''' OR NEW.engine_version<>''''''''tarot25-v1'''''''' OR NEW.spread_version<>''''''''tarot25-spreads-v1'''''''' OR NEW.snapshot_version<>''''''''tarot25-snapshot-v1'''''''' THEN RAISE(ABORT,''''''''Unsupported Tarot reader'''''''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''''''$.snapshot_version''''''''),'''''''''''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.deck_version''''''''),'''''''''''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.engine_version''''''''),'''''''''''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_version''''''''),'''''''''''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''''''$.spread_id''''''''),'''''''''''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''''''$.theme''''''''),'''''''''''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''''''$.text''''''''),'''''''''''''''')<>NEW.result THEN RAISE(ABORT,''''''''Tarot sna''),(''astra_tarot25_complete29'',''trigger'',4001,20677,''pshot metadata mismatch'''''''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''''''$.created_at'''''''') IS NOT ''''''''text'''''''' OR length(json_extract(NEW.snapshot_json,''''''''$.created_at''''''''))<>24 OR strftime(''''''''%Y-%m-%dT%H:%M:%fZ'''''''',json_extract(NEW.snapshot_json,''''''''$.created_at''''''''),''''''''+0 days'''''''') IS NOT json_extract(NEW.snapshot_json,''''''''$.created_at'''''''') THEN RAISE(ABORT,''''''''Invalid snapshot UTC'''''''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''''''$.cards''''''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''''''$.interpretation.positions''''''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''''''$.card_id'''''''')) FROM json_each(NEW.snapshot_json,''''''''$.cards''''''''))<>NEW.size THEN RAISE(ABORT,''''''''Invalid Tarot draw size/duplicates'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''''''$.cards'''''''') d WHERE coalesce(json_extract(d.value,''''''''$.card_id''''''''),'''''''''''''''') NOT IN(''''''''major-00'''''''',''''''''major-01'''''''',''''''''major-02'''''''',''''''''major-03'''''''',''''''''major-04'''''''',''''''''major-05'''''''',''''''''major-06'''''''',''''''''major-07'''''''',''''''''major-08'''''''',''''''''major-09'''''''',''''''''major-10'''''''',''''''''major-11'''''''',''''''''major-12'''''''',''''''''major-13'''''''',''''''''major-14'''''''',''''''''major-15'''''''',''''''''major-16'''''''',''''''''major-17'''''''',''''''''major-18'''''''',''''''''major-19'''''''',''''''''major-20'''''''',''''''''major-21'''''''',''''''''wands-ace'''''''',''''''''wands-02'''''''',''''''''wands-03'''''''',''''''''wands-04'''''''',''''''''wands-05'''''''',''''''''wands-06'''''''',''''''''wands-07'''''''',''''''''wands-08'''''''',''''''''wands-09'''''''',''''''''wands-10'''''''',''''''''wands-page'''''''',''''''''wands-knight'''''''',''''''''wands-queen'''''''',''''''''wands-king'''''''',''''''''cups-ace'''''''',''''''''cups-02'''''''',''''''''cups-03'''''''',''''''''cups-04'''''''',''''''''cups-05'''''''',''''''''cups-06'''''''',''''''''cups-07'''''''',''''''''cups-08'''''''',''''''''cups-09'''''''',''''''''cups-10'''''''',''''''''cups-page'''''''',''''''''cups-knight'''''''',''''''''cups-queen'''''''',''''''''cups-king'''''''',''''''''swords-ace'''''''',''''''''swords-02'''''''',''''''''swords-03'''''''',''''''''swords-04'''''''',''''''''swords-05'''''''',''''''''swords-06'''''''',''''''''swords-07'''''''',''''''''swords-08'''''''',''''''''swords-09'''''''',''''''''swords-10'''''''',''''''''swords-page'''''''',''''''''swords-knight'''''''',''''''''swords-queen'''''''',''''''''swords-king'''''''',''''''''pentacles-ace'''''''',''''''''pentacles-02'''''''',''''''''pentacles-03'''''''',''''''''pentacles-04'''''''',''''''''pentacles-05'''''''',''''''''pentacles-06'''''''',''''''''pentacles-07'''''''',''''''''pentacles-08'''''''',''''''''pentacles-09'''''''',''''''''pentacles-10'''''''',''''''''pentacles-page'''''''',''''''''pentacles-knight'''''''',''''''''pentacles-queen'''''''',''''''''pentacles-king'''''''') OR json_type(d.value,''''''''$.reversed'''''''') NOT IN(''''''''true'''''''',''''''''false'''''''') OR json_type(d.value,''''''''$.reversed'''''''') IS NULL
 OR coalesce(json_extract(d.value,''''''''$.position_id''''''''),'''''''''''''''')<>(SELECT json_extract(positions_json,''''''''$[''''''''||d.key||'''''''']'''''''') FROM astra_tarot25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].card_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.card_id'''''''')
 OR coalesce(json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].position_id''''''''),'''''''''''''''')<>json_extract(d.value,''''''''$.position_id'''''''')
 OR json_extract(NEW.snapshot_json,''''''''$.interpretation.positions[''''''''||d.key||''''''''].reversed'''''''') IS NOT json_extract(d.value,''''''''$.reversed'''''''')) THEN RAISE(ABORT,''''''''Forged Tarot draw'''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''false'''''''') OR
 (json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''text'''''''' AND length(trim(json_extract(NEW.snapshot_json,''''''''$.question''''''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''''''$.question_consent'''''''')=''''''''true'''''''')
 ),0) OR json_type(NEW.snapshot_json,''''''''$.question'''''''') IS NULL OR json_type(NEW.snapshot_json,''''''''$.question_consent'''''''') IS NULL THEN RAISE(ABORT,''''''''Question consent missing'''''''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''''''$.question'''''''')=''''''''null'''''''' THEN json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') ELSE ''''''''Вопрос: ''''''''||json_extract(NEW.snapshot_json,''''''''$.question'''''''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''''''$.interpretation.text'''''''') END THEN RAISE(ABORT,''''''''Tarot text mismatch'''''''') END;
END''''),(''''astra_tarot25_offer_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.up''),(''astra_tarot25_complete29'',''trigger'',8001,20677,''date_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''''''cancelled'''''''' OR OLD.status<>''''''''open'''''''' BEGIN SELECT RAISE(ABORT,''''''''Tarot offer immutable'''''''');END''''),(''''astra_tarot25_offers29'''',''''table'''',''''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''''''*[^a-f0-9]*''''''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''''''general'''''''',''''''''relations'''''''',''''''''work'''''''',''''''''choice'''''''',''''''''resources'''''''',''''''''self'''''''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''''''open'''''''' CHECK(status IN(''''''''open'''''''',''''''''cancelled'''''''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''''),(''''astra_tarot25_price_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_price_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''''''tarot25-prices-proposal-v1'''''''' OR NOT((NEW.spread_id=''''''''basic-3'''''''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["situation","obstacle","advice"]'''''''') OR (NEW.spread_id=''''''''relations-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''relations'''''''' AND NEW.positions_json=''''''''["self","between","care"]'''''''') OR (NEW.spread_id=''''''''work-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''work'''''''' AND NEW.positions_json=''''''''["task","means","practice"]'''''''') OR (NEW.spread_id=''''''''choice-3'''''''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''''''choice'''''''' AND NEW.positions_json=''''''''["criterion","tension","test"]'''''''') OR (NEW.spread_id=''''''''depth-5'''''''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["resource","barrier","tendency","step","integration"]'''''''') OR (NEW.spread_id=''''''''depth-7'''''''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["core","roots","inner","outer","obstacle","support","direction"]'''''''') OR (NEW.spread_id=''''''''celtic-10'''''''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''''''general'''''''' AND NEW.positions_json=''''''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''''''')) THEN RAISE(ABORT,''''''''Unsupported Tarot price'''''''') END;
END''''),(''''astra_tarot25_price_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''''''Tarot price version immutable'''''''');END''''),(''''astra_tarot25_prices29'''',''''table'''',''''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 5'')END;END'),('astra_tarot31_complete_6','trigger','CREATE TRIGGER astra_tarot31_complete_6 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot25_complete29'',''trigger'',12001,20677,'' INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''''),(''''astra_tarot25_purchase_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''''''Erase paid Tarot with profile'''''''');END''''),(''''astra_tarot25_purchase_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''''''tarot25:''''''''||NEW.offer_id) THEN RAISE(ABORT,''''''''Tarot debit already recorded'''''''') END;
 SELECT CASE WHEN NEW.delivery<>''''''''pending'''''''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''''''open'''''''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''''''Tarot purchase authority/funds/gate mismatch'''''''') END;
END''''),(''''astra_tarot25_purchase_post29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''''''tarot25:''''''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''''''tarot:v25'''''''');
END''''),(''''astra_tarot25_purchase_update29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''''''Paid Tarot snapshot immutable'''''''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''sent'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''sending'''''''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''''''sending'''''''' AND NEW.delivery IN(''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''''''pending'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''') AND NEW.delivery=''''''''cancelled'''''''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''''''Invalid Tarot delivery transition'''''''') END;
END''''),(''''astra_tarot25_purchases29'''',''''table'''',''''CREATE TABL''),(''astra_tarot25_complete29'',''trigger'',16001,20677,''E astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''''''pending'''''''' CHECK(delivery IN(''''''''pending'''''''',''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''unknown'''''''',''''''''rejected'''''''',''''''''cancelled'''''''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''''),(''''astra_tarot25_runtime29'''',''''table'''',''''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''''''tarot25-policy-v1'''''''' CHECK(version=''''''''tarot25-policy-v1''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''''''tarot25-prices-proposal-v1'''''''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''''),(''''astra_tarot25_runtime_delete29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''''''Tarot runtime required'''''''');END''''),(''''astra_tarot25_runtime_guard29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''''''Tarot migration must finish before enable'''''''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''''''Invalid Tarot runtime transition'''''''') END;
END''''),(''''astra_tarot25_runtime_insert29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''''),(''''astra_tarot25_runtime_revision29'''',''''trigger'''',''''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''''),(''''idx_tarot25_offers29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)''''),(''''idx_tarot25_purchases29_owner'''',''''index'''',''''CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR a.sql IS NOT e.sql)>0 THEN RAISE(ABORT,''''Tarot29 definition mismatch'''') END;
 SELECT CASE WHEN (WITH expected(price_version,spread_id,size,price,theme,positions_json) AS (VALUES (''''tarot25-prices-proposal-v1'''',''''basic-3'''',3,5,''''general'''',''''["situation","obstacle","advice"]''''),(''''tarot25-prices-proposal-v1'''',''''relations-3'''',3,8,''''relations'''',''''["self","between","care"]''''),(''''tarot25-prices-proposal-v1'''',''''work-3'''',3,8,''''work'''',''''["task","means","practice"]''''),(''''tarot25-prices-proposal-v1'''',''''choice-3'''',3,8,''''choice'''',''''["criterion","tension","test"]''''),(''''tarot25-prices-proposal-v1'''',''''depth-5'''',5,14,''''general'''',''''["resource","barrier","tendency","step","integration"]''''),(''''tarot25-prices-proposal-v1'''',''''depth-7'''',7,21,''''general'''',''''["core","roots","inner","outer","obstacle","support","direction"]''''),(''''tarot25-prices-proposal-v1'''',''''celtic-10'''',10,32,''''general'''',''''["''),(''astra_tarot25_complete29'',''trigger'',20001,20677,''present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''')) SELECT count(*) FROM expected e LEFT JOIN astra_tarot25_prices29 t USING(price_version,spread_id) WHERE t.size IS NOT e.size OR t.price IS NOT e.price OR t.theme IS NOT e.theme OR t.positions_json IS NOT e.positions_json)>0 THEN RAISE(ABORT,''''Tarot29 price data mismatch'''') END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_consent_runtime28 WHERE singleton=1 AND migration_done=1) OR NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND migration_done=1) OR (SELECT count(*) FROM astra_tarot25_prices29)<>7 THEN RAISE(ABORT,''''Tarot29 prerequisites incomplete'''') END;
END''),(''astra_tarot25_erase29'',''trigger'',1,219,''CREATE TRIGGER astra_tarot25_erase29 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot25_purchases29 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot25_offers29 WHERE telegram_id=OLD.telegram_id;
END''),(''astra_tarot25_ledger_delete29'',''trigger'',1,245,''CREATE TRIGGER astra_tarot25_ledger_delete29 BEFORE DELETE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase Tarot ledger with profile'''');END''),(''astra_tarot25_ledger_guard29'',''trigger'',1,611,''CREATE TRIGGER astra_tarot25_ledger_guard29 BEFORE INSERT ON astra_wallet_ledger WHEN NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=NEW.idempotency_key) THEN RAISE(ABORT,''''Tarot ledger already exists'''') END;
 SELECT CASE WHEN NEW.operation_id IS NOT NULL OR NEW.reason<>''''tarot:v25'''' OR NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 p WHERE ''''tarot25:''''||p.offer_id=NEW.idempotency_key AND p.telegram_id=NEW.telegram_id AND NEW.delta=-p.price) THEN RAISE(ABORT,''''Tarot ledger requires paid snapshot'''') END;
END''),(''astra_tarot25_ledger_update29'',''trigger'',1,270,''CREATE TRIGGER astra_tarot25_ledger_update29 BEFORE UPDATE ON astra_wallet_ledger WHEN OLD.reason=''''tarot:v25'''' OR OLD.idempotency_key LIKE ''''tarot25:%'''' OR NEW.reason=''''tarot:v25'''' OR NEW.idempotency_key LIKE ''''tarot25:%'''' BEGIN SELECT RAISE(ABORT,''''Tarot ledger immutable'''');END''),(''astra_tarot25_offer_delete29'',''trigger'',1,1003,''CREATE TRIGGER astra_tarot25_offer_delete29 BEFORE DELETE ON astra_tarot25_offers29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||OLD.offer_id) OR NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_claims c JOIN astra_tarot30_cleanup_runs r ON r.token=c.token JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_user_policy p ON p.telegram_id=OLD.telegram_id WHERE c.offer_id=OLD.offer_id AND c.telegram_id=OLD.telegram_id AND c.generation=OLD.generation AND p.generation=OLD.generation AND c.created_at=OLD.created_at AND c.expires_at=OLD.expires_at AND c.status=OLD.status AND OLD.expires_at+s.retention_seconds<=unixepoch() AND s.cleanup_enabled=1 AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision) THEN RAISE(ABORT,''''DRAFT_DELETE_REQUIRES_CLEANUP_UNPAID_PROOF'''') END;
END''),(''astra_tarot25_offer_guard29'',''trigger'',1,5389,''CREATE TRIGGER astra_tarot25_offer_guard29 BEFORE INSERT ON astra_tarot25_offers29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=NEW.offer_id OR (telegram_id=NEW.telegram_id AND generation=NEW.generation AND (request_key=NEW.request_key OR update_id=NEW.update_id))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.status<>''''open'''' OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1
 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id
 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.enabled=1 AND r.revision=NEW.policy_revision
 AND t.price=NEW.price AND t.size=NEW.size AND (t.theme=''''general'''' OR t.theme=NEW.theme) AND t.price_version=NEW.price_version) THEN RAISE(ABORT,''''Tarot offer gate/authority mismatch'''') END;
 SELECT CASE WHEN NEW.deck_version<>''''rws78-v1'''' OR NEW.spread_version<>''''tarot25-spreads-v1'''' OR NOT((NEW.engine_version=''''tarot25-v1'''' AND NEW.snapshot_version=''''tarot25-snapshot-v1'''') OR (NEW.engine_version=''''tarot25-v2'''' AND NEW.snapshot_version=''''tarot25-snapshot-v2'''' AND json_extract(NEW.snapshot_json,''''$.text_version'''')=''''rws78-interpretation-v2'''')) THEN RAISE(ABORT,''''Unsupported Tarot reader'''') END;
 SELECT CASE WHEN coalesce(json_extract(NEW.snapshot_json,''''$.snapshot_version''''),'''''''')<>NEW.snapshot_version OR coalesce(json_extract(NEW.snapshot_json,''''$.deck_version''''),'''''''')<>NEW.deck_version OR coalesce(json_extract(NEW.snapshot_json,''''$.engine_version''''),'''''''')<>NEW.engine_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_version''''),'''''''')<>NEW.spread_version OR coalesce(json_extract(NEW.snapshot_json,''''$.spread_id''''),'''''''')<>NEW.spread_id OR coalesce(json_extract(NEW.snapshot_json,''''$.theme''''),'''''''')<>NEW.theme OR coalesce(json_extract(NEW.snapshot_json,''''$.text''''),'''''''')<>NEW.result THEN RAISE(ABORT,''''Tarot snapshot metadata mismatch'''') END;
 SELECT CASE WHEN json_type(NEW.snapshot_json,''''$.created_at'''') IS NOT ''''text'''' OR length(json_extract(NEW.snapshot_json,''''$.created_at''''))<>24 OR strftime(''''%Y-%m-%dT%H:%M:%fZ'''',json_extract(NEW.snapshot_json,''''$.created_at''''),''''+0 days'''') IS NOT json_extract(NEW.snapshot_json,''''$.created_at'''') THEN RAISE(ABORT,''''Invalid snapshot UTC'''') END;
 SELECT CASE WHEN coalesce(json_array_length(NEW.snapshot_json,''''$.cards''''),0)<>NEW.size OR coalesce(json_array_length(NEW.snapshot_json,''''$.interpretation.positions''''),0)<>NEW.size
 OR (SELECT count(DISTINCT json_extract(value,''''$.card_id'''')) FROM json_each(NEW.snapshot_json,''''$.cards''''))<>NEW.size THEN RAISE(ABORT,''''Invalid Tarot draw size/duplicates'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM json_each(NEW.snapshot_json,''''$.cards'''') d WHERE coalesce(json_extract(d.value,''''$.card_id''''),'''''''') NOT IN(''''major-00'''',''''major-01'''',''''major-02'''',''''major-03'''',''''major-04'''',''''major-05'''',''''major-06'''',''''major-07'''',''''major-08'''',''''major-09'''',''''major-10'''',''''major-11'''',''''major-12'''',''''major-13'''',''''major-14'''',''''major-15'''',''''major-16'''',''''major-17'''',''''major-18'''',''''major-19'''',''''major-20'''',''''major-21'''',''''wands-ace'''',''''wands-02'''',''''wands-03'''',''''wands-04'''',''''wands-05'''',''''wands-06'''',''''wands-07'''',''''wands-08'''',''''wands-09'''',''''wands-10'''',''''wands-page'''',''''wands-knight'''',''''wands-queen'''',''''wands-king'''',''''cups-ace'''',''''cups-02'''',''''cups-03'''',''''cups-04'''',''''cups-05'''',''''cups-06'''',''''cups-07'''',''''cups-08'''',''''cups-09'''',''''cups-10'''',''''cups-page'''',''''cups-knight'''',''''cups-queen'''',''''cups-king'''',''''swords-ace'''',''''swords-02'''',''''swords-03'''',''''swords-04'''',''''swords-05'''',''''swords-06'''',''''swords-07'''',''''swords-08'''',''''swords-09'''',''''swords-10'''',''''swords-page'''',''''swords-knight'''',''''swords-queen'''',''''swords-king'''',''''pentacles-ace'''',''''pentacles-02'''',''''pentacles-03'''',''''pentacles-04'''',''''pentacles-05'''',''''pentacles-06'''',''''pentacles-07'''',''''pentacles-08'''',''''pentacles-09'''',''''pentacles-10'''',''''pentacles-page'''',''''pentacles-knight'''',''''pentacles-queen'''',''''pentacles-king'''') OR json_type(d.value,''''$.reversed'''') NOT IN(''''true'''',''''false'''') OR json_type(d.value,''''$.reversed'''') IS NULL
 OR coalesce(json_extract(d.value,''''$.position_id''''),'''''''')<>(SELECT json_extract(positions_json,''''$[''''||d.key||'''']'''') FROM astra_tarot''),(''astra_tarot25_offer_guard29'',''trigger'',4001,5389,''25_prices29 WHERE price_version=NEW.price_version AND spread_id=NEW.spread_id)
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].card_id''''),'''''''')<>json_extract(d.value,''''$.card_id'''')
 OR coalesce(json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].position_id''''),'''''''')<>json_extract(d.value,''''$.position_id'''')
 OR json_extract(NEW.snapshot_json,''''$.interpretation.positions[''''||d.key||''''].reversed'''') IS NOT json_extract(d.value,''''$.reversed'''')) THEN RAISE(ABORT,''''Forged Tarot draw'''') END;
 SELECT CASE WHEN NOT coalesce((
 (json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''false'''') OR
 (json_type(NEW.snapshot_json,''''$.question'''')=''''text'''' AND length(trim(json_extract(NEW.snapshot_json,''''$.question''''))) BETWEEN 1 AND 500 AND json_type(NEW.snapshot_json,''''$.question_consent'''')=''''true'''')
 ),0) OR json_type(NEW.snapshot_json,''''$.question'''') IS NULL OR json_type(NEW.snapshot_json,''''$.question_consent'''') IS NULL THEN RAISE(ABORT,''''Question consent missing'''') END;
 SELECT CASE WHEN NEW.result IS NOT CASE WHEN json_type(NEW.snapshot_json,''''$.question'''')=''''null'''' THEN json_extract(NEW.snapshot_json,''''$.interpretation.text'''') ELSE ''''Вопрос: ''''||json_extract(NEW.snapshot_json,''''$.question'''')||char(10)||char(10)||json_extract(NEW.snapshot_json,''''$.interpretation.text'''') END THEN RAISE(ABORT,''''Tarot text mismatch'''') END;
END''),(''astra_tarot25_offer_update29'',''trigger'',1,958,''CREATE TRIGGER astra_tarot25_offer_update29 BEFORE UPDATE ON astra_tarot25_offers29 WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at OR NEW.status<>''''cancelled'''' OR OLD.status<>''''open'''' BEGIN SELECT RAISE(ABORT,''''Tarot offer immutable'''');END''),(''astra_tarot25_offers29'',''table'',1,1255,''CREATE TABLE astra_tarot25_offers29 (
 offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''''*[^a-f0-9]*''''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key) BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(update_id>=0),
 spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''''general'''',''''relations'''',''''work'''',''''choice'''',''''resources'''',''''self'''')),size INTEGER NOT NULL,
 price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,
 deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json) AND length(CAST(snapshot_json AS BLOB))<=900000),result TEXT NOT NULL CHECK(length(result) BETWEEN 1 AND 60000),
 status TEXT NOT NULL DEFAULT ''''open'''' CHECK(status IN(''''open'''',''''cancelled'''')),created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL,
 UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id),CHECK(expires_at=created_at+900),
 FOREIGN KEY(price_version,spread_id) REFERENCES astra_tarot25_prices29(price_version,spread_id)
)''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 6'')END;END'),('astra_tarot31_complete_7','trigger','CREATE TRIGGER astra_tarot31_complete_7 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot25_price_delete29'',''trigger'',1,145,''CREATE TRIGGER astra_tarot25_price_delete29 BEFORE DELETE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_price_guard29'',''trigger'',1,1320,''CREATE TRIGGER astra_tarot25_price_guard29 BEFORE INSERT ON astra_tarot25_prices29 BEGIN
 SELECT CASE WHEN NEW.price_version<>''''tarot25-prices-proposal-v1'''' OR NOT((NEW.spread_id=''''basic-3'''' AND NEW.size=3 AND NEW.price=5 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["situation","obstacle","advice"]'''') OR (NEW.spread_id=''''relations-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''relations'''' AND NEW.positions_json=''''["self","between","care"]'''') OR (NEW.spread_id=''''work-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''work'''' AND NEW.positions_json=''''["task","means","practice"]'''') OR (NEW.spread_id=''''choice-3'''' AND NEW.size=3 AND NEW.price=8 AND NEW.theme=''''choice'''' AND NEW.positions_json=''''["criterion","tension","test"]'''') OR (NEW.spread_id=''''depth-5'''' AND NEW.size=5 AND NEW.price=14 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["resource","barrier","tendency","step","integration"]'''') OR (NEW.spread_id=''''depth-7'''' AND NEW.size=7 AND NEW.price=21 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["core","roots","inner","outer","obstacle","support","direction"]'''') OR (NEW.spread_id=''''celtic-10'''' AND NEW.size=10 AND NEW.price=32 AND NEW.theme=''''general'''' AND NEW.positions_json=''''["present","crossing","foundation","past","crown","near","self","environment","hopes","outcome"]'''')) THEN RAISE(ABORT,''''Unsupported Tarot price'''') END;
END''),(''astra_tarot25_price_update29'',''trigger'',1,145,''CREATE TRIGGER astra_tarot25_price_update29 BEFORE UPDATE ON astra_tarot25_prices29 BEGIN SELECT RAISE(ABORT,''''Tarot price version immutable'''');END''),(''astra_tarot25_prices29'',''table'',1,314,''CREATE TABLE astra_tarot25_prices29 (
 price_version TEXT NOT NULL,spread_id TEXT NOT NULL,size INTEGER NOT NULL CHECK(size IN(3,5,7,10)),price INTEGER NOT NULL CHECK(price IN(5,8,14,21,32)),
 theme TEXT NOT NULL,positions_json TEXT NOT NULL CHECK(json_valid(positions_json)),PRIMARY KEY(price_version,spread_id)
)''),(''astra_tarot25_purchase_delete29'',''trigger'',1,224,''CREATE TRIGGER astra_tarot25_purchase_delete29 BEFORE DELETE ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase paid Tarot with profile'''');END''),(''astra_tarot25_purchase_guard29'',''trigger'',1,1529,''CREATE TRIGGER astra_tarot25_purchase_guard29 BEFORE INSERT ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||NEW.offer_id) THEN RAISE(ABORT,''''Tarot debit already recorded'''') END;
 SELECT CASE WHEN NEW.delivery<>''''pending'''' OR NEW.attempts<>0 OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.not_before<>0 OR NEW.parts_sent<>0 OR NEW.last_code IS NOT NULL OR NEW.created_at<>unixepoch() OR NOT EXISTS(
 SELECT 1 FROM astra_tarot25_offers29 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id JOIN astra_tarot25_runtime29 r ON r.singleton=1
 WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND o.price=NEW.price AND o.price_version=NEW.price_version AND o.spread_id=NEW.spread_id AND o.theme=NEW.theme AND o.size=NEW.size AND o.snapshot_json=NEW.snapshot_json AND o.result=NEW.result AND o.deck_version=NEW.deck_version AND o.engine_version=NEW.engine_version AND o.spread_version=NEW.spread_version AND o.snapshot_version=NEW.snapshot_version AND p.generation=o.generation AND u.balance>=o.price
 AND o.status=''''open'''' AND o.expires_at>unixepoch() AND r.migration_done=1 AND r.enabled=1 AND r.price_version=o.price_version AND r.revision=o.policy_revision) THEN RAISE(ABORT,''''Tarot purchase authority/funds/gate mismatch'''') END;
END''),(''astra_tarot25_purchase_post29'',''trigger'',1,329,''CREATE TRIGGER astra_tarot25_purchase_post29 AFTER INSERT ON astra_tarot25_purchases29 BEGIN
 UPDATE astra_users SET balance=balance-NEW.price WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''''tarot25:''''||NEW.offer_id,NEW.telegram_id,-NEW.price,''''tarot:v25'''');
END''),(''astra_tarot25_purchase_update29'',''trigger'',1,1448,''CREATE TRIGGER astra_tarot25_purchase_update29 BEFORE UPDATE ON astra_tarot25_purchases29 BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.size IS NOT OLD.size OR NEW.snapshot_json IS NOT OLD.snapshot_json OR NEW.result IS NOT OLD.result OR NEW.deck_version IS NOT OLD.deck_version OR NEW.engine_version IS NOT OLD.engine_version OR NEW.spread_version IS NOT OLD.spread_version OR NEW.snapshot_version IS NOT OLD.snapshot_version OR NEW.created_at IS NOT OLD.created_at THEN RAISE(ABORT,''''Paid Tarot snapshot immutable'''') END;
 SELECT CASE WHEN NOT (
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''sent'''',''''rejected'''') AND NEW.delivery=''''sending'''' AND NEW.attempts=OLD.attempts+1 AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until>unixepoch() AND OLD.not_before<=unixepoch()) OR
 (OLD.delivery=''''sending'''' AND NEW.delivery IN(''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''') AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0) OR
 (OLD.delivery IN(''''pending'''',''''retry'''',''''unknown'''',''''rejected'''') AND NEW.delivery=''''cancelled'''' AND NEW.attempts=OLD.attempts AND NEW.lease IS OLD.lease AND NEW.lease_until=0)
 ) THEN RAISE(ABORT,''''Invalid Tarot delivery transition'''') END;
END''),(''astra_tarot25_purchases29'',''table'',1,1029,''CREATE TABLE astra_tarot25_purchases29 (
 offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot25_offers29(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,price INTEGER NOT NULL,price_version TEXT NOT NULL,spread_id TEXT NOT NULL,theme TEXT NOT NULL,size INTEGER NOT NULL,
 snapshot_json TEXT NOT NULL CHECK(json_valid(snapshot_json)),result TEXT NOT NULL,deck_version TEXT NOT NULL,engine_version TEXT NOT NULL,spread_version TEXT NOT NULL,snapshot_version TEXT NOT NULL,
 delivery TEXT NOT NULL DEFAULT ''''pending'''' CHECK(delivery IN(''''pending'''',''''sending'''',''''sent'''',''''retry'''',''''unknown'''',''''rejected'''',''''cancelled'''')),attempts INTEGER NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 3),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,not_before INTEGER NOT NULL DEFAULT 0,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 30),last_code INTEGER,
 created_at INTEGER NOT NULL DEFAULT(unixepoch()),updated_at INTEGER NOT NULL DEFAULT(unixepoch())
)''),(''astra_tarot25_runtime29'',''table'',1,429,''CREATE TABLE astra_tarot25_runtime29 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''''tarot25-policy-v1'''' CHECK(version=''''tarot25-policy-v1''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),
 price_version TEXT NOT NULL DEFAULT ''''tarot25-prices-proposal-v1'''',revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0)
)''),(''astra_tarot25_runtime_delete29'',''trigger'',1,141,''CREATE TRIGGER astra_tarot25_runtime_delete29 BEFORE DELETE ON astra_tarot25_runtime29 BEGIN SELECT RAISE(ABORT,''''Tarot runtime required'''');END''),(''astra_tarot25_runtime_guard29'',''trigger'',1,434,''CREATE TRIGGER astra_tarot25_runtime_guard29 BEFORE UPDATE ON astra_tarot25_runtime29 BEGIN
 SELECT CASE WHEN NEW.enabled=1 AND NEW.migration_done<>1 THEN RAISE(ABORT,''''Tarot migration must finish before enable'''') END;
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR (OLD.migration_done=1 AND NEW.migration_done<>1) THEN RAISE(ABORT,''''Invalid Tarot runtime transition'''') END;
END''),(''astra_tarot25_runtime_insert29'',''trigger'',1,198,''CREATE TRIGGER astra_tarot25_runtime_insert29 BEFORE INSERT ON astra_tarot25_runtime29 WHEN EXISTS(SELECT 1 FROM astra_tarot25_runtime29 WHERE singleton=NEW.singleton) BEGIN SELECT RAISE(IGNORE);END''),(''astra_tarot25_runtime_revision29'',''trigger'',1,267,''CREATE TRIGGER astra_tarot25_runtime_revision29 AFTER UPDATE OF enabled,price_version ON astra_tarot25_runtime29 WHEN NEW.enabled<>OLD.enabled OR NEW.price_version<>OLD.price_version BEGIN
 UPDATE astra_tarot25_runtime29 SET revision=revision+1 WHERE singleton=1;
END''),(''astra_tarot30_binding_delete'',''trigger'',1,221,''CREATE TRIGGER astra_tarot30_binding_delete BEFORE DELETE ON astra_tarot30_bindings WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id) BEGIN SELECT RAISE(ABORT,''''Erase draft binding with profile'''');END''),(''astra_tarot30_binding_guard'',''trigger'',1,837,''CREATE TRIGGER astra_tarot30_binding_guard BEFORE INSERT ON astra_tarot30_bindings BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day AND subject<>NEW.subject) THEN RAISE(ABORT,''''DRAFT_SUBJECT_MISMATCH'''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot30_bindings WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.day<>date(unixepoch(),''''unixepoch'''',''''+3 hours'''') OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) JOIN astra_tarot30_policy r ON r.singleton=1 WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND r.migration_done=1 AND r.write_enabled=1) THEN RAISE(ABORT,''''DRAFT_BINDING_AUTHORITY'''') END;
END''),(''astra_tarot30_binding_seed'',''trigger'',1,556,''CREATE TRIGGER astra_tarot30_binding_seed AFTER INSERT ON astra_tarot30_bindings BEGIN
 INSERT INTO astra_tarot30_quota(day,subject,used)SELECT NEW.day,NEW.subject,max(coalesce((SELECT used FROM astra_tarot30_quota WHERE day=NEW.day AND subject=NEW.subject),0),count(*)) FROM astra_tarot30_requests WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND original=1 AND created_at>=unixepoch(NEW.day||''''T00:00:00'''')-10800 AND created_at<unixepoch(NEW.day||''''T00:00:00'''')+75600 ON CONFLICT(day,subject)DO UPDATE SET used=max(used,excluded.used);
END''),(''astra_tarot30_binding_update'',''trigger'',1,139,''CREATE TRIGGER astra_tarot30_binding_update BEFORE UPDATE ON astra_tarot30_bindings BEGIN SELECT RAISE(ABORT,''''Draft binding immutable'''');END''),(''astra_tarot30_bindings'',''table'',1,320,''CREATE TABLE astra_tarot30_bindings(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,day TEXT NOT NULL REFERENCES astra_tarot30_days(day),subject TEXT NOT NULL CHECK(length(subject)=64 AND subject NOT GLOB ''''*[^a-f0-9]*''''),PRIMARY KEY(telegram_id,generation,day))''),(''astra_tarot30_claim_delete'',''trigger'',1,233,''CREATE TRIGGER astra_tarot30_claim_delete BEFORE DELETE ON astra_tarot30_cleanup_claims WHEN EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) BEGIN SELECT RAISE(ABORT,''''Cleanup claim requires atomic erase'''');END''),(''astra_tarot30_claim_update'',''trigger'',1,143,''CREATE TRIGGER astra_tarot30_claim_update BEFORE UPDATE ON astra_tarot30_cleanup_claims BEGIN SELECT RAISE(ABORT,''''Cleanup claim immutable'''');END''),(''astra_tarot30_cleanup_claim'',''trigger'',1,1055,''CREATE TRIGGER astra_tarot30_cleanup_claim BEFORE INSERT ON astra_tarot30_cleanup_claims BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot30_cleanup_runs r JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot25_offers29 o ON o.offer_id=NEW.offer_id JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE r.token=NEW.token AND r.finished_at=0 AND r.started_at=unixepoch() AND r.revision=s.revision AND s.cleanup_enabled=1 AND o.telegram_id=NEW.telegram_id AND o.generation=NEW.generation AND p.generation=o.generation AND o.created_at=NEW.created_at AND o.expires_at=NEW.expires_at AND o.status=NEW.status AND o.expires_at+s.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=o.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''''tarot25:''''||o.offer_id) AND(SELECT count(*) FROM astra_tarot30_cleanup_claims WHERE token=r.token)<r.batch_limit) THEN RAISE(ABORT,''''DRAFT_CLEANUP_CLAIM_REFUSED'''') END;
END''),(''astra_tarot30_cleanup_claims'',''table'',1,273,''CREATE TABLE astra_tarot30_cleanup_claims(offer_id TEXT PRIMARY KEY NOT NULL,token TEXT NOT NULL REFERENCES astra_tarot30_cleanup_runs(token),telegram_id INTEGER NOT NULL,generation TEXT NOT NULL,created_at INTEGER NOT NULL,expires_at INTEGER NOT NULL,status TEXT NOT NULL)''),(''astra_tarot30_cleanup_runs'',''table'',1,708,''CREATE TABLE astra_tarot30_cleanup_runs(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''''*[^a-f0-9]*''''),revision INTEGER NOT NULL,retention_seconds INTEGER NOT NULL,batch_limit INTEGER NOT NULL CHECK(typeof(batch_limit)=''''integer'''' AND batch_limit BETWEEN 1 AND 20),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted_count INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted_count)=''''integer'''' AND deleted_count BETWEEN 0 AND 20),payload_bytes INTEGER NOT NULL DEFAULT 0 CHECK(typeof(payload_bytes)=''''integer'''' AND payload_bytes>=0),quota_deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(quota_deleted)=''''integer'''' AND quota_deleted BETWEEN 0 AND 20))''),(''astra_tarot30_complete'',''trigger'',1,585,''CREATE TRIGGER astra_tarot30_complete BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN NEW.write_enabled<>0 OR NEW.cleanup_enabled<>0 OR (SELECT count(*) FROM sqlite_master WHERE type=''''trigger'''' AND name IN(''''astra_tarot30_complete_part_00'''',''''astra_tarot30_complete_part_01'''',''''astra_tarot30_complete_part_02'''',''''astra_tarot30_complete_part_03'''',''''astra_tarot30_complete_part_04'''',''''astra_tarot30_complete_part_05'''',''''astra_tarot30_complete_part_06''''))<>7 THEN RAISE(ABORT,''''Retention30 full completion checks and OFF gates required'''') END;
END''),(''astra_tarot30_complete_part_00'',''trigger'',1,28398,''CREATE TRIGGER astra_tarot30_complete_part_00 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_activity_days'''',''''table'''',''''CREATE TABLE astra_activity_days (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 day TEXT NOT NULL CHECK(length(day)=10 AND day GLOB ''''''''[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'''''''' AND date(day,''''''''+0 days'''''''') IS NOT NULL AND date(day,''''''''+0 days'''''''')=day),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 source TEXT NOT NULL CHECK(source IN (''''''''message'''''''',''''''''callback'''''''')),
 PRIMARY KEY(telegram_id,day)
)''''),(''''astra_activity_erase'''',''''trigger'''',''''CREATE TRIGGER astra_activity_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_activity_days WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_activity_guard'''',''''trigger'''',''''CREATE TRIGGER astra_activity_guard BEFORE INSERT ON astra_activity_days BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id
   AND zodiac IN (''''''''aries'''''''',''''''''taurus'''''''',''''''''gemini'''''''',''''''''cancer'''''''',''''''''leo'''''''',''''''''virgo'''''''',''''''''libra'''''''',''''''''scorpio'''''''',''''''''sagittarius'''''''',''''''''capricorn'''''''',''''''''aquarius'''''''',''''''''pisces''''''''))
 THEN RAISE(IGNORE) END;
END''''),(''''astra_all_orders26'''',''''view'''',''''CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id)''''),(''''astra_all_receipts26'''',''''view'''',''''CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26''''),(''''astra_bonus_aliases26'''',''''table'''',''''CREATE TABLE astra_bonus_aliases26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),
 owner_hash TEXT NOT NULL CHECK(length(owner_hash)=64),invitee_hash TEXT NOT NULL CHECK(length(invitee_hash)=64),PRIMARY KEY(telegram_id,key_id)
)''''),(''''astra_bonus_award_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_award_guard26 BEFORE INSERT ON astra_bonus_awards26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND notice_approved=1 AND active_key_id=NEW.key_id AND unsafe_until<=NEW.awarded_at)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 r JOIN astra_users u USING(telegram_id) WHERE r.telegram_id=NEW.telegram_id AND r.generation=NEW.generation AND r.seeded=1)
 OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 s WHERE s.generation=NEW.subject_generation AND s.seeded=1)
 THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_keys26 k WHERE (k.key_id=NEW.key_id OR EXISTS(SELECT 1 FROM astra_bonus_fences26 f WHERE f.key_id=k.key_id AND f.expires_at>NEW.awarded_at)) AND NOT EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=k.key_id)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''''''initial'''''''',''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''',''''''''channel'''''''',''''''''referrer'''''''',''''''''invitee'''''''',''''''''inviter_channel'''''''') AND NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE singleton=1 AND enabled=1 AND activated=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind NOT IN(''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_commands26 c JOIN astra_bonus_profiles26 s ON s.telegram_id=c.telegram_id WHERE s.generation=NEW.subject_generation AND ((NEW.kind IN(''''''''initial'''''''',''''''''legacy_initial'''''''') AND c.kind=''''''''initial'''''''') OR (NEW.kind=''''''''gpt6'''''''' AND c.kind=''''''''gpt6'''''''') OR (NEW.kind IN(''''''''channel'''''''',''''''''legacy_channel'''''''') AND c.kind=''''''''channel'''''''' AND c.verified_channel IS NOT NULL) OR (NEW.kind=''''''''legacy_daily'''''''' AND c.kind=''''''''legacy_daily'''''''') OR (NEW.kind IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''',''''''''invitee'''''''') AND c.kind=''''''''referral'''''''') OR (NEW.kind=''''''''inviter_channel'''''''' AND c.kind IN(''''''''referral'''''''',''''''''channel'''''''')))) THEN RAI''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 7'')END;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'schema3/ddl/12' check_name,count(*)violations FROM(WITH expected(name,type,definition)AS(VALUES ('astra_tarot31_complete_8','trigger','CREATE TRIGGER astra_tarot31_complete_8 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_00'',''trigger'',4001,28398,''SE(ABORT,''''''''Award requires command envelope'''''''') END;
 SELECT CASE WHEN NEW.award_id<>''''''''grant26:''''''''||NEW.generation||'''''''':''''''''||NEW.kind||'''''''':''''''''||NEW.reference THEN RAISE(ABORT,''''''''Invalid award key'''''''') END;
 SELECT CASE WHEN (NEW.kind IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''',''''''''invitee'''''''',''''''''inviter_channel'''''''') AND NEW.subject_generation<>NEW.reference) OR (NEW.kind NOT IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''',''''''''invitee'''''''',''''''''inviter_channel'''''''') AND NEW.subject_generation<>NEW.generation) OR (NEW.kind IN(''''''''daily'''''''',''''''''legacy_daily'''''''',''''''''weekly'''''''') AND NEW.reference<>NEW.day) OR (NEW.kind NOT IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''',''''''''invitee'''''''',''''''''inviter_channel'''''''',''''''''daily'''''''',''''''''legacy_daily'''''''',''''''''weekly'''''''') AND NEW.reference<>''''''''once'''''''') THEN RAISE(ABORT,''''''''Invalid award subject/reference'''''''') END;
 SELECT CASE WHEN NEW.kind IN(''''''''initial'''''''',''''''''legacy_initial'''''''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE generation=NEW.generation AND mode=CASE NEW.kind WHEN ''''''''initial'''''''' THEN ''''''''new'''''''' ELSE ''''''''legacy'''''''' END) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''gpt6'''''''' AND EXISTS(SELECT 1 FROM astra_shell_rewards WHERE telegram_id=NEW.telegram_id) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''''''channel'''''''',''''''''legacy_channel'''''''') AND NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND zodiac IS NOT NULL AND channel_rewarded=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''''''legacy_daily'''''''',''''''''legacy_channel'''''''') AND EXISTS(SELECT 1 FROM astra_patch26 WHERE activated=1 OR (start_day IS NOT NULL AND NEW.day>=start_day)) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''legacy_daily'''''''' AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.telegram_id AND last_gift_day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''''''Award requires a policy day'''''''') END;
 SELECT CASE WHEN NEW.kind=''''''''first3'''''''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak>=3) OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''''''first3'''''''')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''weekly'''''''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day AND streak%7=0) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''thirty'''''''' AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)<30 OR EXISTS(SELECT 1 FROM astra_reward_claims WHERE telegram_id=NEW.telegram_id AND kind=''''''''thirty'''''''')) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''',''''''''invitee'''''''') AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_users i ON i.telegram_id=c.invitee WHERE c.invitee_generation=NEW.reference AND c.status=''''''''pending'''''''' AND i.zodiac IS NOT NULL AND ((NEW.kind IN(''''''''referrer'''''''',''''''''legacy_referrer'''''''') AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) OR (NEW.kind=''''''''invitee'''''''' AND c.invitee=NEW.telegram_id AND c.mode=''''''''new''''''''))) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''inviter_channel'''''''' AND NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_awards26 a ON a.generation=c.invitee_generation AND a.kind=''''''''channel'''''''' AND a.amount=15 WHERE c.invitee_generation=NEW.reference AND c.status=''''''''paid'''''''' AND c.inviter=NEW.telegram_id AND c.inviter_generation=NEW.generation) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=CASE WHEN CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END IN(''''''''inviter_referral''''''),(''astra_tarot30_complete_part_00'',''trigger'',8001,28398,'''''',''''''''invitee_welcome'''''''',''''''''inviter_channel'''''''') THEN a.invitee_hash ELSE a.owner_hash END WHERE s.generation=NEW.subject_generation AND f.purpose=CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END AND f.reference=CASE WHEN NEW.kind IN(''''''''daily'''''''',''''''''legacy_daily'''''''',''''''''weekly'''''''') THEN NEW.day ELSE ''''''''once'''''''' END AND f.expires_at>NEW.awarded_at) THEN RAISE(IGNORE) END;
END''''),(''''astra_bonus_award_immutable26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_award_immutable26 BEFORE UPDATE ON astra_bonus_awards26 BEGIN SELECT RAISE(ABORT,''''''''Award immutable''''''''); END''''),(''''astra_bonus_award_post26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_award_post26 AFTER INSERT ON astra_bonus_awards26 BEGIN
 DELETE FROM astra_bonus_fences26 WHERE key_id=NEW.key_id AND purpose=CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END AND reference=CASE WHEN NEW.kind IN(''''''''daily'''''''',''''''''legacy_daily'''''''',''''''''weekly'''''''') THEN NEW.day ELSE ''''''''once'''''''' END AND expires_at<=NEW.awarded_at AND subject_hash IN(SELECT CASE WHEN CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END IN(''''''''inviter_referral'''''''',''''''''invitee_welcome'''''''',''''''''inviter_channel'''''''') THEN a.invitee_hash ELSE a.owner_hash END FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id);
 INSERT INTO astra_bonus_fences26(key_id,subject_hash,purpose,reference,awarded_at,expires_at)
 SELECT NEW.key_id,CASE WHEN CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END IN(''''''''inviter_referral'''''''',''''''''invitee_welcome'''''''',''''''''inviter_channel'''''''') THEN a.invitee_hash ELSE a.owner_hash END,CASE NEW.kind WHEN ''''''''legacy_initial'''''''' THEN ''''''''initial'''''''' WHEN ''''''''legacy_daily'''''''' THEN ''''''''daily'''''''' WHEN ''''''''legacy_channel'''''''' THEN ''''''''channel'''''''' WHEN ''''''''legacy_referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''referrer'''''''' THEN ''''''''inviter_referral'''''''' WHEN ''''''''invitee'''''''' THEN ''''''''invitee_welcome'''''''' ELSE NEW.kind END,CASE WHEN NEW.kind IN(''''''''daily'''''''',''''''''legacy_daily'''''''',''''''''weekly'''''''') THEN NEW.day ELSE ''''''''once'''''''' END,NEW.awarded_at,NEW.awarded_at+2592000 FROM astra_bonus_aliases26 a JOIN astra_bonus_profiles26 s USING(telegram_id) WHERE s.generation=NEW.subject_generation AND a.key_id=NEW.key_id;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''''''''Award fence not committed'''''''') END;
 UPDATE astra_users SET balance=balance+NEW.amount,channel_rewarded=CASE WHEN NEW.kind IN(''''''''channel'''''''',''''''''legacy_channel'''''''') THEN 1 ELSE channel_rewarded END,last_gift_day=CASE WHEN NEW.kind=''''''''legacy_daily'''''''' THEN NEW.day ELSE last_gift_day END WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(NEW.award_id,NEW.telegram_id,NEW.amount,''''''''reward:v3:''''''''||NEW.kind);
 INSERT OR IGNORE INTO astra_shell_rewards(telegram_id,code) SELECT NEW.telegram_id,''''''''gpt6'''''''' WHERE NEW.kind=''''''''gpt6'''''''';
END''''),(''''astra_bonus_awards26'''',''''table'''',''''CREATE TABLE astra_bonus_awards26 (
 award_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,
 subject_generation TEXT NOT NULL,kind TEXT NOT NULL,day TEXT NOT NULL,amount INTEGER NOT NULL,key_id TEX''),(''astra_tarot30_complete_part_00'',''trigger'',12001,28398,''T NOT NULL,reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,
 UNIQUE(generation,kind,reference),CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''')=day),
 CHECK((kind IN(''''''''initial'''''''',''''''''gpt6'''''''',''''''''legacy_channel'''''''',''''''''legacy_referrer'''''''',''''''''inviter_channel'''''''') AND amount=5) OR (kind=''''''''legacy_initial'''''''' AND amount=2) OR
 (kind=''''''''daily'''''''' AND amount=2) OR(kind=''''''''legacy_daily'''''''' AND amount=1) OR(kind IN(''''''''first3'''''''',''''''''invitee'''''''') AND amount=3) OR(kind=''''''''weekly'''''''' AND amount=4) OR(kind=''''''''thirty'''''''' AND amount=6) OR(kind=''''''''channel'''''''' AND amount=15) OR(kind=''''''''referrer'''''''' AND amount=10))
)''''),(''''astra_bonus_command_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_command_guard26 BEFORE INSERT ON astra_bonus_commands26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE notice_approved=1 AND active_key_id IS NOT NULL AND unsafe_until<=NEW.awarded_at) OR NOT EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=NEW.telegram_id AND seeded=1) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.kind=''''''''channel'''''''' AND (NEW.verified_channel IS NULL OR length(NEW.verified_channel)<6) THEN RAISE(ABORT,''''''''Verified membership required'''''''') END;
 -- Both referral credits must be eligible before either is posted. One existing right blocks the whole new pair.
 SELECT CASE WHEN NEW.kind=''''''''referral'''''''' AND (NOT EXISTS(SELECT 1 FROM astra_bonus_referrals26 c JOIN astra_bonus_profiles26 p ON p.telegram_id=c.inviter AND p.generation=c.inviter_generation JOIN astra_users u ON u.telegram_id=c.invitee WHERE c.invitee=NEW.telegram_id AND c.status=''''''''pending'''''''' AND p.seeded=1 AND u.zodiac IS NOT NULL)
 OR EXISTS(SELECT 1 FROM astra_bonus_aliases26 a JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.subject_hash=a.invitee_hash WHERE a.telegram_id=NEW.telegram_id AND f.purpose IN(''''''''inviter_referral'''''''',''''''''invitee_welcome'''''''') AND f.reference=''''''''once'''''''' AND f.expires_at>NEW.awarded_at)) THEN RAISE(IGNORE) END;
END''''),(''''astra_bonus_command_post26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_command_post26 AFTER INSERT ON astra_bonus_commands26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':initial:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''initial'''''''',NEW.day,5,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''initial'''''''' AND r.mode=''''''''new'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':legacy_initial:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''legacy_initial'''''''',NEW.day,2,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''initial'''''''' AND r.mode=''''''''legacy'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':gpt6:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''gpt6'''''''',NEW.day,5,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''gpt6'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':legacy_daily:''''''''||NEW.day,r.telegram_id,r.generation,r.generation,''''''''legacy_daily'''''''',NEW.day,1,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''legacy_daily'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':ch''),(''astra_tarot30_complete_part_00'',''trigger'',16001,28398,''annel:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''channel'''''''',NEW.day,15,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''channel'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':legacy_channel:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''legacy_channel'''''''',NEW.day,5,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''channel'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':referrer:''''''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''''''referrer'''''''',NEW.day,10,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''''''referral'''''''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''''''new'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':legacy_referrer:''''''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''''''legacy_referrer'''''''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind=''''''''referral'''''''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''''''legacy'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':invitee:''''''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''''''invitee'''''''',NEW.day,3,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.kind=''''''''referral'''''''' AND (SELECT mode FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id)=''''''''new'''''''');

 SELECT CASE WHEN NEW.kind=''''''''referral'''''''' AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 c WHERE c.invitee=NEW.telegram_id AND c.mode=''''''''new'''''''') AND ((SELECT count(*) FROM astra_bonus_awards26 a WHERE a.reference=(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND a.kind IN(''''''''referrer'''''''',''''''''invitee'''''''')) NOT IN(0,2)) THEN RAISE(ABORT,''''''''Referral pair incomplete'''''''') END;
 UPDATE astra_bonus_referrals26 SET status=''''''''paid'''''''',confirmed_day=NEW.day WHERE invitee=NEW.telegram_id AND NEW.kind=''''''''referral'''''''' AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a WHERE a.reference=invitee_generation AND a.kind IN(''''''''referrer'''''''',''''''''legacy_referrer''''''''));
 UPDATE astra_users SET referral_rewarded=1 WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id AND status=''''''''paid'''''''');
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,tele''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 8'')END;END'),('astra_tarot31_complete_9','trigger','CREATE TRIGGER astra_tarot31_complete_9 BEFORE UPDATE OF migration_done ON astra_tarot31_policy WHEN NEW.migration_done=1 BEGIN SELECT CASE WHEN (WITH expected(name,type,offset,total,fragment)AS(VALUES (''astra_tarot30_complete_part_00'',''trigger'',20001,28398,''gram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':inviter_channel:''''''''||(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),r.telegram_id,r.generation,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),''''''''inviter_channel'''''''',NEW.day,5,p.active_key_id,(SELECT invitee_generation FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id),NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=(SELECT inviter FROM astra_bonus_referrals26 WHERE invitee=NEW.telegram_id) AND (NEW.kind IN(''''''''channel'''''''',''''''''referral''''''''));
 DELETE FROM astra_bonus_commands26 WHERE command_id=NEW.command_id;
END''''),(''''astra_bonus_commands26'''',''''table'''',''''CREATE TABLE astra_bonus_commands26 (
 command_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 kind TEXT NOT NULL CHECK(kind IN(''''''''initial'''''''',''''''''gpt6'''''''',''''''''referral'''''''',''''''''channel'''''''',''''''''legacy_daily'''''''')),day TEXT NOT NULL,awarded_at INTEGER NOT NULL,verified_channel TEXT
)''''),(''''astra_bonus_day_guard26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_day_guard26 BEFORE INSERT ON astra_bonus_days26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_patch26 WHERE enabled=1 AND activated=1 AND notice_approved=1 AND NEW.day>=start_day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_policy_events e JOIN astra_users u ON u.telegram_id=e.telegram_id WHERE e.update_id=NEW.event_id AND e.telegram_id=NEW.telegram_id AND e.day=NEW.day AND e.legacy=0 AND u.zodiac IS NOT NULL) THEN RAISE(ABORT,''''''''Durable private event required'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day>NEW.day) AND NOT EXISTS(SELECT 1 FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=NEW.day) THEN RAISE(ABORT,''''''''Out-of-order day'''''''') END;
 SELECT CASE WHEN NEW.streak<>coalesce((SELECT streak FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id AND day=date(NEW.day,''''''''-1 day'''''''')),0)+1 THEN RAISE(ABORT,''''''''Invalid streak'''''''') END;
END''''),(''''astra_bonus_day_immutable26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_day_immutable26 BEFORE UPDATE ON astra_bonus_days26 BEGIN SELECT RAISE(ABORT,''''''''Day immutable''''''''); END''''),(''''astra_bonus_day_post26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_day_post26 AFTER INSERT ON astra_bonus_days26 BEGIN
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':daily:''''''''||NEW.day,r.telegram_id,r.generation,r.generation,''''''''daily'''''''',NEW.day,2,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (1);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':first3:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''first3'''''''',NEW.day,3,p.active_key_id,''''''''once'''''''',NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak>=3);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':weekly:''''''''||NEW.day,r.telegram_id,r.generation,r.generation,''''''''weekly'''''''',NEW.day,4,p.active_key_id,NEW.day,NEW.awarded_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND (NEW.streak%7=0);
INSERT OR IGNORE INTO astra_bonus_awards26(award_id,telegram_id,generation,subject_generation,kind,day,amount,key_id,reference,awarded_at)
 SELECT ''''''''grant26:''''''''||r.generation||'''''''':thirty:''''''''||''''''''once'''''''',r.telegram_id,r.generation,r.generation,''''''''thirty'''''''',NEW.day,6,p.active_key_id,''''''''once'''''''',NEW.awarded''),(''astra_tarot30_complete_part_00'',''trigger'',24001,28398,''_at
 FROM astra_bonus_profiles26 r JOIN astra_patch26 p ON p.singleton=1 WHERE r.telegram_id=NEW.telegram_id AND ((SELECT count(*) FROM astra_bonus_days26 WHERE telegram_id=NEW.telegram_id)>=30);
END''''),(''''astra_bonus_days26'''',''''table'''',''''CREATE TABLE astra_bonus_days26 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,streak INTEGER NOT NULL CHECK(streak>0),
 event_id INTEGER NOT NULL REFERENCES astra_policy_events(update_id),awarded_at INTEGER NOT NULL,PRIMARY KEY(telegram_id,day),CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''')=day)
)''''),(''''astra_bonus_erase26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_bonus_commands26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_days26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_aliases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_awards26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_bonus_referrals26 WHERE invitee=OLD.telegram_id;
 DELETE FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id;
END''''),(''''astra_bonus_fences26'''',''''table'''',''''CREATE TABLE astra_bonus_fences26 (
 key_id TEXT NOT NULL REFERENCES astra_bonus_keys26(key_id),subject_hash TEXT NOT NULL CHECK(length(subject_hash)=64),
 purpose TEXT NOT NULL CHECK(purpose IN(''''''''initial'''''''',''''''''daily'''''''',''''''''first3'''''''',''''''''weekly'''''''',''''''''thirty'''''''',''''''''gpt6'''''''',''''''''channel'''''''',''''''''invitee_welcome'''''''',''''''''inviter_referral'''''''',''''''''inviter_channel'''''''')),
 reference TEXT NOT NULL,awarded_at INTEGER NOT NULL,expires_at INTEGER NOT NULL CHECK(expires_at=awarded_at+2592000),
 PRIMARY KEY(key_id,subject_hash,purpose,reference)
)''''),(''''astra_bonus_keys26'''',''''table'''',''''CREATE TABLE astra_bonus_keys26 (key_id TEXT PRIMARY KEY,check_hmac TEXT NOT NULL CHECK(length(check_hmac)=64),added_at INTEGER NOT NULL)''''),(''''astra_bonus_profiles26'''',''''table'''',''''CREATE TABLE astra_bonus_profiles26 (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL UNIQUE,
 mode TEXT NOT NULL CHECK(mode IN(''''''''existing'''''''',''''''''legacy'''''''',''''''''new'''''''')),registered_day TEXT NOT NULL,seeded INTEGER NOT NULL DEFAULT 0 CHECK(seeded IN(0,1)),seed_cursor INTEGER NOT NULL DEFAULT 0
)''''),(''''astra_bonus_referral_immutable26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_referral_immutable26 BEFORE UPDATE ON astra_bonus_referrals26 WHEN NEW.invitee<>OLD.invitee OR NEW.invitee_generation<>OLD.invitee_generation OR NEW.inviter_generation IS NOT OLD.inviter_generation OR NEW.mode<>OLD.mode OR NEW.created_day<>OLD.created_day OR(NEW.inviter IS NOT OLD.inviter AND NEW.inviter IS NOT NULL) OR(OLD.status IN(''''''''paid'''''''',''''''''cancelled'''''''') AND NEW.status<>OLD.status) BEGIN SELECT RAISE(ABORT,''''''''Original referral contract immutable''''''''); END''''),(''''astra_bonus_referrals26'''',''''table'''',''''CREATE TABLE astra_bonus_referrals26 (
 invitee INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,inviter INTEGER REFERENCES astra_users(telegram_id) ON DELETE SET NULL,
 inviter_generation TEXT,invitee_generation TEXT NOT NULL UNIQUE,mode TEXT NOT NULL CHECK(mode IN(''''''''legacy'''''''',''''''''new'''''''')),
 status TEXT NOT NULL CHECK(status IN(''''''''pending'''''''',''''''''paid'''''''',''''''''cancelled'''''''')),created_day TEXT NOT NULL,confirmed_day TEXT,CHECK(inviter IS NULL OR inviter<>invitee)
)''''),(''''astra_bonus_referrer_erasing26'''',''''trigger'''',''''CREATE TRIGGER astra_bonus_referrer_erasing26 BEFORE DELETE ON astra_users BEGIN
 UPDATE astra_bonus_referrals26 SET inviter=NULL,status=CASE WHEN status=''''''''pending'''''''' THEN ''''''''cancelled'''''''' ELSE status END WHERE inviter=OLD.telegram_id;
 -- Never retain an un-HMACed deleted ID if observable old rights could not be seeded.
 UPDATE astra_patch26 SET unsafe_until=max(unsafe_until,unixepoch()+2592000) WHERE singleton=1 AND EXISTS(SELECT 1 FROM astra_bonus_profiles26 WHERE telegram_id=OLD.telegram_id AND seeded=0) AND EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE telegram_id=OLD.telegram_id AND delta>0 AND reason<>''''''''opening'''''''' AND unixepoch(created_at)>unixepoch()-2592000);
END''''),(''''a''),(''astra_tarot30_complete_part_00'',''trigger'',28001,28398,''stra_broadcast_erase03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_erase03 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id;
END'''')) SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND trim(a.sql)=e.sql WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''''Retention30 exact schema group 0 mismatch'''') END;
END''),(''astra_tarot30_complete_part_01'',''trigger'',1,27587,''CREATE TRIGGER astra_tarot30_complete_part_01 BEFORE UPDATE OF migration_done ON astra_tarot30_policy WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''astra_broadcast_guard03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_guard03 BEFORE INSERT ON astra_broadcast_outbox03 BEGIN
 SELECT CASE WHEN NEW.state<>''''''''sending'''''''' OR NEW.attempts<>1 THEN RAISE(ABORT,''''''''New broadcast starts with one sending attempt'''''''') END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_broadcast_jobs b WHERE b.telegram_id=NEW.telegram_id AND b.day=NEW.day)
  AND NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation AND u.zodiac=NEW.sign AND u.notifications_enabled=1 AND(u.last_broadcast_day IS NULL OR u.last_broadcast_day<>NEW.day)) THEN RAISE(IGNORE) END;
END''''),(''''astra_broadcast_jobs'''',''''table'''',''''CREATE TABLE astra_broadcast_jobs (
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  day TEXT NOT NULL,
  delivery TEXT NOT NULL DEFAULT ''''''''sending'''''''',
  PRIMARY KEY(telegram_id,day)
)''''),(''''astra_broadcast_legacy_guard03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_legacy_guard03 BEFORE INSERT ON astra_broadcast_jobs
 WHEN NOT EXISTS(SELECT 1 FROM astra_broadcast_outbox03 q WHERE q.telegram_id=NEW.telegram_id AND q.day=NEW.day AND q.state=''''''''sending'''''''')
 BEGIN SELECT RAISE(IGNORE); END''''),(''''astra_broadcast_marker03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_marker03 AFTER INSERT ON astra_broadcast_outbox03 BEGIN
 INSERT INTO astra_broadcast_jobs(telegram_id,day,delivery) VALUES(NEW.telegram_id,NEW.day,''''''''sending'''''''');
END''''),(''''astra_broadcast_outbox03'''',''''table'''',''''CREATE TABLE astra_broadcast_outbox03 (
 telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,day TEXT NOT NULL,
 generation TEXT NOT NULL,sign TEXT NOT NULL,state TEXT NOT NULL CHECK(state IN(''''''''sending'''''''',''''''''sent'''''''',''''''''retry'''''''',''''''''blocked'''''''',''''''''failed'''''''',''''''''unknown'''''''',''''''''cancelled'''''''',''''''''expired'''''''')),
 attempts INTEGER NOT NULL CHECK(attempts BETWEEN 1 AND 3),token TEXT NOT NULL,
 not_before INTEGER NOT NULL DEFAULT 0,last_try_at INTEGER NOT NULL,parts_sent INTEGER NOT NULL DEFAULT 0 CHECK(parts_sent BETWEEN 0 AND 2),
 last_code INTEGER,last_reason TEXT,updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(telegram_id,day),
 CHECK(length(day)=10 AND date(day,''''''''+0 days'''''''')=day)
)''''),(''''astra_broadcast_purge03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_purge03 BEFORE DELETE ON astra_broadcast_jobs BEGIN
 DELETE FROM astra_broadcast_outbox03 WHERE telegram_id=OLD.telegram_id AND day=OLD.day;
END''''),(''''astra_broadcast_runtime03'''',''''table'''',''''CREATE TABLE astra_broadcast_runtime03 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,
 cooldown_until INTEGER NOT NULL DEFAULT 0,migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1))
)''''),(''''astra_broadcast_sync03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_sync03 AFTER UPDATE ON astra_broadcast_outbox03 BEGIN
 UPDATE astra_broadcast_jobs SET delivery=CASE WHEN NEW.state IN(''''''''blocked'''''''',''''''''failed'''''''') THEN ''''''''rejected'''''''' ELSE NEW.state END WHERE telegram_id=NEW.telegram_id AND day=NEW.day;
 UPDATE astra_users SET last_broadcast_day=NEW.day WHERE telegram_id=NEW.telegram_id AND NEW.state=''''''''sent'''''''' AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_users SET notifications_enabled=0 WHERE telegram_id=NEW.telegram_id AND NEW.state=''''''''blocked'''''''' AND NEW.last_code=403 AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
END''''),(''''astra_broadcast_update_guard03'''',''''trigger'''',''''CREATE TRIGGER astra_broadcast_update_guard03 BEFORE UPDATE ON astra_broadcast_outbox03 BEGIN
 SEL''),(''astra_tarot30_complete_part_01'',''trigger'',4001,27587,''ECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.day<>OLD.day OR NEW.generation<>OLD.generation OR NEW.sign<>OLD.sign THEN RAISE(ABORT,''''''''Broadcast identity immutable'''''''') END;
 SELECT CASE WHEN NEW.state=''''''''sending'''''''' AND (OLD.state<>''''''''retry'''''''' OR NEW.attempts<>OLD.attempts+1 OR NEW.token=OLD.token) THEN RAISE(ABORT,''''''''Only due retry can restart'''''''') END;
 SELECT CASE WHEN NEW.state<>''''''''sending'''''''' AND(OLD.state NOT IN(''''''''sending'''''''',''''''''retry'''''''') OR NEW.attempts<>OLD.attempts OR NEW.token<>OLD.token) THEN RAISE(ABORT,''''''''Broadcast terminal state immutable'''''''') END;
END''''),(''''astra_consent_complete28'''',''''trigger'''',''''CREATE TRIGGER astra_consent_complete28 BEFORE UPDATE OF migration_done ON astra_consent_runtime28 WHEN NEW.migration_done=1 BEGIN
 SELECT CASE WHEN (WITH expected(name,type,sql) AS (VALUES (''''''''astra_consent_erase28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_consent_erase28 BEFORE DELETE ON astra_users BEGIN
 DELETE FROM astra_delivery_consent28 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_notification_consent28 WHERE telegram_id=OLD.telegram_id;
END''''''''),(''''''''astra_consent_insert28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_consent_insert28 BEFORE INSERT ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy p USING(telegram_id) WHERE u.telegram_id=NEW.telegram_id AND p.generation=NEW.generation) THEN RAISE(ABORT,''''''''''''''''Consent profile missing'''''''''''''''') END;
 SELECT CASE WHEN NEW.revision<>0 OR NEW.consent_at IS NOT NULL OR NEW.revoked_at IS NOT NULL THEN RAISE(ABORT,''''''''''''''''Consent starts pending'''''''''''''''') END;
END''''''''),(''''''''astra_consent_off28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_consent_off28 AFTER UPDATE OF notifications_enabled ON astra_users WHEN NEW.notifications_enabled=0 BEGIN
 UPDATE astra_notification_consent28 SET revision=revision+1,revoked_at=coalesce(revoked_at,unixepoch()),pending_hash=NULL, pending_revision=NULL, pending_version=NULL, pending_created_at=NULL, pending_expires_at=NULL, pending_message_id=NULL
 WHERE telegram_id=NEW.telegram_id AND ((consent_at IS NOT NULL AND revoked_at IS NULL) OR pending_hash IS NOT NULL);
END''''''''),(''''''''astra_consent_runtime28'''''''',''''''''table'''''''',''''''''CREATE TABLE astra_consent_runtime28 (
 singleton INTEGER PRIMARY KEY CHECK(singleton=1), version TEXT NOT NULL CHECK(version=''''''''''''''''consent28-v1''''''''''''''''),
 migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),
 delivery_quarantined INTEGER NOT NULL DEFAULT 1 CHECK(delivery_quarantined IN(0,1))
)''''''''),(''''''''astra_consent_sync28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_consent_sync28 AFTER UPDATE ON astra_notification_consent28 WHEN NEW.revision<>OLD.revision BEGIN
 UPDATE astra_users SET notifications_enabled=CASE WHEN NEW.consent_at IS NOT NULL AND NEW.revoked_at IS NULL THEN 1 ELSE 0 END WHERE telegram_id=NEW.telegram_id AND EXISTS(SELECT 1 FROM astra_user_policy p WHERE p.telegram_id=NEW.telegram_id AND p.generation=NEW.generation);
 UPDATE astra_broadcast_outbox03 SET state=''''''''''''''''cancelled'''''''''''''''',last_reason=''''''''''''''''consent_revision_changed'''''''''''''''' WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''''''''''''''''sending'''''''''''''''',''''''''''''''''retry'''''''''''''''');
END''''''''),(''''''''astra_consent_update28'''''''',''''''''trigger'''''''',''''''''CREATE TRIGGER astra_consent_update28 BEFORE UPDATE ON astra_notification_consent28 BEGIN
 SELECT CASE WHEN NEW.telegram_id<>OLD.telegram_id OR NEW.generation<>OLD.generation THEN RAISE(ABORT,''''''''''''''''Consent identity immutable'''''''''''''''') END;
 SELECT CASE WHEN NOT coalesce((
 (NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_message_id AND NEW.revoked_at IS OLD.revoked_at AND NEW.revision IS OLD.revision) OR
 (NEW.revision=OLD.revision+1 AND NEW.pending_hash IS NULL AND NEW.revoked_at IS NOT NULL AND NEW.consent_version IS OLD.consent_version AND NEW.consent_at IS OLD.consent_at AND NEW.source IS OLD.source AND NEW.grant_update_id IS OLD.grant_update_id AND NEW.grant_message_id IS OLD.grant_mes''))SELECT count(*) FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name AND a.type=e.type AND length(trim(a.sql))=e.total AND substr(trim(a.sql),e.offset,length(e.fragment))=e.fragment WHERE a.name IS NULL)<>0 THEN RAISE(ABORT,''Tarot31 exact DDL group 9'')END;END'),('astra_tarot31_erase','trigger','CREATE TRIGGER astra_tarot31_erase AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot31_intents WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot31_receipts WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot31_burst WHERE telegram_id=OLD.telegram_id;
END'),('astra_tarot31_gate','table','CREATE TABLE astra_tarot31_gate(ok INTEGER NOT NULL CHECK(ok=1))'),('astra_tarot31_gc','table','CREATE TABLE astra_tarot31_gc(token TEXT PRIMARY KEY NOT NULL CHECK(length(token)=32 AND token NOT GLOB ''*[^a-f0-9]*''),limit_rows INTEGER NOT NULL CHECK(typeof(limit_rows)=''integer'' AND limit_rows BETWEEN 1 AND 20),revision INTEGER NOT NULL CHECK(typeof(revision)=''integer'' AND revision>=0),retention_seconds INTEGER NOT NULL CHECK(typeof(retention_seconds)=''integer'' AND retention_seconds BETWEEN 3600 AND 2592000),started_at INTEGER NOT NULL DEFAULT(unixepoch()),finished_at INTEGER NOT NULL DEFAULT 0,deleted INTEGER NOT NULL DEFAULT 0 CHECK(typeof(deleted)=''integer'' AND deleted BETWEEN 0 AND 20))'),('astra_tarot31_gc_delete','trigger','CREATE TRIGGER astra_tarot31_gc_delete BEFORE DELETE ON astra_tarot31_gc BEGIN SELECT RAISE(ABORT,''GC aggregate immutable'');END'),('astra_tarot31_gc_execute','trigger','CREATE TRIGGER astra_tarot31_gc_execute AFTER INSERT ON astra_tarot31_gc BEGIN
 DELETE FROM astra_tarot31_intents WHERE offer_id IN(SELECT i.offer_id FROM astra_tarot31_intents i JOIN astra_users u USING(telegram_id) JOIN astra_user_policy g USING(telegram_id) WHERE g.generation=i.generation AND i.state<>''paid'' AND i.expires_at+NEW.retention_seconds<=unixepoch() AND NOT EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=i.offer_id) AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=i.offer_id)ORDER BY i.expires_at,i.offer_id LIMIT NEW.limit_rows);
 DELETE FROM astra_tarot31_burst WHERE(telegram_id,generation,window)IN(SELECT telegram_id,generation,window FROM astra_tarot31_burst WHERE window<unixepoch()/60-10 ORDER BY window LIMIT(SELECT limit_rows-deleted FROM astra_tarot31_gc WHERE token=NEW.token));
 UPDATE astra_tarot31_gc SET finished_at=unixepoch()WHERE token=NEW.token;
END'),('astra_tarot31_gc_insert','trigger','CREATE TRIGGER astra_tarot31_gc_insert BEFORE INSERT ON astra_tarot31_gc BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE token=NEW.token AND(limit_rows<>NEW.limit_rows OR revision<>NEW.revision OR retention_seconds<>NEW.retention_seconds))THEN RAISE(ABORT,''GC_TOKEN_MISMATCH'')END;
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_gc WHERE token=NEW.token)THEN RAISE(IGNORE)END;
 SELECT CASE WHEN NEW.started_at<>unixepoch() OR NEW.finished_at<>0 OR NEW.deleted<>0 OR NOT EXISTS(SELECT 1 FROM astra_tarot31_policy p JOIN astra_tarot30_policy s ON s.singleton=1 WHERE p.singleton=1 AND p.migration_done=1 AND p.cleanup_enabled=1 AND s.cleanup_enabled=1 AND NEW.revision=p.revision AND NEW.retention_seconds=s.retention_seconds AND NEW.limit_rows<=s.batch_limit)THEN RAISE(ABORT,''INTENT_GC_DISABLED'')END;
END'),('astra_tarot31_gc_update','trigger','CREATE TRIGGER astra_tarot31_gc_update BEFORE UPDATE ON astra_tarot31_gc BEGIN
 SELECT CASE WHEN OLD.finished_at<>0 OR NEW.token<>OLD.token OR NEW.limit_rows<>OLD.limit_rows OR NEW.revision<>OLD.revision OR NEW.retention_seconds<>OLD.retention_seconds OR NEW.started_at<>OLD.started_at OR NEW.deleted<OLD.deleted OR NEW.deleted>NEW.limit_rows OR(NEW.finished_at<>0 AND NEW.finished_at<>unixepoch())THEN RAISE(ABORT,''GC immutable'')END;
END'),('astra_tarot31_intent_delete','trigger','CREATE TRIGGER astra_tarot31_intent_delete BEFORE DELETE ON astra_tarot31_intents WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN
 SELECT CASE WHEN OLD.state=''paid'' OR EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id) OR EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id) OR OLD.expires_at+(SELECT retention_seconds FROM astra_tarot30_policy)>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_tarot31_gc r JOIN astra_tarot31_policy p ON p.singleton=1 WHERE r.finished_at=0 AND r.started_at=unixepoch() AND r.deleted<r.limit_rows AND p.cleanup_enabled=1)THEN RAISE(ABORT,''INTENT_DELETE_AUTHORITY'')END;
END'),('astra_tarot31_intent_erased','trigger','CREATE TRIGGER astra_tarot31_intent_erased AFTER DELETE ON astra_tarot31_intents BEGIN
 DELETE FROM astra_tarot31_questions WHERE offer_id=OLD.offer_id;
 UPDATE astra_tarot31_gc SET deleted=deleted+1 WHERE finished_at=0 AND started_at=unixepoch() AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id);
END'),('astra_tarot31_intent_insert','trigger','CREATE TRIGGER astra_tarot31_intent_insert BEFORE INSERT ON astra_tarot31_intents BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))THEN RAISE(ABORT,''INTENT_REQUEST_SEEN'') END;
 SELECT CASE WHEN NEW.state<>''quoted'' OR NEW.lease IS NOT NULL OR NEW.lease_until<>0 OR NEW.created_at<>unixepoch() OR NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_prices29 t ON t.price_version=r.price_version AND t.spread_id=NEW.spread_id WHERE u.telegram_id=NEW.telegram_id AND g.generation=NEW.generation AND r.enabled=1 AND r.migration_done=1 AND s.migration_done=1 AND s.write_enabled=1 AND p.migration_done=1 AND p.enabled=1 AND p.revision=NEW.intent_revision AND r.revision=NEW.policy_revision AND NEW.price_version=t.price_version AND NEW.price=t.price AND(t.theme=''general'' OR t.theme=NEW.theme))THEN RAISE(ABORT,''INTENT_GATE_OR_OWNER'')END;
 SELECT CASE WHEN(SELECT count(*) FROM astra_tarot31_intents WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND state IN(''quoted'',''sealing'',''sealed'') AND expires_at>unixepoch())>=(SELECT max_open FROM astra_tarot31_policy)THEN RAISE(ABORT,''INTENT_OPEN_LIMIT'')END;
 SELECT CASE WHEN coalesce((SELECT used FROM astra_tarot31_burst WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND window=unixepoch()/60),0)>=(SELECT burst_limit FROM astra_tarot31_policy)THEN RAISE(ABORT,''INTENT_BURST_LIMIT'')END;
 SELECT CASE WHEN(coalesce((SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1''),9223372036854775807))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;
END'),('astra_tarot31_intent_post','trigger','CREATE TRIGGER astra_tarot31_intent_post AFTER INSERT ON astra_tarot31_intents BEGIN
 INSERT INTO astra_tarot31_receipts VALUES(NEW.telegram_id,NEW.generation,NEW.request_key,NEW.update_id,NEW.offer_id,NEW.spread_id,NEW.theme);
 INSERT INTO astra_tarot31_burst VALUES(NEW.telegram_id,NEW.generation,unixepoch()/60,1)ON CONFLICT(telegram_id,generation,window)DO UPDATE SET used=used+1;
END'),('astra_tarot31_intent_update','trigger','CREATE TRIGGER astra_tarot31_intent_update BEFORE UPDATE ON astra_tarot31_intents BEGIN
 SELECT CASE WHEN NEW.offer_id IS NOT OLD.offer_id OR NEW.telegram_id IS NOT OLD.telegram_id OR NEW.generation IS NOT OLD.generation OR NEW.request_key IS NOT OLD.request_key OR NEW.update_id IS NOT OLD.update_id OR NEW.spread_id IS NOT OLD.spread_id OR NEW.theme IS NOT OLD.theme OR NEW.price IS NOT OLD.price OR NEW.price_version IS NOT OLD.price_version OR NEW.policy_revision IS NOT OLD.policy_revision OR NEW.intent_revision IS NOT OLD.intent_revision OR NEW.seed IS NOT OLD.seed OR NEW.created_at IS NOT OLD.created_at OR NEW.expires_at IS NOT OLD.expires_at THEN RAISE(ABORT,''Intent identity immutable'')END;
 SELECT CASE WHEN NOT((OLD.state=''quoted'' OR(OLD.state=''sealing'' AND OLD.lease_until<=unixepoch()))AND NEW.state=''sealing'' AND NEW.lease IS NOT NULL AND NEW.lease IS NOT OLD.lease AND NEW.lease_until=unixepoch()+30 AND OLD.expires_at>unixepoch() AND EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 JOIN astra_tarot31_policy p ON p.singleton=1 WHERE u.telegram_id=OLD.telegram_id AND g.generation=OLD.generation AND u.balance>=OLD.price AND r.enabled=1 AND r.revision=OLD.policy_revision AND s.write_enabled=1 AND p.enabled=1 AND p.revision=OLD.intent_revision) AND NOT EXISTS(SELECT 1 FROM astra_tarot31_questions WHERE offer_id=OLD.offer_id AND text IS NULL)
 OR OLD.state=''sealing'' AND NEW.state=''sealed'' AND NEW.lease IS NULL AND NEW.lease_until=0 AND EXISTS(SELECT 1 FROM astra_tarot25_offers29 WHERE offer_id=OLD.offer_id)
 OR OLD.state=''sealed'' AND NEW.state=''paid'' AND NEW.lease IS NULL AND NEW.lease_until=0 AND EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id)
 OR OLD.state IN(''quoted'',''sealed'') AND NEW.state=''cancelled'' AND NEW.lease IS NULL AND NEW.lease_until=0 AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=OLD.offer_id))THEN RAISE(ABORT,''INTENT_STATE_OR_FUNDS'')END;
END'),('astra_tarot31_intents','table','CREATE TABLE astra_tarot31_intents(offer_id TEXT PRIMARY KEY NOT NULL CHECK(length(offer_id)=32 AND offer_id NOT GLOB ''*[^a-f0-9]*''),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL CHECK(length(request_key)BETWEEN 1 AND 128),update_id INTEGER NOT NULL CHECK(typeof(update_id)=''integer'' AND update_id>=0),spread_id TEXT NOT NULL,theme TEXT NOT NULL CHECK(theme IN(''general'',''relations'',''work'',''choice'',''resources'')),price INTEGER NOT NULL,price_version TEXT NOT NULL,policy_revision INTEGER NOT NULL,intent_revision INTEGER NOT NULL,seed TEXT NOT NULL CHECK(length(seed)=64 AND seed NOT GLOB ''*[^a-f0-9]*''),state TEXT NOT NULL DEFAULT ''quoted'' CHECK(state IN(''quoted'',''sealing'',''sealed'',''paid'',''cancelled'')),lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at INTEGER NOT NULL DEFAULT(unixepoch()),expires_at INTEGER NOT NULL CHECK(expires_at=created_at+900),UNIQUE(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))'),('astra_tarot31_policy','table','CREATE TABLE astra_tarot31_policy(singleton INTEGER PRIMARY KEY CHECK(singleton=1),version TEXT NOT NULL DEFAULT ''tarot31-v1'' CHECK(version=''tarot31-v1''),migration_done INTEGER NOT NULL DEFAULT 0 CHECK(migration_done IN(0,1)),enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN(0,1)),questions_enabled INTEGER NOT NULL DEFAULT 0 CHECK(questions_enabled IN(0,1)),cleanup_enabled INTEGER NOT NULL DEFAULT 0 CHECK(cleanup_enabled IN(0,1)),max_open INTEGER NOT NULL DEFAULT 5 CHECK(typeof(max_open)=''integer'' AND max_open BETWEEN 1 AND 20),burst_limit INTEGER NOT NULL DEFAULT 20 CHECK(typeof(burst_limit)=''integer'' AND burst_limit BETWEEN 4 AND 100),revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)=''integer'' AND revision>=0))'),('astra_tarot31_policy_delete','trigger','CREATE TRIGGER astra_tarot31_policy_delete BEFORE DELETE ON astra_tarot31_policy BEGIN SELECT RAISE(ABORT,''Policy31 required'');END'),('astra_tarot31_policy_insert','trigger','CREATE TRIGGER astra_tarot31_policy_insert BEFORE INSERT ON astra_tarot31_policy WHEN EXISTS(SELECT 1 FROM astra_tarot31_policy)BEGIN SELECT RAISE(IGNORE);END'),('astra_tarot31_policy_update','trigger','CREATE TRIGGER astra_tarot31_policy_update BEFORE UPDATE ON astra_tarot31_policy BEGIN
 SELECT CASE WHEN NEW.singleton<>OLD.singleton OR NEW.version<>OLD.version OR NEW.revision<OLD.revision OR(OLD.migration_done=1 AND NEW.migration_done<>1) OR((NEW.enabled OR NEW.questions_enabled OR NEW.cleanup_enabled)AND NEW.migration_done<>1) THEN RAISE(ABORT,''Policy31 transition'') END;
 SELECT CASE WHEN(NEW.max_open<>OLD.max_open OR NEW.burst_limit<>OLD.burst_limit)AND(NEW.enabled OR OLD.enabled OR NEW.cleanup_enabled OR OLD.cleanup_enabled OR NEW.questions_enabled OR OLD.questions_enabled OR NEW.revision<>OLD.revision+1)THEN RAISE(ABORT,''Policy31 close gates and revise'') END;
END'),('astra_tarot31_purchase_guard','trigger','CREATE TRIGGER astra_tarot31_purchase_guard BEFORE INSERT ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE offer_id=NEW.offer_id)AND NOT EXISTS(SELECT 1 FROM astra_tarot25_purchases29 WHERE offer_id=NEW.offer_id)BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE i.offer_id=NEW.offer_id AND i.state=''sealed'' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.revision=i.intent_revision AND s.write_enabled=1)THEN RAISE(ABORT,''INTENT_PAYMENT_GATE'')END;
END'),('astra_tarot31_purchase_post','trigger','CREATE TRIGGER astra_tarot31_purchase_post AFTER INSERT ON astra_tarot25_purchases29 WHEN EXISTS(SELECT 1 FROM astra_tarot31_intents WHERE offer_id=NEW.offer_id)BEGIN
 UPDATE astra_tarot31_intents SET state=''paid'',lease=NULL,lease_until=0 WHERE offer_id=NEW.offer_id;
 UPDATE astra_tarot31_burst SET used=max(used-1,0)WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND window=(SELECT created_at/60 FROM astra_tarot31_intents WHERE offer_id=NEW.offer_id);
 DELETE FROM astra_tarot31_questions WHERE offer_id=NEW.offer_id;
END'),('astra_tarot31_question_delete','trigger','CREATE TRIGGER astra_tarot31_question_delete BEFORE DELETE ON astra_tarot31_questions WHEN EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_users u USING(telegram_id) WHERE i.offer_id=OLD.offer_id AND i.state IN(''sealing'',''sealed''))BEGIN SELECT RAISE(ABORT,''Question sealed'');END'),('astra_tarot31_question_insert','trigger','CREATE TRIGGER astra_tarot31_question_insert BEFORE INSERT ON astra_tarot31_questions BEGIN
 SELECT CASE WHEN NEW.consented_at<>unixepoch() OR NEW.text IS NOT NULL OR NEW.text_update IS NOT NULL OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.enabled=1 AND s.write_enabled=1 AND i.offer_id=NEW.offer_id AND g.generation=i.generation AND i.state=''quoted'' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.questions_enabled=1) OR EXISTS(SELECT 1 FROM astra_tarot31_questions q JOIN astra_tarot31_intents x ON x.offer_id=q.offer_id JOIN astra_tarot31_intents i ON i.offer_id=NEW.offer_id WHERE x.telegram_id=i.telegram_id AND x.generation=i.generation AND x.state=''quoted'' AND x.expires_at>unixepoch() AND q.text IS NULL AND x.offer_id<>i.offer_id)THEN RAISE(ABORT,''QUESTION_CONSENT_AUTHORITY'')END;
END'),('astra_tarot31_question_update','trigger','CREATE TRIGGER astra_tarot31_question_update BEFORE UPDATE ON astra_tarot31_questions BEGIN
 SELECT CASE WHEN NEW.offer_id<>OLD.offer_id OR NEW.policy_version<>OLD.policy_version OR NEW.consented_at<>OLD.consented_at OR NEW.consent_update<>OLD.consent_update OR NEW.consent_message<>OLD.consent_message OR OLD.text IS NOT NULL OR NEW.text IS NULL OR NEW.text_update IS NULL OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i JOIN astra_user_policy g USING(telegram_id) JOIN astra_tarot31_policy p ON p.singleton=1 JOIN astra_tarot25_runtime29 r ON r.singleton=1 JOIN astra_tarot30_policy s ON s.singleton=1 WHERE r.enabled=1 AND s.write_enabled=1 AND i.offer_id=NEW.offer_id AND i.generation=g.generation AND i.state=''quoted'' AND i.expires_at>unixepoch() AND p.enabled=1 AND p.questions_enabled=1)THEN RAISE(ABORT,''QUESTION_IMMUTABLE_OR_EXPIRED'')END;
END'),('astra_tarot31_questions','table','CREATE TABLE astra_tarot31_questions(offer_id TEXT PRIMARY KEY NOT NULL REFERENCES astra_tarot31_intents(offer_id)ON DELETE CASCADE,policy_version TEXT NOT NULL CHECK(policy_version=''tarot-question-consent-v1''),consented_at INTEGER NOT NULL DEFAULT(unixepoch()),consent_update INTEGER NOT NULL CHECK(typeof(consent_update)=''integer'' AND consent_update>=0),consent_message INTEGER NOT NULL CHECK(typeof(consent_message)=''integer'' AND consent_message>0),text TEXT CHECK(text IS NULL OR(length(text)BETWEEN 1 AND 500 AND length(CAST(text AS BLOB))<=2000)),text_update INTEGER CHECK(text_update IS NULL OR(typeof(text_update)=''integer'' AND text_update>consent_update)))'),('astra_tarot31_receipt_delete','trigger','CREATE TRIGGER astra_tarot31_receipt_delete BEFORE DELETE ON astra_tarot31_receipts WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)BEGIN SELECT RAISE(ABORT,''Erase receipt with profile'');END'),('astra_tarot31_receipt_insert','trigger','CREATE TRIGGER astra_tarot31_receipt_insert BEFORE INSERT ON astra_tarot31_receipts BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_tarot31_receipts WHERE telegram_id=NEW.telegram_id AND generation=NEW.generation AND(request_key=NEW.request_key OR update_id=NEW.update_id))OR NOT EXISTS(SELECT 1 FROM astra_tarot31_intents i WHERE i.offer_id=NEW.offer_id AND i.telegram_id=NEW.telegram_id AND i.generation=NEW.generation AND i.request_key=NEW.request_key AND i.update_id=NEW.update_id AND i.spread_id=NEW.spread_id AND i.theme=NEW.theme)THEN RAISE(ABORT,''INTENT_RECEIPT_AUTHORITY'')END;
END'),('astra_tarot31_receipt_update','trigger','CREATE TRIGGER astra_tarot31_receipt_update BEFORE UPDATE ON astra_tarot31_receipts BEGIN SELECT RAISE(ABORT,''Intent receipt immutable'');END'),('astra_tarot31_receipts','table','CREATE TABLE astra_tarot31_receipts(telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id)ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,update_id INTEGER NOT NULL,offer_id TEXT NOT NULL UNIQUE,spread_id TEXT NOT NULL,theme TEXT NOT NULL,PRIMARY KEY(telegram_id,generation,request_key),UNIQUE(telegram_id,generation,update_id))'),('astra_tarot_erase26','trigger','CREATE TRIGGER astra_tarot_erase26 AFTER DELETE ON astra_users BEGIN
 DELETE FROM astra_tarot_purchases26 WHERE telegram_id=OLD.telegram_id;
 DELETE FROM astra_tarot_offers26 WHERE telegram_id=OLD.telegram_id;
END'),('astra_tarot_guard26','trigger','CREATE TRIGGER astra_tarot_guard26 BEFORE INSERT ON astra_tarot_purchases26 BEGIN
 SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_tarot_offers26 o JOIN astra_users u ON u.telegram_id=o.telegram_id JOIN astra_user_policy p ON p.telegram_id=u.telegram_id WHERE o.offer_id=NEW.offer_id AND o.telegram_id=NEW.telegram_id AND o.generation=p.generation AND o.price=NEW.price AND u.balance>=NEW.price) THEN RAISE(IGNORE) END;
END'),('astra_tarot_immutable26','trigger','CREATE TRIGGER astra_tarot_immutable26 BEFORE UPDATE ON astra_tarot_purchases26 WHEN NEW.offer_id<>OLD.offer_id OR NEW.telegram_id<>OLD.telegram_id OR NEW.price<>OLD.price OR NEW.result<>OLD.result OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Paid Tarot immutable''); END'),('astra_tarot_offers26','table','CREATE TABLE astra_tarot_offers26 (
 offer_id TEXT PRIMARY KEY,telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,generation TEXT NOT NULL,request_key TEXT NOT NULL,
 price INTEGER NOT NULL DEFAULT 5 CHECK(price=5),created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,UNIQUE(telegram_id,generation,request_key)
)'),('astra_tarot_post26','trigger','CREATE TRIGGER astra_tarot_post26 AFTER INSERT ON astra_tarot_purchases26 BEGIN
 UPDATE astra_users SET balance=balance-5 WHERE telegram_id=NEW.telegram_id;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason) VALUES(''tarot26:''||NEW.offer_id,NEW.telegram_id,-5,''tarot:v2'');
END'),('astra_tarot_purchases26','table','CREATE TABLE astra_tarot_purchases26 (
 offer_id TEXT PRIMARY KEY REFERENCES astra_tarot_offers26(offer_id),telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 price INTEGER NOT NULL CHECK(price=5),result TEXT NOT NULL CHECK(length(trim(result))>0),delivery TEXT NOT NULL DEFAULT ''pending'' CHECK(delivery IN(''pending'',''sending'',''sent'',''retry'',''unknown'',''rejected'')),
 lease TEXT,lease_until INTEGER NOT NULL DEFAULT 0,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_tarot_requests','table','CREATE TABLE astra_tarot_requests (
  request_key TEXT PRIMARY KEY,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  operation_id TEXT NOT NULL
)'),('astra_update_jobs','table','CREATE TABLE astra_update_jobs (
  update_id INTEGER PRIMARY KEY,
  telegram_id INTEGER,
  status TEXT NOT NULL DEFAULT ''working'' CHECK(status IN (''working'',''done'')),
  lease TEXT NOT NULL,
  lease_until INTEGER NOT NULL,
  notification_target INTEGER,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_user_policy','table','CREATE TABLE astra_user_policy (
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL UNIQUE, mode TEXT NOT NULL CHECK(mode IN (''legacy'',''v2'')), registered_day TEXT NOT NULL
)'),('astra_users','table','CREATE TABLE astra_users (
  telegram_id INTEGER PRIMARY KEY,
  zodiac TEXT,
  balance INTEGER NOT NULL DEFAULT 2 CHECK (balance >= 0),
  referrer_id INTEGER,
  referral_rewarded INTEGER NOT NULL DEFAULT 0,
  channel_rewarded INTEGER NOT NULL DEFAULT 0,
  notifications_enabled INTEGER NOT NULL DEFAULT 1,
  last_gift_day TEXT,
  last_broadcast_day TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('astra_wallet_ledger','table','CREATE TABLE astra_wallet_ledger (
  idempotency_key TEXT PRIMARY KEY,
  operation_id TEXT UNIQUE REFERENCES astra_operations(operation_id) ON DELETE CASCADE,
  telegram_id INTEGER NOT NULL REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
  delta INTEGER NOT NULL,
  reason TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)'),('idx_astra_broadcast','index','CREATE INDEX idx_astra_broadcast
  ON astra_users (notifications_enabled, last_broadcast_day, telegram_id)'),('idx_astra_jobs_owner','index','CREATE INDEX idx_astra_jobs_owner ON astra_update_jobs(telegram_id)'),('idx_astra_ledger_history','index','CREATE INDEX idx_astra_ledger_history
 ON astra_wallet_ledger(telegram_id,created_at DESC,idempotency_key DESC)'),('idx_astra_ledger_owner','index','CREATE INDEX idx_astra_ledger_owner ON astra_wallet_ledger(telegram_id)'),('idx_astra_ops_owner','index','CREATE INDEX idx_astra_ops_owner ON astra_operations(telegram_id, reason, delivery)'),('idx_astra_tarot_requests_owner','index','CREATE INDEX idx_astra_tarot_requests_owner ON astra_tarot_requests(telegram_id)'),('idx_bonus_awards26_owner','index','CREATE INDEX idx_bonus_awards26_owner ON astra_bonus_awards26(telegram_id,kind,day)'),('idx_bonus_fences26_expiry','index','CREATE INDEX idx_bonus_fences26_expiry ON astra_bonus_fences26(expires_at)'),('idx_broadcast_jobs_day03','index','CREATE INDEX idx_broadcast_jobs_day03 ON astra_broadcast_jobs(day,telegram_id)'),('idx_broadcast_outbox03_due','index','CREATE INDEX idx_broadcast_outbox03_due ON astra_broadcast_outbox03(day,state,not_before,telegram_id)'),('idx_consent28_active','index','CREATE INDEX idx_consent28_active ON astra_notification_consent28(telegram_id,generation,revision) WHERE consent_at IS NOT NULL AND revoked_at IS NULL'),('idx_consent28_pending','index','CREATE INDEX idx_consent28_pending ON astra_notification_consent28(pending_expires_at) WHERE pending_hash IS NOT NULL'),('idx_forecast_daily_day','index','CREATE INDEX idx_forecast_daily_day ON astra_forecast_daily(day)'),('idx_forecast_unlocks_day','index','CREATE INDEX idx_forecast_unlocks_day ON astra_forecast_unlocks(day)'),('idx_payment_orders26_owner','index','CREATE INDEX idx_payment_orders26_owner ON astra_payment_orders26(payer_id,created_at DESC,order_id DESC)'),('idx_payment_orders36_owner','index','CREATE INDEX idx_payment_orders36_owner ON astra_payment_orders36(payer_id,created_at DESC,order_id DESC)'),('idx_payment_orders_owner','index','CREATE INDEX idx_payment_orders_owner ON astra_payment_orders(payer_id,created_at DESC,order_id DESC)'),('idx_policy_events_owner','index','CREATE INDEX idx_policy_events_owner ON astra_policy_events(telegram_id,processed,day,update_id)'),('idx_reward_claims_owner','index','CREATE INDEX idx_reward_claims_owner ON astra_reward_claims(telegram_id,kind,day)'),('idx_tarot25_offers29_owner','index','CREATE INDEX idx_tarot25_offers29_owner ON astra_tarot25_offers29(telegram_id,generation,created_at,offer_id)'),('idx_tarot25_purchases29_owner','index','CREATE INDEX idx_tarot25_purchases29_owner ON astra_tarot25_purchases29(telegram_id,generation,created_at DESC,offer_id DESC)'),('idx_tarot30_cleanup','index','CREATE INDEX idx_tarot30_cleanup ON astra_tarot25_offers29(expires_at,offer_id)'),('idx_tarot30_requests_day','index','CREATE INDEX idx_tarot30_requests_day ON astra_tarot30_requests(telegram_id,generation,created_at,original)'),('idx_tarot30_requests_offer','index','CREATE INDEX idx_tarot30_requests_offer ON astra_tarot30_requests(offer_id)'),('idx_tarot30_reuse','index','CREATE INDEX idx_tarot30_reuse ON astra_tarot25_offers29(telegram_id,generation,spread_id,theme,status,expires_at)'),('idx_tarot31_intent_owner','index','CREATE INDEX idx_tarot31_intent_owner ON astra_tarot31_intents(telegram_id,generation,state,expires_at)'),('idx_tarot_purchases26_owner','index','CREATE INDEX idx_tarot_purchases26_owner ON astra_tarot_purchases26(telegram_id,created_at,offer_id)'),('storage251_identity','trigger','CREATE TRIGGER storage251_identity BEFORE UPDATE ON astra_storage251 WHEN NEW.singleton IS NOT OLD.singleton OR NEW.version IS NOT OLD.version BEGIN SELECT RAISE(ABORT,''DRAFT_STORAGE_COUNTER_IMMUTABLE'');END'),('storage251_question_guard','trigger','CREATE TRIGGER storage251_question_guard BEFORE UPDATE OF text ON astra_tarot31_questions BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN(SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+coalesce(length(CAST(NEW.text AS BLOB)),0)-coalesce(length(CAST(OLD.text AS BLOB)),0)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_question_update','trigger','CREATE TRIGGER storage251_question_update AFTER UPDATE OF text ON astra_tarot31_questions BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+coalesce(length(CAST(NEW.text AS BLOB)),0)-coalesce(length(CAST(OLD.text AS BLOB)),0)WHERE singleton=1;END'),('storage251_required','trigger','CREATE TRIGGER storage251_required BEFORE DELETE ON astra_storage251 BEGIN SELECT RAISE(ABORT,''DRAFT_STORAGE_COUNTER_REQUIRED'');END'),('storage251_tarot25_offers29_delete','trigger','CREATE TRIGGER storage251_tarot25_offers29_delete AFTER DELETE ON astra_tarot25_offers29 BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(4096+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)))WHERE singleton=1;END'),('storage251_tarot25_offers29_guard','trigger','CREATE TRIGGER storage251_tarot25_offers29_guard BEFORE INSERT ON astra_tarot25_offers29 BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(4096+length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot25_offers29_insert','trigger','CREATE TRIGGER storage251_tarot25_offers29_insert AFTER INSERT ON astra_tarot25_offers29 BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(4096+length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))WHERE singleton=1;END'),('storage251_tarot25_purchases29_delete','trigger','CREATE TRIGGER storage251_tarot25_purchases29_delete AFTER DELETE ON astra_tarot25_purchases29 BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(4096+length(CAST(OLD.snapshot_json AS BLOB))+length(CAST(OLD.result AS BLOB)))WHERE singleton=1;END'),('storage251_tarot25_purchases29_guard','trigger','CREATE TRIGGER storage251_tarot25_purchases29_guard BEFORE INSERT ON astra_tarot25_purchases29 BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(4096+length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot25_purchases29_insert','trigger','CREATE TRIGGER storage251_tarot25_purchases29_insert AFTER INSERT ON astra_tarot25_purchases29 BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(4096+length(CAST(NEW.snapshot_json AS BLOB))+length(CAST(NEW.result AS BLOB)))WHERE singleton=1;END'),('storage251_tarot30_requests_delete','trigger','CREATE TRIGGER storage251_tarot30_requests_delete AFTER DELETE ON astra_tarot30_requests BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(512)WHERE singleton=1;END'),('storage251_tarot30_requests_guard','trigger','CREATE TRIGGER storage251_tarot30_requests_guard BEFORE INSERT ON astra_tarot30_requests BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(512)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot30_requests_insert','trigger','CREATE TRIGGER storage251_tarot30_requests_insert AFTER INSERT ON astra_tarot30_requests BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(512)WHERE singleton=1;END'),('storage251_tarot31_burst_delete','trigger','CREATE TRIGGER storage251_tarot31_burst_delete AFTER DELETE ON astra_tarot31_burst BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(128)WHERE singleton=1;END'),('storage251_tarot31_burst_guard','trigger','CREATE TRIGGER storage251_tarot31_burst_guard BEFORE INSERT ON astra_tarot31_burst BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(128)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot31_burst_insert','trigger','CREATE TRIGGER storage251_tarot31_burst_insert AFTER INSERT ON astra_tarot31_burst BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(128)WHERE singleton=1;END'),('storage251_tarot31_intents_delete','trigger','CREATE TRIGGER storage251_tarot31_intents_delete AFTER DELETE ON astra_tarot31_intents BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(1024)WHERE singleton=1;END'),('storage251_tarot31_intents_guard','trigger','CREATE TRIGGER storage251_tarot31_intents_guard BEFORE INSERT ON astra_tarot31_intents BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(1024)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot31_intents_insert','trigger','CREATE TRIGGER storage251_tarot31_intents_insert AFTER INSERT ON astra_tarot31_intents BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(1024)WHERE singleton=1;END'),('storage251_tarot31_questions_delete','trigger','CREATE TRIGGER storage251_tarot31_questions_delete AFTER DELETE ON astra_tarot31_questions BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(512+coalesce(length(CAST(OLD.text AS BLOB)),0))WHERE singleton=1;END'),('storage251_tarot31_questions_guard','trigger','CREATE TRIGGER storage251_tarot31_questions_guard BEFORE INSERT ON astra_tarot31_questions BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(512+coalesce(length(CAST(NEW.text AS BLOB)),0))+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot31_questions_insert','trigger','CREATE TRIGGER storage251_tarot31_questions_insert AFTER INSERT ON astra_tarot31_questions BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(512+coalesce(length(CAST(NEW.text AS BLOB)),0))WHERE singleton=1;END'),('storage251_tarot31_receipts_delete','trigger','CREATE TRIGGER storage251_tarot31_receipts_delete AFTER DELETE ON astra_tarot31_receipts BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes-(512)WHERE singleton=1;END'),('storage251_tarot31_receipts_guard','trigger','CREATE TRIGGER storage251_tarot31_receipts_guard BEFORE INSERT ON astra_tarot31_receipts BEGIN SELECT CASE WHEN NOT EXISTS(SELECT 1 FROM astra_storage251 WHERE singleton=1 AND version=''storage251-v1'')THEN RAISE(ABORT,''DRAFT_STORAGE_COUNTER_MISSING'')END;SELECT CASE WHEN (SELECT used_bytes+overhead_bytes FROM astra_storage251 WHERE singleton=1)+(512)+65536>(SELECT soft_cap_bytes FROM astra_tarot30_policy WHERE singleton=1)THEN RAISE(ABORT,''DRAFT_STORAGE_SOFT_CAP'')END;END'),('storage251_tarot31_receipts_insert','trigger','CREATE TRIGGER storage251_tarot31_receipts_insert AFTER INSERT ON astra_tarot31_receipts BEGIN UPDATE astra_storage251 SET used_bytes=used_bytes+(512)WHERE singleton=1;END'))SELECT 1 FROM expected e LEFT JOIN sqlite_master a ON a.name=e.name WHERE a.type IS NOT e.type OR trim(a.sql) IS NOT trim(e.definition));
SELECT 'admin251/ledger' check_name,count(*)violations FROM astra_admin_grants25 g WHERE target_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger l WHERE l.idempotency_key='admin:grant:'||g.update_id AND l.telegram_id=g.target_id AND l.delta=g.amount AND l.reason='admin:grant');
SELECT 'admin251/generation' check_name,count(*)violations FROM astra_admin_grants25 r WHERE target_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM astra_user_policy g WHERE g.telegram_id=r.target_id AND g.generation=r.target_generation);
SELECT 'owner251/profile' check_name,count(*)violations FROM astra_owner251 c WHERE state='enrolled' AND NOT EXISTS(SELECT 1 FROM astra_users u JOIN astra_user_policy g USING(telegram_id)WHERE u.telegram_id=c.owner_id AND g.generation=c.owner_generation);
SELECT 'wallet/balance' check_name,count(*)violations FROM astra_users u WHERE u.balance<0 OR typeof(u.balance)<>'integer' OR u.balance>9007199254740991 OR u.balance<>(SELECT coalesce(sum(delta),0)FROM astra_wallet_ledger l WHERE l.telegram_id=u.telegram_id);
SELECT 'refund/debt' check_name,count(*)violations FROM astra_refund_accounts a WHERE a.debt<>(SELECT coalesce(sum(debt_added),0)FROM astra_refund_settlements s WHERE s.payer_id=a.payer_id)-(SELECT coalesce(sum(amount),0)FROM astra_debt_repayments r WHERE r.payer_id=a.payer_id);
SELECT 'storage251/counter' check_name,count(*)violations FROM astra_storage251 WHERE used_bytes<>((SELECT coalesce(sum(4096+length(CAST(snapshot_json AS BLOB))+length(CAST(result AS BLOB))),0) FROM astra_tarot25_offers29)+(SELECT coalesce(sum(4096+length(CAST(snapshot_json AS BLOB))+length(CAST(result AS BLOB))),0) FROM astra_tarot25_purchases29)+(SELECT coalesce(sum(1024),0) FROM astra_tarot31_intents)+(SELECT coalesce(sum(512+coalesce(length(CAST(text AS BLOB)),0)),0) FROM astra_tarot31_questions)+(SELECT coalesce(sum(512),0) FROM astra_tarot31_receipts)+(SELECT coalesce(sum(128),0) FROM astra_tarot31_burst)+(SELECT coalesce(sum(512),0) FROM astra_tarot30_requests));
SELECT 'storage251/singleton' check_name,abs(1-(SELECT count(*)FROM astra_storage251 WHERE singleton=1 AND version='storage251-v1'))violations;
SELECT 'v3/missing_debits' AS check_name, count(*) AS violations FROM astra3_results r WHERE r.price>0 AND NOT EXISTS(
    SELECT 1 FROM astra_wallet_ledger l WHERE l.idempotency_key='v3:buy:'||r.id
      AND l.telegram_id=r.telegram_id AND l.delta=-r.price AND l.reason='v3:'||r.kind AND l.operation_id IS NULL);
SELECT 'v3/missing_grants' AS check_name, count(*) AS violations FROM astra3_secrets s WHERE NOT EXISTS(
    SELECT 1 FROM astra_wallet_ledger l WHERE l.idempotency_key='v3:secret:'||s.generation||':'||s.code
      AND l.telegram_id=s.telegram_id AND l.delta=s.amount AND l.reason='v3:'||s.code AND l.operation_id IS NULL);
SELECT 'v3/unexpected_ledger' AS check_name, count(*) AS violations FROM astra_wallet_ledger l WHERE (l.idempotency_key LIKE 'v3:%' OR l.reason LIKE 'v3:%')
    AND (l.operation_id IS NOT NULL OR (
     NOT EXISTS(SELECT 1 FROM astra3_results r WHERE r.id=substr(l.idempotency_key,8) AND l.idempotency_key='v3:buy:'||r.id
       AND r.telegram_id=l.telegram_id AND r.price>0 AND l.delta=-r.price AND l.reason='v3:'||r.kind)
     AND NOT EXISTS(SELECT 1 FROM astra3_secrets s WHERE s.telegram_id=l.telegram_id
       AND l.idempotency_key='v3:secret:'||s.generation||':'||s.code AND l.delta=s.amount AND l.reason='v3:'||s.code)));
SELECT 'v3/orphan_results' AS check_name, count(*) AS violations FROM astra3_results a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation);
SELECT 'v3/orphan_drafts' AS check_name, count(*) AS violations FROM astra3_drafts a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation);
SELECT 'v3/orphan_zones' AS check_name, count(*) AS violations FROM astra3_zones a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation);
SELECT 'v3/orphan_cards' AS check_name, count(*) AS violations FROM astra3_cards a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation);
SELECT 'v3/orphan_secrets' AS check_name, count(*) AS violations FROM astra3_secrets a WHERE NOT EXISTS(
      SELECT 1 FROM astra_user_policy p JOIN astra_users u USING(telegram_id)
      WHERE p.telegram_id=a.telegram_id AND p.generation=a.generation);
SELECT 'v3/unredacted_answers' AS check_name, count(*) AS violations FROM astra3_drafts WHERE sealed=1 AND data<>'{}';
SELECT 'v3/forecast_archive' AS check_name, count(*) AS violations FROM astra_forecast_unlocks f WHERE CASE
    WHEN NOT json_valid(f.source_tags) THEN 1
    WHEN json_extract(f.source_tags,'$.astra3.version')=1 AND json_extract(f.source_tags,'$.astra3.card.rarity') IN('rare','special')
    THEN NOT EXISTS(SELECT 1 FROM astra3_cards c WHERE c.telegram_id=f.telegram_id AND c.day=f.day
      AND c.card=json_extract(f.source_tags,'$.astra3.card')) ELSE 0 END;
SELECT 'v3/missing_key_pin' AS check_name,
    (EXISTS(SELECT 1 FROM astra3_results) AND NOT EXISTS(SELECT 1 FROM astra3_result_key
      WHERE singleton=1 AND length(tag)=64 AND tag NOT GLOB '*[^a-f0-9]*')) AS violations;
SELECT 'v3/invalid_receipt' AS check_name, count(*) AS violations FROM astra3_results WHERE length(id)<>24 OR id GLOB '*[^a-f0-9]*'
    OR length(fingerprint)<>64 OR fingerprint GLOB '*[^a-f0-9]*'
    OR (replay_id IS NULL)<>(replay_version IS NULL)
    OR (replay_id IS NOT NULL AND (length(replay_id)<>24 OR replay_id GLOB '*[^a-f0-9]*' OR replay_version NOT BETWEEN 1 AND 64))
    OR version NOT BETWEEN 1 AND 64 OR extended NOT IN(0,1) OR typeof(price)<>'integer';
SELECT 'v3/invalid_storage' AS check_name, count(*) AS violations FROM astra3_results WHERE NOT (
    (saved=1 AND expires_at=0 AND snapshot IS NOT NULL)
    OR (saved=0 AND kind='pair' AND expires_at>created_at AND (snapshot IS NOT NULL OR expires_at<=unixepoch())))
    OR (snapshot IS NOT NULL AND (typeof(snapshot)<>'text' OR snapshot NOT GLOB 'enc1.*' OR length(snapshot) NOT BETWEEN 43 AND 24000
      OR length(CAST(snapshot AS BLOB))>24000 OR instr(snapshot,char(0))<>0));
SELECT 'v3/invalid_price' AS check_name, count(*) AS violations FROM astra3_results r WHERE NOT (
    (r.kind='portrait' AND r.price IN(9*r.extended,10*r.extended,12*r.extended) AND r.correction_of IS NULL)
    OR (r.kind='natal' AND r.extended=0 AND ((r.price IN(43,49,55) AND r.correction_of IS NULL)
      OR (r.price=0 AND EXISTS(SELECT 1 FROM astra3_results orig WHERE orig.id=r.correction_of
        AND orig.generation=r.generation AND orig.kind='natal' AND orig.price IN(43,49,55) AND orig.fingerprint<>r.fingerprint
        AND orig.created_at<=r.created_at AND r.created_at<orig.created_at+86400))))
    OR (r.kind='pair' AND r.correction_of IS NULL AND (
      (r.extended=0 AND r.price IN(11,12,14)) OR (r.extended=1 AND r.price IN(18,20,22))
      OR EXISTS(SELECT 1 FROM astra3_results prior WHERE prior.generation=r.generation
        AND prior.kind='pair' AND prior.fingerprint=r.fingerprint AND prior.created_at<=r.created_at
        AND ((r.extended=1 AND prior.extended=0 AND ((r.price=8 AND prior.price IN(12,14)) OR (r.price=6 AND prior.price=14) OR (prior.price IN(11,12,14) AND r.price=18-prior.price)))
          OR (r.extended=0 AND r.price=0 AND prior.extended=1 AND prior.price IN(18,20,22)))))));
SELECT 'v3/pair_total' AS check_name, count(*) AS violations FROM (SELECT generation,fingerprint FROM astra3_results WHERE kind='pair'
    GROUP BY generation,fingerprint HAVING CASE WHEN max(extended)=0 THEN sum(price) NOT IN(11,12,14)
      WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=11 THEN sum(price)<>18
      WHEN max(CASE WHEN extended=0 THEN price ELSE 0 END)=12 THEN sum(price) NOT IN(18,20)
      ELSE sum(price) NOT IN(18,20,22) END);
SELECT 'v3/vault' check_name, (NOT EXISTS(SELECT 1 FROM astra3_vault WHERE singleton=1)) + (SELECT count(*) FROM astra_users WHERE zodiac IS NOT NULL AND (length(zodiac)<>64 OR zodiac NOT GLOB 'enc1.*')) + (SELECT count(*) FROM astra_broadcast_outbox03 WHERE sign NOT GLOB 'enc1.*') violations;
SELECT 'v3/boost35_source' AS check_name,count(*) AS violations FROM astra_wallet_ledger l
 WHERE (l.idempotency_key GLOB 'boost35:*' OR l.reason GLOB 'reward:boost35:*') AND NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation
 JOIN astra_wallet_ledger base ON base.idempotency_key=a.award_id AND base.operation_id IS NULL
   AND base.telegram_id=a.telegram_id AND base.delta=a.amount AND base.reason='reward:v3:'||a.kind
 WHERE a.award_id=substr(l.idempotency_key,9)
 AND l.idempotency_key='boost35:'||a.award_id AND l.operation_id IS NULL
 AND l.telegram_id=a.telegram_id AND l.reason='reward:boost35:'||a.kind
 AND l.delta>0 AND l.delta IN(CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END,CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END,(CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END + CASE WHEN a.kind IN('legacy_daily','daily') THEN 3 ELSE 0 END))
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation);
SELECT 'v3/boost35_repayments' AS check_name,count(*) AS violations FROM astra_debt_repayments d
 JOIN astra_user_policy p ON p.generation=d.generation
 WHERE d.ledger_key GLOB 'boost35:*' AND NOT EXISTS(
 SELECT 1 FROM astra_wallet_ledger l JOIN astra_wallet_ledger r ON r.idempotency_key='debt:'||d.credit_key
 WHERE l.idempotency_key=d.ledger_key AND p.telegram_id=d.payer_id AND l.telegram_id=d.payer_id
 AND d.credit_key=d.generation||':'||d.ledger_key AND d.amount BETWEEN 1 AND l.delta
 AND r.telegram_id=d.payer_id AND r.delta=-d.amount AND r.reason='refund:repayment' AND r.operation_id IS NULL);
SELECT 'v3/stars36_orders' AS check_name,count(*) AS violations FROM astra_payment_orders36 o
 WHERE o.price_version<>'stars-pack-v3' OR o.package<>o.xtr OR o.dust<>CASE o.xtr WHEN 10 THEN 48 WHEN 25 THEN 132 WHEN 50 THEN 288 ELSE -1 END
 OR NOT EXISTS(SELECT 1 FROM astra_payment_order_index26 i WHERE i.order_id=o.order_id)
 OR (o.owner_id IS NOT NULL AND o.owner_id<>o.payer_id)
 OR (SELECT count(*) FROM astra_all_orders26 x WHERE x.order_id=o.order_id OR x.payload=o.payload
    OR (x.payer_id=o.payer_id AND x.request_key=o.request_key))<>1;
SELECT 'v3/stars36_receipts' AS check_name,count(*) AS violations FROM astra_payment_receipts36 r
 WHERE NOT EXISTS(SELECT 1 FROM astra_payment_orders36 o JOIN astra_payment_tombstones t ON t.charge_hash=r.charge_hash
   WHERE o.order_id=r.order_id AND o.payer_id=r.payer_id AND o.xtr=r.xtr AND o.dust=r.dust
     AND t.xtr=r.xtr AND t.dust=r.dust AND t.credited_dust=r.credited_dust AND t.scope=o.scope
     AND r.currency='XTR' AND r.credited_dust IN(0,r.dust)
     AND (r.kind='paid' OR (r.kind='refunded' AND r.credited_dust=0 AND t.refunded=1))
     AND (o.owner_id IS NULL OR r.credited_dust=0 OR EXISTS(SELECT 1 FROM astra_wallet_ledger l
       WHERE l.idempotency_key='stars:'||r.charge_hash AND l.telegram_id=r.payer_id
         AND l.reason='payment:stars' AND l.delta=r.credited_dust AND l.operation_id IS NULL)));
