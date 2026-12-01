-- 受益人存量迁移 02　Oracle，批次 20261201。按节执行。
-- 先按 01 将三张业务表全量导出到本机并核对文件。在同一停写窗口内使用，关闭客户端自动提交。
-- A 只建一张本批预览表；B 核对数据；C 默认只预览；D 为提交前核对。
-- 本版使用 BO_PLAN_261201_V5。首次使用本版请重新执行 A；不要沿用旧版预览结果。
-- 同一批次已生成本版预览表时从 B 开始。DDL 会隐式提交，不要在 C 之后重跑 A。
-- 生产企业性质字典使用 BASIC_THJS，新所有权字典使用 THJS，与生产页面一致。

-- A. 从当前业务表固定本批逐人清单。来源表 + CLIENT_ID + RELATED_ID 定位个人，客户号定位基础信息。
CREATE TABLE thjs.bo_plan_261201_v5 AS
WITH type_map (old_type, company_code, new_type) AS (
    SELECT 'A1', 'A001', 'NA1'   FROM dual UNION ALL
    SELECT 'A2', 'A001', 'NA2-2' FROM dual UNION ALL
    SELECT 'A3', 'A001', NULL    FROM dual UNION ALL
    SELECT 'A4', 'A001', 'NA4'   FROM dual UNION ALL
    SELECT 'B1', 'B001', 'NB1'   FROM dual UNION ALL
    SELECT 'B2', 'B001', NULL    FROM dual UNION ALL
    SELECT 'C1', 'C001', 'NC1'   FROM dual UNION ALL
    SELECT 'C2', 'C001', 'NC2'   FROM dual UNION ALL
    SELECT 'C3', 'C001', 'NC3'   FROM dual UNION ALL
    SELECT 'C4', 'C001', 'NC4'   FROM dual UNION ALL
    SELECT 'D1', NULL, NULL   FROM dual UNION ALL
    SELECT 'D2', 'D001', 'ND3'   FROM dual UNION ALL
    SELECT 'I',  'I001', 'NI'    FROM dual
), company_dict AS (
    SELECT DISTINCT TRIM(k.map_k) AS company_code
    FROM basic_thjs.wb_key k
    JOIN basic_thjs.wb_key_type t ON t.sid = k.rid
    WHERE t.key_name = 'benefit_company_no'
), owner_rows AS (
    SELECT 'REL' AS src, client_id, related_id, beneficiary, bnf_type
    FROM thjs.t_th_relat_info WHERE related_type = '5'
    UNION ALL
    SELECT 'TMP', client_id, related_id, beneficiary, bnf_type
    FROM thjs.t_th_relat_info_tmp WHERE related_type = '5'
), mapped AS (
    SELECT r.*, m.company_code, m.new_type,
           CASE WHEN TRIM(r.beneficiary) IS NOT NULL AND m.old_type IS NULL THEN 1 ELSE 0 END AS unknown_old,
           COUNT(*) OVER (PARTITION BY r.src, r.client_id, r.related_id) AS key_count
    FROM owner_rows r
    LEFT JOIN type_map m ON m.old_type = TRIM(r.beneficiary)
), customers AS (
    SELECT client_id, COUNT(DISTINCT company_code) AS group_count,
           MIN(company_code) AS company_code, MAX(unknown_old) AS unknown_old
    FROM mapped
    GROUP BY client_id
    HAVING COUNT(TRIM(beneficiary)) > 0
), targets AS (
    SELECT c.*, d.company_code AS target_company,
           CASE WHEN d.company_code IS NOT NULL THEN '2' END AS target_bo,
           CASE WHEN c.group_count = 0 AND c.unknown_old = 0 THEN 1 ELSE 0 END AS d1_only
    FROM customers c
    LEFT JOIN company_dict d ON d.company_code = c.company_code
), owner_checks AS (
    SELECT m.*, t.d1_only, t.group_count, t.target_company, t.target_bo,
           CASE WHEN m.new_type IS NULL AND t.group_count = 1 AND t.target_company IS NOT NULL
                     AND TRIM(m.bnf_type) IS NOT NULL AND NOT REGEXP_LIKE(
                         TRIM(m.bnf_type), '^N' || SUBSTR(t.target_company, 1, 1) ||
                         '[^,]*(,[[:space:]]*N' || SUBSTR(t.target_company, 1, 1) || '[^,]*)*$')
                THEN CASE WHEN TRIM(m.beneficiary) IN ('A3','B2')
                                OR (TRIM(m.beneficiary) = 'D1' AND t.target_company = 'D001')
                          THEN 'NOTE' ELSE 'ISSUE' END
           END AS bnf_conflict
    FROM mapped m
    JOIN targets t ON t.client_id = m.client_id OR (t.client_id IS NULL AND m.client_id IS NULL)
), checked AS (
    SELECT o.*,
           CASE WHEN bnf_conflict = 'NOTE'
                THEN '已有新关系类型与本户企业性质不一致，保留原值待核对' END AS row_note,
           CASE
               WHEN TRIM(client_id) IS NULL OR TRIM(related_id) IS NULL OR key_count <> 1
                   THEN '客户号或关联人标识缺失，或同表内标识重复'
               WHEN d1_only = 1 THEN NULL
               WHEN unknown_old = 1 THEN '有映射表以外的旧类型'
               WHEN group_count > 1 THEN '正式表和临时表中的旧类型指向不同企业性质'
               WHEN group_count = 1 AND target_company IS NULL
                   THEN '企业性质字典缺少已确认的目标编码'
               WHEN bnf_conflict = 'ISSUE' THEN '已填新版关系类型与客户企业性质不符'
               WHEN new_type IS NOT NULL AND NOT EXISTS (
                    SELECT 1 FROM thjs.t_dict_subentry n
                    WHERE n.entry_no = 'BENEFICIAL_TYPENew' AND n.subentry = o.new_type)
                   THEN '生产新关系类型字典缺少目标编码'
           END AS row_issue
    FROM owner_checks o
), reviewed AS (
    SELECT c.*, MAX(row_issue) OVER (PARTITION BY client_id) AS client_issue
    FROM checked c
)
SELECT src, client_id, related_id, TRIM(beneficiary) AS old_type, bnf_type AS original_bnf,
       row_note, row_issue, client_issue, CASE WHEN client_issue IS NULL THEN d1_only ELSE 0 END AS d1_only,
       target_company, target_bo,
       CASE WHEN client_issue IS NULL AND d1_only = 0 THEN 1 ELSE 0 END AS create_base,
       CASE WHEN client_issue IS NULL AND d1_only = 0 THEN new_type END AS fill_bnf
FROM reviewed;

-- B2. 基础信息按客户去重；关系类型按实际重写的记录计数，包含原值相同的行。
SELECT COUNT(DISTINCT CASE WHEN create_base = 1 THEN client_id END) AS new_base_customers,
       COUNT(CASE WHEN src = 'REL' AND fill_bnf IS NOT NULL THEN 1 END) AS formal_bnf_rows,
       COUNT(CASE WHEN src = 'TMP' AND fill_bnf IS NOT NULL THEN 1 END) AS tmp_bnf_rows,
       COUNT(DISTINCT CASE WHEN d1_only = 1 THEN client_id END) AS d1_only_skipped_customers,
       COUNT(DISTINCT CASE WHEN client_issue IS NOT NULL THEN client_id END) AS review_customers,
       COUNT(CASE WHEN row_note IS NOT NULL THEN 1 END) AS rows_with_notes,
       COUNT(CASE WHEN TRIM(client_id) IS NULL THEN 1 END) AS rows_without_client_id
FROM thjs.bo_plan_261201_v5;

-- B3. ORIGINAL_BNF 为原值，FILL_BNF 非空时整字段按此值重写（含原多选值）。
-- ROW_NOTE 是逐行提醒；CLIENT_ISSUE 有值时整户跳过；D1_ONLY=1 为正常跳过。
SELECT client_id, src, related_id, old_type, original_bnf, fill_bnf,
       target_company, target_bo, create_base, d1_only, row_note, row_issue, client_issue
FROM thjs.bo_plan_261201_v5
ORDER BY client_id, src, related_id;

-- C. 核对 B 后，仅执行这个块。将 c_apply 从 0 改为 1 才会写业务表。
-- 使用同一个会话，关闭自动提交。三张业务表同一事务，异常撤回本块的全部写入。
DECLARE
    c_apply CONSTANT PLS_INTEGER := 0;
    v_missing NUMBER;

    PROCEDURE fill_owners(p_table VARCHAR2, p_src VARCHAR2) IS
        v_changed NUMBER;
    BEGIN
        EXECUTE IMMEDIATE
            'MERGE INTO thjs.' || p_table || ' t USING (
                SELECT client_id, related_id, fill_bnf
                FROM thjs.bo_plan_261201_v5 WHERE src = :src AND fill_bnf IS NOT NULL
             ) p ON (t.client_id = p.client_id AND t.related_id = p.related_id AND t.related_type = ''5'')
             WHEN MATCHED THEN UPDATE SET t.bnf_type = p.fill_bnf' USING p_src;
        v_changed := SQL%ROWCOUNT;

        EXECUTE IMMEDIATE
            'SELECT COUNT(*) FROM thjs.bo_plan_261201_v5 p
             WHERE p.src = :src AND p.fill_bnf IS NOT NULL AND NOT EXISTS (
                 SELECT 1 FROM thjs.' || p_table || ' t
                 WHERE t.client_id = p.client_id AND t.related_id = p.related_id AND t.related_type = ''5''
                   AND TRIM(t.bnf_type) = p.fill_bnf)'
            INTO v_missing USING p_src;
        IF v_missing <> 0 THEN
            RAISE_APPLICATION_ERROR(-20004, p_table || ' 有 ' || v_missing || ' 条与预览不符');
        END IF;
        DBMS_OUTPUT.PUT_LINE(p_table || ' 实际更新 ' || v_changed || ' 行');
    END;
BEGIN
    SAVEPOINT before_bo_migration;
    IF c_apply <> 1 THEN
        DBMS_OUTPUT.PUT_LINE('当前为预览模式，未写业务表。');
        RETURN;
    END IF;

    MERGE INTO thjs.t_th_benefit_base_info b
    USING (SELECT DISTINCT client_id, target_company, target_bo
           FROM thjs.bo_plan_261201_v5 WHERE create_base = 1) p
    ON (b.client_id = p.client_id)
    WHEN NOT MATCHED THEN INSERT (client_id, company_type, bo_type, full_info_flag)
         VALUES (p.client_id, p.target_company, p.target_bo, NULL);
    DBMS_OUTPUT.PUT_LINE('基础信息实际新增 ' || SQL%ROWCOUNT || ' 个客户');

    SELECT COUNT(*) INTO v_missing
    FROM (SELECT DISTINCT client_id, target_company, target_bo
          FROM thjs.bo_plan_261201_v5 WHERE create_base = 1) p
    WHERE NOT EXISTS (SELECT 1 FROM thjs.t_th_benefit_base_info b
                      WHERE b.client_id = p.client_id AND TRIM(b.company_type) = p.target_company
                        AND TRIM(b.bo_type) = p.target_bo);
    IF v_missing <> 0 THEN
        RAISE_APPLICATION_ERROR(-20003, '有 ' || v_missing || ' 个客户的基础信息与预览不符');
    END IF;

    fill_owners('T_TH_RELAT_INFO', 'REL');
    fill_owners('T_TH_RELAT_INFO_TMP', 'TMP');
    DBMS_OUTPUT.PUT_LINE('三表写入核对通过，尚待当前会话提交。');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO before_bo_migration;
        RAISE;
END;
/

-- D. 同一会话抽查实际落库结果，可在 WHERE 增加客户号条件。
WITH actual AS (
    SELECT 'REL' AS src, client_id, related_id, bnf_type
    FROM thjs.t_th_relat_info WHERE related_type = '5'
    UNION ALL
    SELECT 'TMP', client_id, related_id, bnf_type
    FROM thjs.t_th_relat_info_tmp WHERE related_type = '5'
)
SELECT p.client_id, p.src, p.related_id, p.old_type, p.original_bnf, p.fill_bnf,
       a.bnf_type AS actual_bnf,
       b.company_type AS base_company, b.bo_type AS base_bo, b.full_info_flag AS base_flag
FROM thjs.bo_plan_261201_v5 p
LEFT JOIN actual a ON a.client_id = p.client_id AND a.related_id = p.related_id AND a.src = p.src
LEFT JOIN thjs.t_th_benefit_base_info b ON b.client_id = p.client_id
WHERE p.create_base = 1
ORDER BY p.client_id, p.src, p.related_id;

-- D 核对无误后手动执行 COMMIT；要放弃本次未提交的刷数则手动执行 ROLLBACK。
-- COMMIT;
-- ROLLBACK;
