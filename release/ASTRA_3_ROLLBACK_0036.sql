SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_post35' AND sql='CREATE TRIGGER astra3_boost_post35 BEFORE INSERT ON astra_wallet_ledger
WHEN NEW.idempotency_key GLOB ''grant26:*'' AND EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key AND (CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END)>0)
BEGIN
 UPDATE astra_users SET balance=balance+(SELECT CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 WHERE telegram_id=NEW.telegram_id AND typeof(balance)=''integer'' AND balance>=NEW.delta
 AND balance<=9007199254740991-(SELECT CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 AND NEW.operation_id IS NULL AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a
   WHERE a.award_id=NEW.idempotency_key AND a.telegram_id=NEW.telegram_id
   AND NEW.reason=''reward:v3:''||a.kind AND NEW.delta=a.amount);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,''BOOST35_BALANCE'') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''boost35:''||a.award_id,a.telegram_id,CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END,''reward:boost35:''||a.kind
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
END')) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_guard35' AND sql='CREATE TRIGGER astra3_boost_guard35 BEFORE INSERT ON astra_wallet_ledger WHEN (NEW.idempotency_key GLOB ''boost35:*'' OR NEW.reason GLOB ''reward:boost35:*'')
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
 AND NEW.delta>0 AND NEW.delta=CASE
 WHEN a.kind IN(''legacy_initial'',''invitee'') THEN 1
 WHEN a.kind=''initial'' THEN 2
 WHEN a.kind IN(''first3'',''weekly'') THEN 3
 WHEN a.kind=''thirty'' THEN 4
 WHEN a.kind=''legacy_daily'' THEN CASE WHEN strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 2 ELSE 1 END
 WHEN a.kind=''daily'' AND strftime(''%w'',a.day) IN (''0'',''4'',''5'',''6'') THEN 1
 ELSE 0 END
 AND a.award_id=''grant26:''||a.generation||'':''||a.kind||'':''||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation
 AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key IN(
   a.award_id,NEW.idempotency_key,''debt:''||a.generation||'':''||a.award_id,''debt:''||a.generation||'':''||NEW.idempotency_key))
 AND NOT EXISTS(SELECT 1 FROM astra_debt_repayments WHERE credit_key IN(
   a.generation||'':''||a.award_id,a.generation||'':''||NEW.idempotency_key)))
 THEN RAISE(ABORT,''BOOST35_SOURCE'') END;
END')) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_update35' AND sql='CREATE TRIGGER astra3_boost_update35 BEFORE UPDATE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') OR ((NEW.idempotency_key GLOB ''boost35:*'' OR NEW.reason GLOB ''reward:boost35:*'') OR NEW.idempotency_key GLOB ''grant26:*'')
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_delete35' AND sql='CREATE TRIGGER astra3_boost_delete35 BEFORE DELETE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_award35' AND sql='CREATE TRIGGER astra3_boost_award35 BEFORE DELETE ON astra_bonus_awards26
WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM (SELECT 'v3/boost35_source' AS check_name,count(*) AS violations FROM astra_wallet_ledger l
 WHERE (l.idempotency_key GLOB 'boost35:*' OR l.reason GLOB 'reward:boost35:*') AND NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation
 JOIN astra_wallet_ledger base ON base.idempotency_key=a.award_id AND base.operation_id IS NULL
   AND base.telegram_id=a.telegram_id AND base.delta=a.amount AND base.reason='reward:v3:'||a.kind
 WHERE a.award_id=substr(l.idempotency_key,9)
 AND l.idempotency_key='boost35:'||a.award_id AND l.operation_id IS NULL
 AND l.telegram_id=a.telegram_id AND l.reason='reward:boost35:'||a.kind
 AND l.delta>0 AND l.delta=CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation)) WHERE violations<>0)) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM (SELECT 'v3/boost35_repayments' AS check_name,count(*) AS violations FROM astra_debt_repayments d
 JOIN astra_user_policy p ON p.generation=d.generation
 WHERE d.ledger_key GLOB 'boost35:*' AND NOT EXISTS(
 SELECT 1 FROM astra_wallet_ledger l JOIN astra_wallet_ledger r ON r.idempotency_key='debt:'||d.credit_key
 WHERE l.idempotency_key=d.ledger_key AND p.telegram_id=d.payer_id AND l.telegram_id=d.payer_id
 AND d.credit_key=d.generation||':'||d.ledger_key AND d.amount BETWEEN 1 AND l.delta
 AND r.telegram_id=d.payer_id AND r.delta=-d.amount AND r.reason='refund:repayment' AND r.operation_id IS NULL)) WHERE violations<>0)) THEN '{}' ELSE 'REWARD36_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_orders26' AND type='table' AND sql='CREATE TABLE astra_payment_orders26 (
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
)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipts26' AND type='table' AND sql='CREATE TABLE astra_payment_receipts26 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders26(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''paid'',''refunded'')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='idx_payment_orders26_owner' AND type='index' AND sql='CREATE INDEX idx_payment_orders26_owner ON astra_payment_orders26(payer_id,created_at DESC,order_id DESC)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_index_new26' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_index_new26 AFTER INSERT ON astra_payment_orders26 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_unindex_new26' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_unindex_new26 AFTER DELETE ON astra_payment_orders26 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_erase26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_erase26 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders26 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders26 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts26 r WHERE r.order_id=astra_payment_orders26.order_id);
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_order_snapshot26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_order_snapshot26 BEFORE UPDATE ON astra_payment_orders26 WHEN NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Order price snapshot immutable''); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_purge26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_purge26 BEFORE DELETE ON astra_payment_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts26 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''Unresolved debt blocks payment erasure'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts26 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts26 WHERE order_id=OLD.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_purge_closed26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_purge_closed26 AFTER DELETE ON astra_payment_orders26
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_guard26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_guard26 BEFORE INSERT ON astra_payment_receipts26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''paid'' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''XTR'') THEN RAISE(ABORT,''Payment snapshot mismatch'') END;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_immutable26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_immutable26 BEFORE UPDATE ON astra_payment_receipts26 BEGIN SELECT RAISE(ABORT,''Payment proof immutable''); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_post26' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_post26 AFTER INSERT ON astra_payment_receipts26 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''refunded'' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''stars:''||NEW.charge_hash,NEW.payer_id,credited_dust,''payment:stars'' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''refunded'' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''refunded'' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''credited'' ELSE ''needs_review'' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_all_orders26' AND type='view' AND sql='CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders36 o JOIN astra_payment_order_index26 i USING(order_id)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_all_receipts26' AND type='view' AND sql='CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26 UNION ALL SELECT * FROM astra_payment_receipts36')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_insert26' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders36(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,''created''),coalesce(NEW.delivery,''pending''),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_update26' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 SELECT CASE WHEN NEW.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id
   AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE precheckout_id=NEW.precheckout_id AND order_id<>OLD.order_id)
   THEN RAISE(ABORT,''STARS36_PRECHECKOUT'') END;
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders36 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_delete26' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders36 WHERE order_id=OLD.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_receipts_insert26' AND type='trigger' AND sql='CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts36(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders36 WHERE order_id=NEW.order_id);
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_orders36' AND type='table' AND sql='CREATE TABLE astra_payment_orders36 (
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
)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipts36' AND type='table' AND sql='CREATE TABLE astra_payment_receipts36 (
 charge_id TEXT PRIMARY KEY, charge_hash TEXT NOT NULL UNIQUE CHECK(length(charge_hash)=64), order_id TEXT NOT NULL UNIQUE REFERENCES astra_payment_orders36(order_id),
 payer_id INTEGER NOT NULL, currency TEXT NOT NULL CHECK(currency=''XTR''), xtr INTEGER NOT NULL, dust INTEGER NOT NULL,
 kind TEXT NOT NULL CHECK(kind IN (''paid'',''refunded'')), credited_dust INTEGER NOT NULL DEFAULT 0,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='idx_payment_orders36_owner' AND type='index' AND sql='CREATE INDEX idx_payment_orders36_owner ON astra_payment_orders36(payer_id,created_at DESC,order_id DESC)')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_index_new36' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_index_new36 AFTER INSERT ON astra_payment_orders36 BEGIN INSERT INTO astra_payment_order_index26(order_id) VALUES(NEW.order_id); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_orders_unindex_new36' AND type='trigger' AND sql='CREATE TRIGGER astra_orders_unindex_new36 AFTER DELETE ON astra_payment_orders36 BEGIN DELETE FROM astra_payment_order_index26 WHERE order_id=OLD.order_id; END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_erase36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_erase36 AFTER DELETE ON astra_users BEGIN
 UPDATE astra_payment_orders36 SET owner_id=NULL WHERE payer_id=OLD.telegram_id;
 DELETE FROM astra_payment_orders36 WHERE payer_id=OLD.telegram_id AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts36 r WHERE r.order_id=astra_payment_orders36.order_id);
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_order_snapshot36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_order_snapshot36 BEFORE UPDATE ON astra_payment_orders36 WHEN (NEW.owner_id IS NOT NULL AND NEW.owner_id IS NOT OLD.owner_id) OR (OLD.precheckout_id IS NOT NULL AND NEW.precheckout_id IS NOT OLD.precheckout_id) OR NEW.order_id<>OLD.order_id OR NEW.payload<>OLD.payload OR NEW.payer_id<>OLD.payer_id OR NEW.package<>OLD.package OR NEW.xtr<>OLD.xtr OR NEW.dust<>OLD.dust OR NEW.scope<>OLD.scope OR NEW.terms_version<>OLD.terms_version OR NEW.retention_days<>OLD.retention_days OR NEW.request_key<>OLD.request_key OR NEW.created_at<>OLD.created_at BEGIN SELECT RAISE(ABORT,''Order price snapshot immutable''); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_purge36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_purge36 BEFORE DELETE ON astra_payment_orders36 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_refund_accounts WHERE payer_id=OLD.payer_id AND debt>0) AND EXISTS(SELECT 1 FROM astra_payment_receipts36 WHERE order_id=OLD.order_id) THEN RAISE(ABORT,''Unresolved debt blocks payment erasure'') END;
 DELETE FROM astra_refund_requests WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_refund_settlements WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_external_refunds WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_anomalies WHERE charge_hash IN (SELECT charge_hash FROM astra_payment_receipts36 WHERE order_id=OLD.order_id);
 DELETE FROM astra_payment_receipts36 WHERE order_id=OLD.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_purge_closed36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_purge_closed36 AFTER DELETE ON astra_payment_orders36
 WHEN NOT EXISTS(SELECT 1 FROM astra_all_orders26 WHERE payer_id=OLD.payer_id)
 AND EXISTS(SELECT 1 FROM astra_refund_accounts a WHERE a.payer_id=OLD.payer_id AND a.debt=0 AND a.updated_at<datetime(''now'',''-''||(SELECT retention_days FROM astra_policy WHERE singleton=1)||'' days'')) BEGIN
 DELETE FROM astra_refund_accounts WHERE payer_id=OLD.payer_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_guard36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_guard36 BEFORE INSERT ON astra_payment_receipts36 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_payment_tombstones WHERE charge_hash=NEW.charge_hash) THEN RAISE(IGNORE) END;
 SELECT CASE WHEN NEW.credited_dust>0 AND (
   EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key=''stars:''||NEW.charge_hash)
   OR NOT EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=NEW.payer_id AND typeof(balance)=''integer''
       AND balance BETWEEN 0 AND 9007199254740991-NEW.credited_dust))
   THEN RAISE(ABORT,''STARS36_BALANCE'') END;
 SELECT CASE WHEN NEW.credited_dust<>CASE WHEN NEW.kind=''paid'' AND NOT EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) AND EXISTS(SELECT 1 FROM astra_all_orders26 o JOIN astra_users u ON u.telegram_id=o.owner_id WHERE o.order_id=NEW.order_id AND o.owner_id=NEW.payer_id) THEN NEW.dust ELSE 0 END OR NOT EXISTS(SELECT 1 FROM astra_all_orders26 o WHERE o.order_id=NEW.order_id AND o.payer_id=NEW.payer_id AND o.xtr=NEW.xtr AND o.dust=NEW.dust AND NEW.currency=''XTR'') THEN RAISE(ABORT,''Payment snapshot mismatch'') END;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_immutable36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_immutable36 BEFORE UPDATE ON astra_payment_receipts36 BEGIN SELECT RAISE(ABORT,''Payment proof immutable''); END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_receipt_post36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_receipt_post36 AFTER INSERT ON astra_payment_receipts36 BEGIN
 INSERT INTO astra_payment_tombstones(charge_hash,xtr,dust,credited_dust,scope,refunded) SELECT NEW.charge_hash,NEW.xtr,NEW.dust,NEW.credited_dust,scope,CASE WHEN NEW.kind=''refunded'' THEN 1 ELSE 0 END FROM astra_all_orders26 WHERE order_id=NEW.order_id;
 UPDATE astra_users SET balance=balance+(SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash) WHERE telegram_id=NEW.payer_id AND EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id AND owner_id=NEW.payer_id);
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT ''stars:''||NEW.charge_hash,NEW.payer_id,credited_dust,''payment:stars'' FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash AND credited_dust>0;
 SELECT CASE WHEN NEW.credited_dust>0 AND changes()<>1 THEN RAISE(ABORT,''STARS36_LEDGER'') END;
 UPDATE astra_all_orders26 SET status=CASE WHEN NEW.kind=''refunded'' OR EXISTS(SELECT 1 FROM astra_external_refunds WHERE charge_hash=NEW.charge_hash) THEN ''refunded'' WHEN (SELECT credited_dust FROM astra_all_receipts26 WHERE charge_hash=NEW.charge_hash)>0 THEN ''credited'' ELSE ''needs_review'' END,updated_at=CURRENT_TIMESTAMP WHERE order_id=NEW.order_id;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE name='astra_payment_order_guard36' AND type='trigger' AND sql='CREATE TRIGGER astra_payment_order_guard36 BEFORE INSERT ON astra_payment_orders36 BEGIN
 SELECT CASE WHEN NEW.owner_id IS NOT NEW.payer_id OR NEW.status<>''created'' OR NEW.delivery<>''pending''
  OR NEW.invoice_lease IS NOT NULL OR NEW.precheckout_id IS NOT NULL OR NEW.payload<>''a24:''||NEW.order_id
  OR NOT EXISTS(SELECT 1 FROM astra_user_policy WHERE telegram_id=NEW.payer_id)
  OR NOT EXISTS(SELECT 1 FROM astra_policy WHERE singleton=1 AND stars_enabled=1 AND payment_scope=NEW.scope
    AND terms_version=NEW.terms_version AND retention_days=NEW.retention_days)
  OR EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload
    OR (payer_id=NEW.payer_id AND request_key=NEW.request_key))
 THEN RAISE(ABORT,''STARS36_ORDER'') END;
END')) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM astra_payment_orders36) AND NOT EXISTS(SELECT 1 FROM astra_payment_receipts36)) THEN '{}' ELSE 'STARS36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master
 WHERE name='astra3_drafts' AND sql='CREATE TABLE astra3_drafts(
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
)')) THEN '{}' ELSE 'PRICE36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master
 WHERE name='astra3_quotes' AND sql='CREATE VIEW astra3_quotes AS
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
 FROM astra3_drafts d WHERE d.sealed=1 AND d.expires_at>unixepoch()')) THEN '{}' ELSE 'PRICE36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM astra3_drafts x WHERE
 (x.kind='portrait' AND x.price=9) OR (x.kind='natal' AND x.price=43)
 OR (x.kind='pair' AND (x.price IN(4,7,11,18) OR (x.price=6 AND NOT EXISTS(
   SELECT 1 FROM astra3_results b WHERE b.generation=x.generation AND b.kind='pair'
    AND b.fingerprint=x.fingerprint AND b.extended=0 AND b.price=14)))))) THEN '{}' ELSE 'PRICE36_INVALID' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM astra3_results x WHERE
 (x.kind='portrait' AND x.price=9) OR (x.kind='natal' AND x.price=43)
 OR (x.kind='pair' AND (x.price IN(4,7,11,18) OR (x.price=6 AND NOT EXISTS(
   SELECT 1 FROM astra3_results b WHERE b.generation=x.generation AND b.kind='pair'
    AND b.fingerprint=x.fingerprint AND b.extended=0 AND b.price=14)))))) THEN '{}' ELSE 'PRICE36_INVALID' END,'$.ok');
DROP VIEW astra_all_orders26;
DROP VIEW astra_all_receipts26;
CREATE VIEW astra_all_orders26 AS SELECT o.*,i.seq AS rowid FROM astra_payment_orders o JOIN astra_payment_order_index26 i USING(order_id) UNION ALL SELECT o.*,i.seq AS rowid FROM astra_payment_orders26 o JOIN astra_payment_order_index26 i USING(order_id);
CREATE VIEW astra_all_receipts26 AS SELECT * FROM astra_payment_receipts UNION ALL SELECT * FROM astra_payment_receipts26;
CREATE TRIGGER astra_orders_insert26 INSTEAD OF INSERT ON astra_all_orders26 BEGIN
 SELECT CASE WHEN EXISTS(SELECT 1 FROM astra_all_orders26 WHERE order_id=NEW.order_id OR payload=NEW.payload OR (payer_id=NEW.payer_id AND request_key=NEW.request_key)) THEN RAISE(IGNORE) END;
 INSERT INTO astra_payment_orders26(order_id,payload,owner_id,payer_id,request_key,package,xtr,dust,price_version,scope,terms_version,retention_days,status,delivery,invoice_lease,precheckout_id,created_at,updated_at) VALUES(NEW.order_id,NEW.payload,NEW.owner_id,NEW.payer_id,NEW.request_key,NEW.package,NEW.xtr,NEW.dust,NEW.price_version,NEW.scope,NEW.terms_version,NEW.retention_days,coalesce(NEW.status,'created'),coalesce(NEW.delivery,'pending'),NEW.invoice_lease,NEW.precheckout_id,coalesce(NEW.created_at,CURRENT_TIMESTAMP),coalesce(NEW.updated_at,CURRENT_TIMESTAMP));
END;
CREATE TRIGGER astra_orders_update26 INSTEAD OF UPDATE ON astra_all_orders26 BEGIN
 UPDATE astra_payment_orders SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
 UPDATE astra_payment_orders26 SET order_id=NEW.order_id,payload=NEW.payload,owner_id=NEW.owner_id,payer_id=NEW.payer_id,request_key=NEW.request_key,package=NEW.package,xtr=NEW.xtr,dust=NEW.dust,price_version=NEW.price_version,scope=NEW.scope,terms_version=NEW.terms_version,retention_days=NEW.retention_days,status=NEW.status,delivery=NEW.delivery,invoice_lease=NEW.invoice_lease,precheckout_id=NEW.precheckout_id,created_at=NEW.created_at,updated_at=NEW.updated_at WHERE order_id=OLD.order_id;
END;
CREATE TRIGGER astra_orders_delete26 INSTEAD OF DELETE ON astra_all_orders26 BEGIN
 DELETE FROM astra_payment_orders WHERE order_id=OLD.order_id;
 DELETE FROM astra_payment_orders26 WHERE order_id=OLD.order_id;
END;
CREATE TRIGGER astra_receipts_insert26 INSTEAD OF INSERT ON astra_all_receipts26 BEGIN
 INSERT OR IGNORE INTO astra_payment_receipts(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders WHERE order_id=NEW.order_id);
 INSERT OR IGNORE INTO astra_payment_receipts26(charge_id,charge_hash,order_id,payer_id,currency,xtr,dust,kind,credited_dust,created_at) SELECT NEW.charge_id,NEW.charge_hash,NEW.order_id,NEW.payer_id,NEW.currency,NEW.xtr,NEW.dust,NEW.kind,coalesce(NEW.credited_dust,0),coalesce(NEW.created_at,CURRENT_TIMESTAMP) WHERE EXISTS(SELECT 1 FROM astra_payment_orders26 WHERE order_id=NEW.order_id);
END;
DROP TRIGGER astra_payment_order_guard36;
DROP TRIGGER astra_payment_receipt_post36;
DROP TRIGGER astra_payment_receipt_immutable36;
DROP TRIGGER astra_payment_receipt_guard36;
DROP TRIGGER astra_payment_purge_closed36;
DROP TRIGGER astra_payment_purge36;
DROP TRIGGER astra_payment_order_snapshot36;
DROP TRIGGER astra_payment_erase36;
DROP TRIGGER astra_orders_unindex_new36;
DROP TRIGGER astra_orders_index_new36;
DROP INDEX idx_payment_orders36_owner;
DROP TABLE astra_payment_receipts36;
DROP TABLE astra_payment_orders36;
DROP VIEW astra3_quotes;
CREATE TABLE move_astra3_drafts36 AS SELECT telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag FROM astra3_drafts;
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
 price INTEGER NOT NULL DEFAULT 0 CHECK(price IN(0,6,8,10,12,14,20,22,49,55)),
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
INSERT INTO astra3_drafts(telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag) SELECT telegram_id,generation,sign,id,started_update,kind,version,expires_at,data,sealed,extended,saved,price,fingerprint,snapshot,correction_of,key_tag FROM move_astra3_drafts36;
DROP TABLE move_astra3_drafts36;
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
     AND r.kind='natal' AND r.price IN(49,55) AND r.created_at+86400>unixepoch()
     AND r.fingerprint<>d.fingerprint AND NOT EXISTS(SELECT 1 FROM astra3_results WHERE correction_of=r.id)
   ) THEN 0 ELSE -1 END
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation AND r.kind=d.kind
      AND r.fingerprint=d.fingerprint AND r.extended=d.extended) THEN 0
  WHEN d.kind='portrait' THEN 10*d.extended
  WHEN d.kind='natal' THEN 49
  WHEN d.extended=1 THEN coalesce((SELECT CASE r.price WHEN 12 THEN 8 WHEN 14 THEN 6 ELSE -1 END
    FROM astra3_results r WHERE r.generation=d.generation
      AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=0),20)
  WHEN EXISTS(SELECT 1 FROM astra3_results r WHERE r.generation=d.generation
       AND r.kind='pair' AND r.fingerprint=d.fingerprint AND r.extended=1) THEN 0
  ELSE 12 END AS due
 FROM astra3_drafts d WHERE d.sealed=1 AND d.expires_at>unixepoch();
DROP TRIGGER astra3_boost_post35;
CREATE TRIGGER astra3_boost_post35 BEFORE INSERT ON astra_wallet_ledger
WHEN NEW.idempotency_key GLOB 'grant26:*' AND EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key AND (CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END)>0)
BEGIN
 UPDATE astra_users SET balance=balance+CASE NEW.reason WHEN 'reward:v3:thirty' THEN 2 ELSE 1 END
 WHERE telegram_id=NEW.telegram_id AND typeof(balance)='integer' AND balance>=NEW.delta
 AND balance<=9007199254740991-CASE NEW.reason WHEN 'reward:v3:thirty' THEN 2 ELSE 1 END
 AND NEW.operation_id IS NULL AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a
   WHERE a.award_id=NEW.idempotency_key AND a.telegram_id=NEW.telegram_id
   AND NEW.reason='reward:v3:'||a.kind AND NEW.delta=a.amount);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'BOOST35_BALANCE') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT 'boost35:'||a.award_id,a.telegram_id,CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END,'reward:boost35:'||a.kind
 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key;
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'BOOST35_POST') END;
 SELECT CASE WHEN EXISTS(
   SELECT 1 FROM astra_refund_accounts r JOIN astra_user_policy p ON p.telegram_id=r.payer_id
   JOIN astra_wallet_ledger l ON l.idempotency_key='boost35:'||NEW.idempotency_key
   LEFT JOIN astra_debt_repayments d ON d.credit_key=p.generation||':'||l.idempotency_key
   WHERE r.payer_id=NEW.telegram_id AND ((r.debt>0 AND d.amount IS NOT l.delta)
     OR (d.amount IS NOT NULL AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger debit
       WHERE debit.idempotency_key='debt:'||d.credit_key AND debit.telegram_id=r.payer_id
       AND debit.delta=-d.amount AND debit.reason='refund:repayment' AND debit.operation_id IS NULL))))
 THEN RAISE(ABORT,'BOOST35_REPAYMENT') END;
END;
DROP TRIGGER astra3_boost_guard35;
CREATE TRIGGER astra3_boost_guard35 BEFORE INSERT ON astra_wallet_ledger WHEN (NEW.idempotency_key GLOB 'boost35:*' OR NEW.reason GLOB 'reward:boost35:*')
BEGIN
 SELECT CASE WHEN NOT EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a
 JOIN astra_user_policy p ON p.telegram_id=a.telegram_id
 JOIN astra_bonus_profiles26 b ON b.telegram_id=a.telegram_id AND b.generation=a.generation AND b.seeded=1
 JOIN astra_bonus_aliases26 h ON h.telegram_id=a.telegram_id AND h.key_id=a.key_id
 JOIN astra_bonus_fences26 f ON f.key_id=a.key_id AND f.awarded_at=a.awarded_at
   AND f.subject_hash=CASE a.kind WHEN 'invitee' THEN h.invitee_hash ELSE h.owner_hash END
   AND f.purpose=CASE a.kind WHEN 'legacy_initial' THEN 'initial' WHEN 'legacy_daily' THEN 'daily'
     WHEN 'invitee' THEN 'invitee_welcome' ELSE a.kind END
   AND f.reference=CASE WHEN a.kind IN('daily','legacy_daily','weekly') THEN a.day ELSE 'once' END
 WHERE a.award_id=substr(NEW.idempotency_key,9)
 AND NEW.idempotency_key='boost35:'||a.award_id AND NEW.operation_id IS NULL
 AND NEW.telegram_id=a.telegram_id AND NEW.reason='reward:boost35:'||a.kind
 AND NEW.delta>0 AND NEW.delta=CASE
 WHEN a.kind IN('legacy_initial','legacy_daily','initial','first3','weekly','invitee') THEN 1
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','6') THEN 1
 WHEN a.kind='thirty' THEN 2 ELSE 0 END
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation
 AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key IN(
   a.award_id,NEW.idempotency_key,'debt:'||a.generation||':'||a.award_id,'debt:'||a.generation||':'||NEW.idempotency_key))
 AND NOT EXISTS(SELECT 1 FROM astra_debt_repayments WHERE credit_key IN(
   a.generation||':'||a.award_id,a.generation||':'||NEW.idempotency_key)))
 THEN RAISE(ABORT,'BOOST35_SOURCE') END;
END;
