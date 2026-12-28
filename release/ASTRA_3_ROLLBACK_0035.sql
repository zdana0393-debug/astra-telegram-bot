SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra3_drafts' AND sql='CREATE TABLE astra3_drafts(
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
 price INTEGER NOT NULL DEFAULT 0 CHECK(price IN(0,6,8,10,12,14,20,22,49,55)),
 fingerprint TEXT, snapshot TEXT, correction_of TEXT, key_tag TEXT,
 CHECK((sealed=0 AND key_tag IS NULL) OR (sealed=1 AND typeof(key_tag)=''text''
   AND length(key_tag)=64 AND key_tag NOT GLOB ''*[^a-f0-9]*'')),
 CHECK(correction_of IS NULL OR (kind=''natal'' AND length(correction_of)=24 AND price=0)),
 CHECK(kind<>''natal'' OR extended=0),
 CHECK((sealed=0 AND extended=0 AND price=0 AND saved=0 AND fingerprint IS NULL AND snapshot IS NULL AND correction_of IS NULL)
    OR (sealed=1 AND data=''{}'' AND (kind=''pair'' OR saved=1) AND fingerprint IS NOT NULL
       AND length(fingerprint)=64 AND fingerprint NOT GLOB ''*[^a-f0-9]*'' AND typeof(snapshot)=''text''
       AND snapshot GLOB ''enc1.*'' AND length(CAST(snapshot AS BLOB)) BETWEEN 43 AND 24000 AND instr(snapshot,char(0))=0))
)')) THEN '{}' ELSE 'PRICE35_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra3_quotes' AND sql='CREATE VIEW astra3_quotes AS
 SELECT d.*, CASE
  WHEN d.correction_of IS NOT NULL THEN CASE WHEN d.kind=''natal'' AND EXISTS(
    SELECT 1 FROM astra3_results r WHERE r.id=d.correction_of AND r.generation=d.generation
     AND r.kind=''natal'' AND r.price IN(49,55) AND r.created_at+86400>unixepoch()
     AND r.fingerprint<>d.fingerprint AND NOT EXISTS(SELECT 1 FROM astra3_results WHERE correction_of=r.id)
   ) THEN 0 ELSE -1 END
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation AND r.kind=d.kind
      AND r.fingerprint=d.fingerprint AND r.extended=d.extended) THEN 0
  WHEN d.kind=''portrait'' THEN 10*d.extended
  WHEN d.kind=''natal'' THEN 49
  WHEN d.extended=1 THEN coalesce((SELECT CASE r.price WHEN 12 THEN 8 WHEN 14 THEN 6 ELSE -1 END
    FROM astra3_results r WHERE r.generation=d.generation
      AND r.kind=''pair'' AND r.fingerprint=d.fingerprint AND r.extended=0),20)
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind=''pair'' AND r.fingerprint=d.fingerprint AND r.extended=1) THEN 0
  ELSE 12 END AS due
 FROM astra3_drafts d WHERE d.sealed=1 AND d.expires_at>unixepoch()')) THEN '{}' ELSE 'PRICE35_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM astra3_drafts WHERE (kind='portrait' AND price=10) OR (kind='natal' AND price=49) OR (kind='pair' AND price IN(6,12,20)))) THEN '{}' ELSE 'PRICE35_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM astra3_results WHERE (kind='portrait' AND price=10) OR (kind='natal' AND price=49) OR (kind='pair' AND price IN(6,12,20)))) THEN '{}' ELSE 'PRICE35_INVALID' END,'$.ok');
DROP VIEW astra3_quotes;
CREATE TABLE move_astra3_drafts35 AS SELECT telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag FROM astra3_drafts;
DROP TABLE astra3_drafts;
CREATE TABLE astra3_drafts(
 telegram_id INTEGER PRIMARY KEY REFERENCES astra_users(telegram_id) ON DELETE CASCADE,
 generation TEXT NOT NULL,
 sign TEXT NOT NULL CHECK(length(sign)=64 AND sign GLOB 'enc1.*'),
 id TEXT NOT NULL UNIQUE CHECK(length(id)=24 AND id NOT GLOB '*[^0-9a-f]*'),
 started_update INTEGER NOT NULL CHECK(typeof(started_update)='integer' AND started_update BETWEEN 0 AND 9007199254740991),
 kind TEXT NOT NULL CHECK(kind IN('portrait','pair','natal')),
 version INTEGER NOT NULL CHECK(typeof(version)='integer' AND version BETWEEN 0 AND 64),
 expires_at INTEGER NOT NULL CHECK(typeof(expires_at)='integer'),
 data TEXT NOT NULL CHECK(typeof(data)='text' AND length(CAST(data AS BLOB))<=4096 AND json_valid(data) AND (sealed=1 OR (json_type(data)='text' AND json_extract(data,'$') GLOB 'enc1.*'))),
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
       AND snapshot GLOB 'enc1.*' AND length(CAST(snapshot AS BLOB)) BETWEEN 43 AND 24000 AND instr(snapshot,char(0))=0))
);
INSERT INTO astra3_drafts(telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag) SELECT telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag FROM move_astra3_drafts35;
DROP TABLE move_astra3_drafts35;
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
DROP TRIGGER astra3_boost_post35;
DROP TRIGGER astra3_boost_guard35;
DROP TRIGGER astra3_boost_update35;
DROP TRIGGER astra3_boost_delete35;
DROP TRIGGER astra3_boost_award35;
