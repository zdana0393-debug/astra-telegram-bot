// Read-only migration preflight. A pending consent has no user text. In both
// snapshot formats only the root question is personal; the nested questions in
// interpretation.positions are editorial prompts. The older 3/5-dust products
// never accepted free text and have no such JSON field.
export const noPrivateQuestions34 = `SELECT
  CASE WHEN (SELECT count(*) FROM astra_tarot31_policy)=1
    AND EXISTS(SELECT 1 FROM astra_tarot31_policy WHERE singleton=1 AND questions_enabled IS 0)
    THEN 0 ELSE 1 END
  + (SELECT count(*) FROM astra_tarot31_questions WHERE text IS NOT NULL OR text_update IS NOT NULL)
  + (SELECT count(*) FROM (
      SELECT snapshot_json AS doc, result AS rendered FROM astra_tarot25_offers29
      UNION ALL
      SELECT snapshot_json AS doc, result AS rendered FROM astra_tarot25_purchases29
    ) AS stored
    WHERE CASE
      WHEN typeof(doc) IS NOT 'text' OR json_valid(doc) IS NOT 1 THEN 1
      WHEN json_type(doc,'$.question') IS NOT 'null'
        OR json_type(doc,'$.question_consent') IS NOT 'false'
        OR coalesce(json_type(doc,'$.question_proof'),'null') IS NOT 'null'
        OR typeof(rendered) IS NOT 'text'
        OR json_extract(doc,'$.text') IS NOT rendered
        OR json_extract(doc,'$.interpretation.text') IS NOT rendered THEN 1
      WHEN (SELECT count(*) FROM json_each(stored.doc)
        WHERE key IN ('question','question_consent','text','interpretation'))<>4 THEN 1
      ELSE 0 END)
  AS violations`;
