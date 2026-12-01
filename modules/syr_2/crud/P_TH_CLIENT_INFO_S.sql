CREATE OR REPLACE   PROCEDURE "THJS"."P_TH_CLIENT_INFO_S" (I_CLIENT_ID IN VARCHAR2,
                                            I_CLIENT_NAME IN VARCHAR2,
                                            I_ORGAN_FLAG IN VARCHAR2,
                                            I_ID_TYPE IN VARCHAR2,
                                            I_ID_NO IN VARCHAR2,
                                            I_ID_BEGINDATE IN VARCHAR2,
                                            I_ID_ENDDATE IN VARCHAR2,
                                            I_CLIENT_BELONG IN VARCHAR2,
                                            I_NATIONALITY IN VARCHAR2,
                                            I_BIRTHDAY IN VARCHAR2,
                                            I_OFFICE_ADDRESS IN VARCHAR2,
                                            I_PROVINCE IN VARCHAR2,
                                            I_CITY IN VARCHAR2,
                                            I_DISTRICT IN VARCHAR2,
                                            I_REGISTER_COUNTRY IN VARCHAR2,
                                            I_REGISTER_MONEY_TYPE IN VARCHAR2,
                                            I_REGISTER_FUND IN VARCHAR2,
                                            I_INDUSTRY_TYPE IN VARCHAR2,
                                            I_TEL IN VARCHAR2,
                                            I_SETUP_DATE IN VARCHAR2,
                                            I_BUSI_SCOPE IN VARCHAR2,
                                            I_IS_OBJECT_REPORT IN VARCHAR2,
                                            I_ASSOCIATED_DATE IN VARCHAR2,
                                            I_REMARK IN VARCHAR2,
                                            I_CREATE_USER IN VARCHAR2,
                                            I_CREATE_TIME IN VARCHAR2,
                                            I_UPDATE_USER IN VARCHAR2,
                                            I_UPDATE_TIME IN VARCHAR2,
                                            I_IS_SPECIAL IN VARCHAR2,
                                            I_CLIENT_TYPE IN VARCHAR2,
                                            I_CLIENT_TYPE_OTHER IN VARCHAR2,
                                            I_SPECIAL_MATTERS IN VARCHAR2,
                                            I_MISSING_INFORMATION IN VARCHAR2,
                                            I_MISSING_DRAFT IN VARCHAR2,
                                            I_SPECIAL_MATTERS_OTHER IN VARCHAR2,
                                            I_SPECIAL_REASON IN VARCHAR2,
                                            I_COMPLETED_CDD IN VARCHAR2,
                                            I_LOW_RISK_EXPLANATION IN VARCHAR2,
                                            I_TAKE_MEASURES IN VARCHAR2,
                                            I_COMMUNICATION_RECORDS IN VARCHAR2,
                                            I_AGREE_RECORDS IN VARCHAR2,
                                            I_OTHER_RECORDS IN VARCHAR2,
                                            I_INDUSTRY_TYPE1 IN VARCHAR2,
                                            I_WORK_TYPE IN VARCHAR2,
                                            I_CLIENT_STATUS IN VARCHAR2,
                                            I_DATA_STATUS IN VARCHAR2,
                                            I_RELATED_PROJ IN VARCHAR2,
                                            I_IF_RISK_CLIENT IN VARCHAR2,
                                            I_RISK_LIST_TYPE IN VARCHAR2,
                                            I_PROBLEM_DESC IN VARCHAR2,
                                            I_GRADE_VALUE IN VARCHAR2,
                                            I_GENDER IN VARCHAR2,
                                            I_INCOME IN VARCHAR2,
                                            I_PROFESSION_CODE IN VARCHAR2,
                                            I_POSITION IN VARCHAR2,
                                            I_WORK_PLACE IN VARCHAR2,
                                            I_ZIPCODE IN VARCHAR2,
                                            I_FILLIN_DATE IN VARCHAR2,
                                            I_ID_ADDRESS IN VARCHAR2,
                                            I_PROVINCE1 IN VARCHAR2,
                                            I_CITY1 IN VARCHAR2,
                                            I_DISTRICT1 IN VARCHAR2,
                                            I_ADDRESS IN VARCHAR2,
                                            I_PROVINCE2 IN VARCHAR2,
                                            I_CITY2 IN VARCHAR2,
                                            I_DISTRICT2 IN VARCHAR2,
                                            I_IF_RISK_LIST IN VARCHAR2,
                                            I_INDUSTRY_NAME IN VARCHAR2, --20260623
                                            o_return_msg out varchar2,
                                            o_return_code out integer)
AS
    --==============================================================================
    ----------------------------------------------------------------------------------
    --固定变量
    v_userexp      exception;                                   -- 用户定义错
    v_tradedate    varchar2(8);                                 -- 任务执行时间(业务日期)
    v_exec_func_id integer default '0';                         -- 任务id
    v_func_own     varchar2(20) default 'THJS';            -- 任务归属用户（schema）
    v_func_name    varchar2(2000) default 'p_th_client_info_s'; -- 任务名称(存储过程的名字)
    v_sqlerrm      varchar2(4000);                              -- 错误提示信息
    v_sqlcode      number;                                      -- 错误代码
    v_sqlerrl      varchar2(4000);                              -- 错误行号
    --业务变量
    v_exists number; --判断是是否已填写 add by chengjing 20251205
    v_update_name  varchar2(50);                                -- 客户信息更新人update_user在user表的user_name --add by chengjing全链接生产获取不到userInfo.username
    v_count  number;
    v_samename_count number default 0;
    v_address_flag char(1); --办公住所标识
    
    --==============================================================================
    ---------------------------------------------------------------------------------------
BEGIN

	--add by lxy 增加校验 
     
 	--机构户不可重名，单独校验
 	if I_ORGAN_FLAG = '1' THEN
 	
 		--不同CLIENT_ID，同一客户名称，返回错误
    	select count(1)
      	into v_samename_count
      	from thjs.t_th_client_info t
     	where t.client_id <> I_CLIENT_ID
       	and trim(t.client_name) = trim(I_CLIENT_NAME)
       	and t.client_belong='1';
  
    	if v_samename_count > 0 then
      		o_return_msg  := '已存在同名客户信息，无法保存！';
      		o_return_code := -1;
      		return;
    	end if;
    	
    end if;
  
    	--不同CLIENT_ID，同一统一社会信用代码，返回错误
    select count(1)
      into v_samename_count
      from thjs.t_th_client_info t
     where t.client_id <> I_CLIENT_ID
       and trim(t.id_no) = trim(I_ID_NO)
       and t.client_belong='1';
  
    if v_samename_count > 0 then
      	o_return_msg  := '证件号码重复，如需更新客户名称请修改客户！';
      	o_return_code := -1;
      	return;
    end if;
  
    select case
            when c.cust_name is null then
             '1'
            else
             '0'
          end
      into v_address_flag
      from dual
      left join thjs.tb_fxq_cust_rz_ctrl c
       on c.cust_id = I_CLIENT_ID;

-----------end------
    SELECT COUNT(*)
      INTO
           v_exists
      FROM thjs.T_TH_CLIENT_INFO
     WHERE client_id = I_CLIENT_ID;
     
    select count(1)
    into v_count
    from basic_thjs.wb_user u
    where u.user_id = I_UPDATE_USER;
    
    if v_count > 0 THEN
    	select u.user_name 
    	INTO v_update_name
        from basic_thjs.WB_USER u
        where u.user_id = I_UPDATE_USER;
    end if;
     
    -- 将关联人临时表数据存入正式表
    INSERT INTO thjs.T_TH_RELAT_INFO(CLIENT_ID,RELATED_ID,RELATED_TYPE,ORGAN_FLAG,RELATED_NAME,NATIONALITY,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,BIRTHDAY,SHAREHOLDING_RATIO,BENEFICIARY,ADDRESS,IS_GOVERNMENT_DEPT,OBJECT_ID,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,RELATED_KEY,DATA_STATUS,GENDER,MOBNO1,MOBNO2,ACTCTRL,ACTHDRAT,SHARERATIOSTARTDATE,SHARERATIOENDDATE,ACTCTRLCPNY,ACTCTRLTYPE,OBTAINACTDATE,TERMINATIONACTDATE,ACTOTHERFORMS,ACTCONUPPERMARKET,ACTCONUPPERENTNAME,ACTCONUNISCID,PRIBENFIT,ACTOWNERPROFITRATIO,PROFITRATIOSTARTDATE,PROFITRATIOENDDATE,ACTOWNERPROFITRATIOVOTE,PROFITRATIOVOTESTARTDATE,PROFITRATIOVOTEENDDATE,SENIORMGR,SENIORMGRPOS,ACTDAILYMGMTPOSTOTHER,SENIORMGRCN,SENIORMGRPOSCN,OWNERRIGHTMGMTPOSTOTHER,BNF_TYPE,BO_TYPE,COMPANY_TYPE,FULL_INFO_FLAG,BENEFIT_START_DATE,BENEFIT_END_DATE,SENIORMGRCN_START_DATE,SENIORMGRCN_END_DATE)
		SELECT CLIENT_ID,RELATED_ID,RELATED_TYPE,ORGAN_FLAG,RELATED_NAME,NATIONALITY,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,BIRTHDAY,SHAREHOLDING_RATIO,BENEFICIARY,ADDRESS,IS_GOVERNMENT_DEPT,OBJECT_ID,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,RELATED_KEY,DATA_STATUS,GENDER,MOBNO1,MOBNO2,ACTCTRL,ACTHDRAT,SHARERATIOSTARTDATE,SHARERATIOENDDATE,ACTCTRLCPNY,ACTCTRLTYPE,OBTAINACTDATE,TERMINATIONACTDATE,ACTOTHERFORMS,ACTCONUPPERMARKET,ACTCONUPPERENTNAME,ACTCONUNISCID,PRIBENFIT,ACTOWNERPROFITRATIO,PROFITRATIOSTARTDATE,PROFITRATIOENDDATE,ACTOWNERPROFITRATIOVOTE,PROFITRATIOVOTESTARTDATE,PROFITRATIOVOTEENDDATE,SENIORMGR,SENIORMGRPOS,ACTDAILYMGMTPOSTOTHER,SENIORMGRCN,SENIORMGRPOSCN,OWNERRIGHTMGMTPOSTOTHER,BNF_TYPE,BO_TYPE,COMPANY_TYPE,FULL_INFO_FLAG,BENEFIT_START_DATE,BENEFIT_END_DATE,SENIORMGRCN_START_DATE,SENIORMGRCN_END_DATE
		 FROM thjs.t_th_relat_info_tmp b
    	WHERE b.client_id = I_CLIENT_ID;
    	
    -- 更新关联人正式表数据状态
    UPDATE thjs.T_TH_RELAT_INFO
    SET DATA_STATUS = '1'
    WHERE CLIENT_ID = I_CLIENT_ID;
    
    --插入历史表
    insert into thjs.T_TH_RELAT_INFO_his(CLIENT_ID,RELATED_ID,RELATED_TYPE,ORGAN_FLAG,RELATED_NAME,NATIONALITY,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,BIRTHDAY,SHAREHOLDING_RATIO,BENEFICIARY,ADDRESS,IS_GOVERNMENT_DEPT,OBJECT_ID,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,RELATED_KEY,DATA_STATUS,GENDER,MOBNO1,MOBNO2,ACTCTRL,ACTHDRAT,SHARERATIOSTARTDATE,SHARERATIOENDDATE,ACTCTRLCPNY,ACTCTRLTYPE,OBTAINACTDATE,TERMINATIONACTDATE,ACTOTHERFORMS,ACTCONUPPERMARKET,ACTCONUPPERENTNAME,ACTCONUNISCID,PRIBENFIT,ACTOWNERPROFITRATIO,PROFITRATIOSTARTDATE,PROFITRATIOENDDATE,ACTOWNERPROFITRATIOVOTE,PROFITRATIOVOTESTARTDATE,PROFITRATIOVOTEENDDATE,SENIORMGR,SENIORMGRPOS,ACTDAILYMGMTPOSTOTHER,SENIORMGRCN,SENIORMGRPOSCN,OWNERRIGHTMGMTPOSTOTHER,BNF_TYPE,BO_TYPE,COMPANY_TYPE,FULL_INFO_FLAG,BENEFIT_START_DATE,BENEFIT_END_DATE,SENIORMGRCN_START_DATE,SENIORMGRCN_END_DATE)
    SELECT CLIENT_ID,RELATED_ID,RELATED_TYPE,ORGAN_FLAG,RELATED_NAME,NATIONALITY,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,BIRTHDAY,SHAREHOLDING_RATIO,BENEFICIARY,ADDRESS,IS_GOVERNMENT_DEPT,OBJECT_ID,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,RELATED_KEY,DATA_STATUS,GENDER,MOBNO1,MOBNO2,ACTCTRL,ACTHDRAT,SHARERATIOSTARTDATE,SHARERATIOENDDATE,ACTCTRLCPNY,ACTCTRLTYPE,OBTAINACTDATE,TERMINATIONACTDATE,ACTOTHERFORMS,ACTCONUPPERMARKET,ACTCONUPPERENTNAME,ACTCONUNISCID,PRIBENFIT,ACTOWNERPROFITRATIO,PROFITRATIOSTARTDATE,PROFITRATIOENDDATE,ACTOWNERPROFITRATIOVOTE,PROFITRATIOVOTESTARTDATE,PROFITRATIOVOTEENDDATE,SENIORMGR,SENIORMGRPOS,ACTDAILYMGMTPOSTOTHER,SENIORMGRCN,SENIORMGRPOSCN,OWNERRIGHTMGMTPOSTOTHER,BNF_TYPE,BO_TYPE,COMPANY_TYPE,FULL_INFO_FLAG,BENEFIT_START_DATE,BENEFIT_END_DATE,SENIORMGRCN_START_DATE,SENIORMGRCN_END_DATE
		 FROM thjs.t_th_relat_info_tmp b
    	WHERE b.client_id = I_CLIENT_ID;
    
    -- 删除关联人临时表中该客户的关联人信息
    DELETE FROM THJS.T_TH_RELAT_INFO_TMP WHERE client_id = I_CLIENT_ID;
    
    
    -- 初次新增客户信息
    IF v_exists = 0 THEN
        INSERT INTO thjs.T_TH_CLIENT_INFO (CLIENT_ID,
               CLIENT_NAME,
               ORGAN_FLAG,
               ID_TYPE,
               ID_NO,
               ID_BEGINDATE,
               ID_ENDDATE,
               CLIENT_BELONG,
               NATIONALITY,
               OFFICE_ADDRESS,
               PROVINCE,
               CITY,
               DISTRICT,
               REGISTER_COUNTRY,
               REGISTER_MONEY_TYPE,
               REGISTER_FUND,
               INDUSTRY_TYPE,
               TEL,
               SETUP_DATE,
               BUSI_SCOPE,
               IS_OBJECT_REPORT,
               ASSOCIATED_DATE,
               REMARK,
               CREATE_USER,
               CREATE_TIME,
               UPDATE_USER,
               UPDATE_TIME,
               IS_SPECIAL,
               CLIENT_TYPE,
               CLIENT_TYPE_OTHER,
               SPECIAL_MATTERS,
               MISSING_INFORMATION,
               MISSING_DRAFT,
               SPECIAL_MATTERS_OTHER,
               SPECIAL_REASON,
               COMPLETED_CDD,
               LOW_RISK_EXPLANATION,
               TAKE_MEASURES,
               COMMUNICATION_RECORDS,
               AGREE_RECORDS,
               OTHER_RECORDS,
               INDUSTRY_TYPE1,
               WORK_TYPE,
               CLIENT_STATUS,
               DATA_STATUS,
               RELATED_PROJ,
               IF_RISK_CLIENT,
               RISK_LIST_TYPE,
               PROBLEM_DESC,
               GRADE_VALUE,
               GENDER,
               INCOME,
               PROFESSION_CODE,
               POSITION,
               WORK_PLACE,
               ZIPCODE,
               FILLIN_DATE,
               ID_ADDRESS,
               PROVINCE1,
               CITY1,
               DISTRICT1,
               ADDRESS,
               PROVINCE2,
               CITY2,
               DISTRICT2,
               IF_RISK_LIST,
               CUST_BIZ,
               INDUSTRY_NAME
               )
               VALUES (I_CLIENT_ID,
               I_CLIENT_NAME,
               I_ORGAN_FLAG,
               I_ID_TYPE,
               I_ID_NO,
               I_ID_BEGINDATE,
               I_ID_ENDDATE,
               I_CLIENT_BELONG,
               I_NATIONALITY,
               I_OFFICE_ADDRESS,
               I_PROVINCE,
               I_CITY,
               I_DISTRICT,
               I_REGISTER_COUNTRY,
               I_REGISTER_MONEY_TYPE,
               I_REGISTER_FUND,
               I_INDUSTRY_TYPE,
               I_TEL,
               I_SETUP_DATE,
               I_BUSI_SCOPE,
               I_IS_OBJECT_REPORT,
               I_ASSOCIATED_DATE,
               I_REMARK,
               I_CREATE_USER,
               --nvl(V_CREATE_USER,I_CREATE_USER),
               sysdate,
               I_UPDATE_USER,
               --nvl(V_UPDATE_USER,I_UPDATE_USER),
               sysdate,
               I_IS_SPECIAL,
               I_CLIENT_TYPE,
               I_CLIENT_TYPE_OTHER,
               I_SPECIAL_MATTERS,
               I_MISSING_INFORMATION,
               I_MISSING_DRAFT,
               I_SPECIAL_MATTERS_OTHER,
               I_SPECIAL_REASON,
               I_COMPLETED_CDD,
               I_LOW_RISK_EXPLANATION,
               I_TAKE_MEASURES,
               I_COMMUNICATION_RECORDS,
               I_AGREE_RECORDS,
               I_OTHER_RECORDS,
               I_INDUSTRY_TYPE1,
               I_WORK_TYPE,
               NVL(NULLIF(TRIM(I_CLIENT_STATUS), ''), '0'), -- 入参空时默认正常，避免绕过表 DEFAULT
               I_DATA_STATUS,
               I_RELATED_PROJ,
               I_IF_RISK_CLIENT,
               I_RISK_LIST_TYPE,
               I_PROBLEM_DESC,
               I_GRADE_VALUE,
               I_GENDER,
               I_INCOME,
               I_PROFESSION_CODE,
               I_POSITION,
               I_WORK_PLACE,
               I_ZIPCODE,
               to_char(sysdate,'yyyymmdd'), --20260530 I_FILLIN_DATE,
               I_ID_ADDRESS,
               I_PROVINCE1,
               I_CITY1,
               I_DISTRICT1,
               I_ADDRESS,
               I_PROVINCE2,
               I_CITY2,
               I_DISTRICT2,
               I_IF_RISK_LIST,
               case
               	when I_CREATE_USER = 'admin' then '测试'
               	else '投行'
               end,
               I_INDUSTRY_NAME
               );
        
        COMMIT;
        
        -- 初次填报时将初始信息插入his日志表 add by chengjing 20260703
        INSERT INTO THJS.T_TH_CLIENT_INFO_HIS(CLIENT_ID,CLIENT_NAME,ORGAN_FLAG,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,CLIENT_BELONG,NATIONALITY,BIRTHDAY,OFFICE_ADDRESS,PROVINCE,CITY,DISTRICT,REGISTER_COUNTRY,REGISTER_MONEY_TYPE,REGISTER_FUND,INDUSTRY_TYPE,TEL,SETUP_DATE,BUSI_SCOPE,IS_OBJECT_REPORT,ASSOCIATED_DATE,REMARK,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,IS_SPECIAL,CLIENT_TYPE,CLIENT_TYPE_OTHER,SPECIAL_MATTERS,MISSING_INFORMATION,MISSING_DRAFT,SPECIAL_MATTERS_OTHER,SPECIAL_REASON,COMPLETED_CDD,LOW_RISK_EXPLANATION,TAKE_MEASURES,COMMUNICATION_RECORDS,AGREE_RECORDS,OTHER_RECORDS,INDUSTRY_TYPE1,WORK_TYPE,CLIENT_STATUS,DATA_STATUS,RELATED_PROJ,IF_RISK_CLIENT,RISK_LIST_TYPE,PROBLEM_DESC,GRADE_VALUE,GENDER,INCOME,PROFESSION_CODE,POSITION,WORK_PLACE,ZIPCODE,FILLIN_DATE,ID_ADDRESS,PROVINCE1,CITY1,DISTRICT1,ADDRESS,PROVINCE2,CITY2,DISTRICT2,IF_RISK_LIST,CUST_BIZ,INDUSTRY_NAME)
         SELECT CLIENT_ID,CLIENT_NAME,ORGAN_FLAG,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,CLIENT_BELONG,NATIONALITY,BIRTHDAY,OFFICE_ADDRESS,PROVINCE,CITY,DISTRICT,REGISTER_COUNTRY,REGISTER_MONEY_TYPE,REGISTER_FUND,INDUSTRY_TYPE,TEL,SETUP_DATE,BUSI_SCOPE,IS_OBJECT_REPORT,ASSOCIATED_DATE,REMARK,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,IS_SPECIAL,CLIENT_TYPE,CLIENT_TYPE_OTHER,SPECIAL_MATTERS,MISSING_INFORMATION,MISSING_DRAFT,SPECIAL_MATTERS_OTHER,SPECIAL_REASON,COMPLETED_CDD,LOW_RISK_EXPLANATION,TAKE_MEASURES,COMMUNICATION_RECORDS,AGREE_RECORDS,OTHER_RECORDS,INDUSTRY_TYPE1,WORK_TYPE,CLIENT_STATUS,DATA_STATUS,RELATED_PROJ,IF_RISK_CLIENT,RISK_LIST_TYPE,PROBLEM_DESC,GRADE_VALUE,GENDER,INCOME,PROFESSION_CODE,POSITION,WORK_PLACE,ZIPCODE,FILLIN_DATE,ID_ADDRESS,PROVINCE1,CITY1,DISTRICT1,ADDRESS,PROVINCE2,CITY2,DISTRICT2,IF_RISK_LIST,CUST_BIZ,INDUSTRY_NAME 
         FROM THJS.T_TH_CLIENT_INFO 
         WHERE CLIENT_ID = I_CLIENT_ID;
        
        COMMIT;
        
        -- 初次填报时插入填报人维护表 add by chengjing 20251127
        -- edit: 已存在则跳过，避免重复提交/并发导致同一 client_id 插多条
        INSERT INTO THJS.T_MAINTAINER_INFO (CLIENT_ID,
               MAINTAINER,
               NEW_MAINTAINER,
               UPDATE_USER,
               UPDATE_TIME)
        SELECT I_CLIENT_ID,
               I_CREATE_USER,
               I_CREATE_USER,
               'admin',
               sysdate
          FROM dual
         WHERE NOT EXISTS (
                 SELECT 1
                   FROM THJS.T_MAINTAINER_INFO m
                  WHERE m.CLIENT_ID = I_CLIENT_ID
               );
        
        COMMIT;
        
        
    ELSE
    	-- 更新正式表数据前 将原先数据插入到his日志表 add by chengjing 20260703
    	INSERT INTO THJS.T_TH_CLIENT_INFO_HIS(CLIENT_ID,CLIENT_NAME,ORGAN_FLAG,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,CLIENT_BELONG,NATIONALITY,BIRTHDAY,OFFICE_ADDRESS,PROVINCE,CITY,DISTRICT,REGISTER_COUNTRY,REGISTER_MONEY_TYPE,REGISTER_FUND,INDUSTRY_TYPE,TEL,SETUP_DATE,BUSI_SCOPE,IS_OBJECT_REPORT,ASSOCIATED_DATE,REMARK,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,IS_SPECIAL,CLIENT_TYPE,CLIENT_TYPE_OTHER,SPECIAL_MATTERS,MISSING_INFORMATION,MISSING_DRAFT,SPECIAL_MATTERS_OTHER,SPECIAL_REASON,COMPLETED_CDD,LOW_RISK_EXPLANATION,TAKE_MEASURES,COMMUNICATION_RECORDS,AGREE_RECORDS,OTHER_RECORDS,INDUSTRY_TYPE1,WORK_TYPE,CLIENT_STATUS,DATA_STATUS,RELATED_PROJ,IF_RISK_CLIENT,RISK_LIST_TYPE,PROBLEM_DESC,GRADE_VALUE,GENDER,INCOME,PROFESSION_CODE,POSITION,WORK_PLACE,ZIPCODE,FILLIN_DATE,ID_ADDRESS,PROVINCE1,CITY1,DISTRICT1,ADDRESS,PROVINCE2,CITY2,DISTRICT2,IF_RISK_LIST,CUST_BIZ,INDUSTRY_NAME)
         SELECT CLIENT_ID,CLIENT_NAME,ORGAN_FLAG,ID_TYPE,ID_NO,ID_BEGINDATE,ID_ENDDATE,CLIENT_BELONG,NATIONALITY,BIRTHDAY,OFFICE_ADDRESS,PROVINCE,CITY,DISTRICT,REGISTER_COUNTRY,REGISTER_MONEY_TYPE,REGISTER_FUND,INDUSTRY_TYPE,TEL,SETUP_DATE,BUSI_SCOPE,IS_OBJECT_REPORT,ASSOCIATED_DATE,REMARK,CREATE_USER,CREATE_TIME,UPDATE_USER,UPDATE_TIME,IS_SPECIAL,CLIENT_TYPE,CLIENT_TYPE_OTHER,SPECIAL_MATTERS,MISSING_INFORMATION,MISSING_DRAFT,SPECIAL_MATTERS_OTHER,SPECIAL_REASON,COMPLETED_CDD,LOW_RISK_EXPLANATION,TAKE_MEASURES,COMMUNICATION_RECORDS,AGREE_RECORDS,OTHER_RECORDS,INDUSTRY_TYPE1,WORK_TYPE,CLIENT_STATUS,DATA_STATUS,RELATED_PROJ,IF_RISK_CLIENT,RISK_LIST_TYPE,PROBLEM_DESC,GRADE_VALUE,GENDER,INCOME,PROFESSION_CODE,POSITION,WORK_PLACE,ZIPCODE,FILLIN_DATE,ID_ADDRESS,PROVINCE1,CITY1,DISTRICT1,ADDRESS,PROVINCE2,CITY2,DISTRICT2,IF_RISK_LIST,CUST_BIZ,INDUSTRY_NAME 
    	FROM THJS.T_TH_CLIENT_INFO WHERE CLIENT_ID = I_CLIENT_ID;
        COMMIT;
        
        -- 更新正式表数据
        UPDATE 
               thjs.T_TH_CLIENT_INFO A
           SET A.CLIENT_NAME = I_CLIENT_NAME,
               A.ORGAN_FLAG = I_ORGAN_FLAG,
               A.ID_TYPE = I_ID_TYPE,
               A.ID_NO = I_ID_NO,
               A.ID_BEGINDATE = I_ID_BEGINDATE,
               A.ID_ENDDATE = I_ID_ENDDATE,
              -- A.CLIENT_BELONG = I_CLIENT_BELONG,
               A.NATIONALITY = I_NATIONALITY,
               A.BIRTHDAY = I_BIRTHDAY,
               A.OFFICE_ADDRESS = I_OFFICE_ADDRESS,
               A.PROVINCE = I_PROVINCE,
               A.CITY = I_CITY,
               A.DISTRICT = I_DISTRICT,
               A.REGISTER_COUNTRY = I_REGISTER_COUNTRY,
               A.REGISTER_MONEY_TYPE = I_REGISTER_MONEY_TYPE,
               A.REGISTER_FUND = I_REGISTER_FUND,
               A.INDUSTRY_TYPE = I_INDUSTRY_TYPE,
               A.TEL = I_TEL,
               A.SETUP_DATE = I_SETUP_DATE,
               A.BUSI_SCOPE = I_BUSI_SCOPE,
               A.IS_OBJECT_REPORT = I_IS_OBJECT_REPORT,
               A.ASSOCIATED_DATE = I_ASSOCIATED_DATE,
               A.REMARK = I_REMARK,
               A.UPDATE_USER = NVL(V_UPDATE_NAME,I_UPDATE_USER),
               A.UPDATE_TIME = sysdate,
               A.IS_SPECIAL = I_IS_SPECIAL,
               A.CLIENT_TYPE = I_CLIENT_TYPE,
               A.CLIENT_TYPE_OTHER = I_CLIENT_TYPE_OTHER,
               A.SPECIAL_MATTERS = I_SPECIAL_MATTERS,
               A.MISSING_INFORMATION = I_MISSING_INFORMATION,
               A.MISSING_DRAFT = I_MISSING_DRAFT,
               A.SPECIAL_MATTERS_OTHER = I_SPECIAL_MATTERS_OTHER,
               A.SPECIAL_REASON = I_SPECIAL_REASON,
               A.COMPLETED_CDD = I_COMPLETED_CDD,
               A.LOW_RISK_EXPLANATION = I_LOW_RISK_EXPLANATION,
               A.TAKE_MEASURES = I_TAKE_MEASURES,
               A.COMMUNICATION_RECORDS = I_COMMUNICATION_RECORDS,
               A.AGREE_RECORDS = I_AGREE_RECORDS,
               A.OTHER_RECORDS = I_OTHER_RECORDS,
               A.INDUSTRY_TYPE1 = I_INDUSTRY_TYPE1,
               A.WORK_TYPE = I_WORK_TYPE,
               --A.CLIENT_STATUS = I_CLIENT_STATUS,
               A.DATA_STATUS = I_DATA_STATUS,
               A.RELATED_PROJ = I_RELATED_PROJ,
               A.IF_RISK_CLIENT = I_IF_RISK_CLIENT,
               A.RISK_LIST_TYPE = I_RISK_LIST_TYPE,
               A.PROBLEM_DESC = I_PROBLEM_DESC,
               A.GRADE_VALUE = I_GRADE_VALUE,
               A.GENDER = I_GENDER,
               A.INCOME = I_INCOME,
               A.PROFESSION_CODE = I_PROFESSION_CODE,
               A.POSITION = I_POSITION,
               A.WORK_PLACE = WORK_PLACE,
               A.ZIPCODE = I_ZIPCODE,
               A.FILLIN_DATE = to_char(sysdate,'yyyymmdd'), --20260530 I_FILLIN_DATE,
               A.ID_ADDRESS = I_ID_ADDRESS,
               A.PROVINCE1 = I_PROVINCE1,
               A.CITY1 = I_CITY1,
               A.DISTRICT1 = I_DISTRICT1,
               A.ADDRESS = I_ADDRESS,
               A.PROVINCE2 = I_PROVINCE2,
               A.CITY2 = I_CITY2,
               A.DISTRICT2 = I_DISTRICT2,
               A.IF_RISK_LIST = I_IF_RISK_LIST,
               A.INDUSTRY_NAME = I_INDUSTRY_NAME
         where A.CLIENT_ID = I_CLIENT_ID;
        COMMIT;
               
        /*-- 编辑客户信息时更新填报人维护表数据 add by chengjing 20260330
        UPDATE THJS.T_MAINTAINER_INFO 
        SET NEW_MAINTAINER = (case when v_count > 0 then v_update_name else I_UPDATE_USER end),--I_UPDATE_USER,--nvl(v_update_name,I_UPDATE_USER),
			UPDATE_TIME = sysdate
        where client_id = I_CLIENT_ID;
        COMMIT;*/
    END IF;
    o_return_msg  := '执行成功';
    o_return_code := 0;
exception
    -- 非预定义异常处理
when v_userexp then
    rollback;
    v_sqlerrm := sqlerrm;
    v_sqlcode := sqlcode;
    v_sqlerrl := dbms_utility.format_error_backtrace();
    THJS.p_write_error_log(i_tradedate    => v_tradedate,
                                i_exec_func_id => v_exec_func_id,
                                i_func_own     => v_func_own,
                                i_func_name    => v_func_name,
                                i_occur_time   => sysdate,
                                i_sqlerrm      => v_sqlerrm,
                                i_sqlcode      => v_sqlcode,
                                i_sqlerrl      => v_sqlerrl);
    commit;
    raise;
    -- 预定义异常处理
when others then
    rollback;
    v_sqlerrm := sqlerrm;
    v_sqlcode := sqlcode;
    v_sqlerrl := dbms_utility.format_error_backtrace();
    THJS.p_write_error_log(i_tradedate    => v_tradedate,
                                i_exec_func_id => v_exec_func_id,
                                i_func_own     => v_func_own,
                                i_func_name    => v_func_name,
                                i_occur_time   => sysdate,
                                i_sqlerrm      => v_sqlerrm,
                                i_sqlcode      => v_sqlcode,
                                i_sqlerrl      => v_sqlerrl);
    commit;
    raise;
END;
/
