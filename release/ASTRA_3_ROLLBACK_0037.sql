SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_post35' AND sql='CREATE TRIGGER astra3_boost_post35 BEFORE INSERT ON astra_wallet_ledger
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
END')) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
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
END')) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_update35' AND sql='CREATE TRIGGER astra3_boost_update35 BEFORE UPDATE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') OR ((NEW.idempotency_key GLOB ''boost35:*'' OR NEW.reason GLOB ''reward:boost35:*'') OR NEW.idempotency_key GLOB ''grant26:*'')
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_delete35' AND sql='CREATE TRIGGER astra3_boost_delete35 BEFORE DELETE ON astra_wallet_ledger
WHEN ((OLD.idempotency_key GLOB ''boost35:*'' OR OLD.reason GLOB ''reward:boost35:*'') OR OLD.idempotency_key GLOB ''grant26:*'') AND EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (EXISTS(SELECT 1 FROM sqlite_master WHERE type='trigger' AND name='astra3_boost_award35' AND sql='CREATE TRIGGER astra3_boost_award35 BEFORE DELETE ON astra_bonus_awards26
WHEN EXISTS(SELECT 1 FROM astra_users WHERE telegram_id=OLD.telegram_id)
BEGIN SELECT RAISE(ABORT,''BOOST35_IMMUTABLE''); END')) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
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
 ELSE 0 END)
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation)) WHERE violations<>0)) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
SELECT json_extract(CASE WHEN (NOT EXISTS(SELECT 1 FROM (SELECT 'v3/boost35_repayments' AS check_name,count(*) AS violations FROM astra_debt_repayments d
 JOIN astra_user_policy p ON p.generation=d.generation
 WHERE d.ledger_key GLOB 'boost35:*' AND NOT EXISTS(
 SELECT 1 FROM astra_wallet_ledger l JOIN astra_wallet_ledger r ON r.idempotency_key='debt:'||d.credit_key
 WHERE l.idempotency_key=d.ledger_key AND p.telegram_id=d.payer_id AND l.telegram_id=d.payer_id
 AND d.credit_key=d.generation||':'||d.ledger_key AND d.amount BETWEEN 1 AND l.delta
 AND r.telegram_id=d.payer_id AND r.delta=-d.amount AND r.reason='refund:repayment' AND r.operation_id IS NULL)) WHERE violations<>0)) THEN '{}' ELSE 'REWARD37_MISMATCH' END,'$.ok');
DROP TRIGGER astra3_boost_post35;
CREATE TRIGGER astra3_boost_post35 BEFORE INSERT ON astra_wallet_ledger
WHEN NEW.idempotency_key GLOB 'grant26:*' AND EXISTS(
 SELECT 1 FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key AND (CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END)>0)
BEGIN
 UPDATE astra_users SET balance=balance+(SELECT CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 WHERE telegram_id=NEW.telegram_id AND typeof(balance)='integer' AND balance>=NEW.delta
 AND balance<=9007199254740991-(SELECT CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END FROM astra_bonus_awards26 a WHERE a.award_id=NEW.idempotency_key)
 AND NEW.operation_id IS NULL AND EXISTS(SELECT 1 FROM astra_bonus_awards26 a
   WHERE a.award_id=NEW.idempotency_key AND a.telegram_id=NEW.telegram_id
   AND NEW.reason='reward:v3:'||a.kind AND NEW.delta=a.amount);
 SELECT CASE WHEN changes()<>1 THEN RAISE(ABORT,'BOOST35_BALANCE') END;
 INSERT INTO astra_wallet_ledger(idempotency_key,telegram_id,delta,reason)
 SELECT 'boost35:'||a.award_id,a.telegram_id,CASE
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END,'reward:boost35:'||a.kind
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
 WHEN a.kind IN('legacy_initial','invitee') THEN 1
 WHEN a.kind='initial' THEN 2
 WHEN a.kind IN('first3','weekly') THEN 3
 WHEN a.kind='thirty' THEN 4
 WHEN a.kind='legacy_daily' THEN CASE WHEN strftime('%w',a.day) IN ('0','4','5','6') THEN 2 ELSE 1 END
 WHEN a.kind='daily' AND strftime('%w',a.day) IN ('0','4','5','6') THEN 1
 ELSE 0 END
 AND a.award_id='grant26:'||a.generation||':'||a.kind||':'||a.reference
 AND a.subject_generation=a.generation AND a.generation=p.generation
 AND NOT EXISTS(SELECT 1 FROM astra_wallet_ledger WHERE idempotency_key IN(
   a.award_id,NEW.idempotency_key,'debt:'||a.generation||':'||a.award_id,'debt:'||a.generation||':'||NEW.idempotency_key))
 AND NOT EXISTS(SELECT 1 FROM astra_debt_repayments WHERE credit_key IN(
   a.generation||':'||a.award_id,a.generation||':'||NEW.idempotency_key)))
 THEN RAISE(ABORT,'BOOST35_SOURCE') END;
END;
