/****** Object:  Job [Wash]    Script Date: 5/15/2026 11:18:39 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:18:39 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Wash', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'No description available.', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'IBP.COM\jwilson', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check if Primary Replica]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Check if Primary Replica', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=1, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'IF sys.fn_hadr_is_primary_replica(''IBP_DB'') <> 1	
THROW 50000, ''This is not the primary replica.'', 1;', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Update Database]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Update Database', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'CmdExec', 
		@command=N'powershell -file  C:\Source\PowerShell\Wash2.ps1', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Relink SQL Users]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Relink SQL Users', 
		@step_id=3, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'use ibp_db
EXEC sp_change_users_login ''Update_One'', ''svc_jobsgateway'', ''svc_jobsgateway''  
EXEC sp_change_users_login ''Update_One'', ''reportuser'', ''reportuser'' 
EXEC sp_change_users_login ''Update_One'', ''FluentMigrator'', ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''grafana'', ''grafana'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 
EXEC sp_change_users_login ''Update_One'', ''jobcoreuser'', ''jobcoreuser'' 
EXEC sp_change_users_login ''Update_One'', ''ReBisLocalReader'', ''ReBisLocalReader'' 
EXEC sp_change_users_login ''Update_One'', ''svc_audit'', ''svc_audit'' 
EXEC sp_change_users_login ''Update_One'', ''invoice_writer'', ''invoice_writer'' 

use ibp_db_rebilling
EXEC sp_change_users_login ''Update_One'', ''FluentMigrator'', ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''ReBisLocalReader'', ''ReBisLocalReader'' 
EXEC sp_change_users_login ''Update_One'', ''svc_audit'', ''svc_audit'' 


use [ibp_db];
-- Grant Permissions to objects
grant SELECT on acd_type to JFOS_CDM;
grant SELECT on app_application_groups to JFOS_CDM;
grant SELECT on app_application_policy to JFOS_CDM;
grant SELECT on apu_application_user to JFOS_CDM;
grant SELECT on apu_mnu_live to JFOS_CDM;
grant SELECT on apu_mnu_report to JFOS_CDM;
grant SELECT on apu_ofm to JFOS_CDM;
grant SELECT on ari_invoice to JFOS_CDM;
grant SELECT on ari_invoice_other to JFOS_CDM;
grant SELECT on arp_ar_paymenttype to JFOS_CDM;
grant SELECT on art_ar_transactiontype to JFOS_CDM;
grant SELECT on art_ast to JFOS_CDM;
grant SELECT on ast_ar_subtransactiontype to JFOS_CDM;
grant SELECT on cdm_apr_approvals to JFOS_CDM;
grant SELECT on cdm_apr_approvals_history to JFOS_CDM;
grant SELECT on cdm_apu_approvers to JFOS_CDM;
grant SELECT on cdm_art_exceptions to JFOS_CDM;
grant SELECT on cdm_creditdebit_memo to JFOS_CDM;
grant SELECT on cdm_lvl_approval_levels to JFOS_CDM;
grant SELECT on cdm_status to JFOS_CDM;
grant SELECT on mnu_menu to JFOS_CDM;
grant SELECT on ofm_office_master to JFOS_CDM;
grant select on csm_customer to jfos_cdm;
grant select on cnt_contact_type to jfos_cdm;
grant select on cnm_contact to jfos_cdm;
grant select on att_files to jfos_cdm;
grant select on att_request to jfos_cdm;
grant select on att_types to jfos_cdm;
grant select on jbn_job_number to jfos_cdm;
grant select on jbp_job_phase to jfos_cdm;
grant select on bcf_types to jfos_cdm;
grant select on arc_ar_cashreceipt to jfos_cdm;
grant select on acd_cash_distribution to JFOS_CDM;
grant select on att_branch_config to jfos_cdm;
--grant select on ofm_office_master_extension to jfos_cdm;
grant select on region to jfos_cdm;
grant select on jbt_job_type to jfos_cdm;
grant select on jbs_job_status to jfos_cdm;
grant select on jps_job_proposal_status to jfos_cdm;
grant select on prm_params to jfos_cdm;
grant select on slr_sales_rep to jfos_cdm;
grant select on archive_arc_ar_cashreceipt_all_view to jfos_cdm;
grant select on archive_acd_cash_distribution_all_view to jfos_cdm;
grant select on jfos_object to jfos_cdm;
GRANT SELECT ON [Split] TO jfos_cdm
grant execute on sp_cdm_apu_apr_perms to jfos_cdm;
grant execute on sp_cdm_apr_approval_edit to jfos_cdm;
grant execute on sp_cdm_creditdebit_memo_list to jfos_cdm;
grant execute on sp_jbp_phase_summary_cost_w_tax to jfos_cdm;
grant execute on sp_cdm_apu_comp_perms to jfos_cdm;
grant execute on sp_arc_ar_cashreceipt_edit to jfos_cdm;
grant execute on sp_acd_cash_distribution_edit to jfos_cdm;
grant execute on sp_cdm_creditdebit_memo_complete to jfos_cdm;
grant execute on sp_cdm_get_approvals to jfos_cdm;
grant execute on sp_cdm_creditdebit_memo_list_summary to jfos_cdm;
grant execute on sp_cdm_apu_rej_perms to jfos_cdm;
grant execute on sp_cdm_creditdebit_memo_edit to jfos_cdm;', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Enable Dev Users]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Enable Dev Users', 
		@step_id=4, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'exec [ibp_dave].[dbo].[sp_populateDevUsers]
GO

update apu_application_user
	set disable_user = 1,
	last_mod_by = 1,
	last_mod_date = GETDATE()

update ofm_office_master set ofm_use_emailer = 0 where ofm_use_emailer <> 0

GO

update IBP_DB.dbo.apu_application_user set disable_user = 0, apu_disable_logon = null, create_jobs = 1, gen_invoice = 1, gen_rtl_invoice = 1,
apu_disable_cust_edit = 0, apu_modify_schedule = 1, app_id = 8, apu_dashboard_ID = 0, apu_dashboard_nav = 1, default_all_dsh_id = 0, tmp_ID = 9 
where apu_id in (select apu_id from ibp_dave.dbo.developmentUsers) or apu_id in (4406, 6682, 6495,6817,6423,6861,6862,4311,4523,5747,2879,1694,7058)

update app_application_policy set readonly = 0 where app_ID = 8 and readonly <> 0

declare @tmp_ID int = 9

insert into tmp_menu(tmp_ID, mnu_ID, create_date, create_by)
select @tmp_ID, mnu.mnu_id, getdate(), 2095 from mnu_menu as mnu
left join tmp_menu as tmp on tmp.mnu_ID = mnu.mnu_id and tmp_ID = @tmp_ID
where tmp.mnu_ID is null and mnu.disabled = 0 and mnu.mnu_id > 0

GO

update apu_application_user set email = ''sample@installed.net'' where apu_id not in (select apu_id from ibp_dave.dbo.developmentUsers)
GO

USE [IBP_DB]
EXEC sp_addrolemember N''db_owner'', N''IBP.COM\DeveloperGroupCode''
GO

IF NOT EXISTS(

    SELECT 1
    FROM sys.database_principals
    WHERE name = N''IBP.COM\SCampos''
)
BEGIN
    CREATE USER [IBP.COM\SCampos] FOR LOGIN [IBP.COM\SCampos];
END
GO
ALTER ROLE [db_datareader] ADD MEMBER [IBP.COM\SCampos];
GO



IF (EXISTS(SELECT NULL FROM user_preference WHERE description = ''Favorites'' AND user_id = 6682))
  DELETE FROM user_preference WHERE description = ''Favorites'' AND user_id = 6682;
GO

INSERT INTO user_preference ([id],[version],[created_ts],[created_by],[updated_ts],[updated_by],[user_id],[description],[value])
VALUES (NEWID(), DATEDIFF(s, ''1970-01-01 00:00:00'', GETDATE()),GETDATE(), 6682, GETDATE(), 6682, 6682, ''Favorites'', ''105,324,331,332,341,342,577,586,2,594,3,236,5,4,102,98,224,142,241,589,197,198,199,339,340,193,195,194,588,417'');
GO

USE [ibp_db_rebilling]
EXEC sp_addrolemember N''db_owner'', N''IBP.COM\DeveloperGroupCode''
GO

IF NOT EXISTS(

    SELECT 1
    FROM sys.database_principals
    WHERE name = N''IBP.COM\SCampos''
)
BEGIN
    CREATE USER [IBP.COM\SCampos] FOR LOGIN [IBP.COM\SCampos];
END
GO
ALTER ROLE [db_datareader] ADD MEMBER [IBP.COM\SCampos];
GO


use ibp_db

IF NOT EXISTS (SELECT name FROM sys.database_principals WHERE name = ''ar_writer'')
BEGIN
    CREATE USER ar_writer FOR LOGIN ar_writer;
    PRINT ''✓ Database user ar_writer created in '' + DB_NAME();
END
ELSE
BEGIN
    PRINT ''- Database user ar_writer already exists in '' + DB_NAME();
END
GO

-- Core read permission
IF IS_ROLEMEMBER(''db_datareader'', ''ar_writer'') = 0
    ALTER ROLE db_datareader ADD MEMBER ar_writer;

IF IS_ROLEMEMBER(''db_datawriter'', ''ar_writer'') = 0
    ALTER ROLE db_datawriter ADD MEMBER ar_writer;', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Dev Properties]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Dev Properties', 
		@step_id=5, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE ibp_db

IF EXISTS (SELECT * FROM IBP_DB.dbo.prm_params WHERE param_name = ''watermark'')
update IBP_DB.dbo.prm_params SET param_value = ''Dev Sample'' WHERE param_name = ''watermark''
else
insert into IBP_DB.dbo.prm_params (param_name, param_value, create_date, create_by, prm_id)
values ( ''watermark'', ''Dev Sample'', getdate(),2095, NEWID())
GO


 update cnm_contact
	set cnm_email = ''sample@installed.net''
where cnm_email not like ''%@installed.net'' and cnm_email <> ''''

GO


USE IBP_DB
truncate table [IBP_DB].[dbo].[att_files]
truncate table [IBP_DB].[dbo].[att_request]

declare @tmp table ( att_environment varchar(255), att_basePath varchar(255), att_archivePath varchar(255), att_deletePath varchar(255))

insert into @tmp (att_environment, att_basePath, att_archivePath, att_deletePath)
values
	(''DEV'',''\\vsvrFSVSSw400\JC_Attach_Default\DEV\DEV-BASE'', ''\\vsvrFSVSSw400\JC_Attach_Default\DEV\DEV-ARCH'',''\\vsvrFSVSSw400\JC_Attach_Default\DEV\DEV-DELETE''),
	(''UAT'',''\\vsvrFSVSSw400\JC_Attach_Default\UAT\UAT-BASE'',''\\vsvrFSVSSw400\JC_Attach_Default\UAT\UAT-ARCH'',''\\vsvrFSVSSw400\JC_Attach_Default\UAT\UAT-DELETE'' ),
	(''STAGE'',''\\vsvrFSVSSw400\JC_Attach_Default\STAGE\STG-BASE'',''\\vsvrFSVSSw400\JC_Attach_Default\STAGE\STG-ARCH'',''\\vsvrFSVSSw400\JC_Attach_Default\STAGE\STG-DELETE'')

UPDATE CFG
	SET 
		CFG.att_basePath = T.att_basePath,
		CFG.att_archivePath = T.att_archivePath,
		CFG.att_deletePath = T.att_deletePath
FROM 
IBP_DB.dbo.att_config AS CFG
JOIN @tmp AS T ON t.att_environment = CFG.att_environment



truncate table [IBP_DB].[dbo].[notification_queue]
truncate table [IBP_DB].[dbo].[device_token]


INSERT INTO ibp_db.dbo.user_grid_state (id,version,created_ts,created_by,updated_ts,updated_by,user_id,grid_code,description,column_state,search_bar,filter_by,is_default) VALUES
     (''5E701107-935D-42DB-D93E-08DA44DD5B25'',1723573690616,''2024-08-13 18:28:10.039'',5,''2024-08-13 18:28:10.616'',5,1,''customer'',''New Test'',''ColumnState'',NULL,''{}'',0);
', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Dashboard Catch Up]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Dashboard Catch Up', 
		@step_id=6, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'INSERT INTO [IBP_DB].[dbo].[dsh_process_control]
(
	[ProcessDate]
	, [StartTime]
	, [EndTime]
)

VALUES
(
	dbo.cDatePart(getdate()-1),getdate(),getdate()
)', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Data Warehouse Permissions]    Script Date: 5/15/2026 11:18:39 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Data Warehouse Permissions', 
		@step_id=7, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE [IBP_DB]
GO

IF NOT EXISTS (SELECT name
                FROM [sys].[database_principals]
                WHERE name = N''IBP.COM\agt_sqlsDW1w400'')

BEGIN
    CREATE USER [IBP.COM\agt_sqlsDW1w400] FOR LOGIN [IBP.COM\agt_sqlsDW1w400]

END

USE [IBP_DB]
GO
ALTER ROLE [db_datareader] ADD MEMBER [IBP.COM\agt_sqlsDW1w400]
GO


USE [IBP_DB_Rebilling]
IF NOT EXISTS (SELECT name
                FROM [sys].[database_principals]
                WHERE name = N''IBP.COM\agt_sqlsDW1w400'')

BEGIN
    CREATE USER [IBP.COM\agt_sqlsDW1w400] FOR LOGIN [IBP.COM\agt_sqlsDW1w400]

END
GO
ALTER ROLE [db_datareader] ADD MEMBER [IBP.COM\agt_sqlsDW1w400]
GO
USE [IBP_DB_Rebilling]
GO
ALTER ROLE [db_denydatawriter] ADD MEMBER [IBP.COM\agt_sqlsDW1w400]
GO


use [IBP_DB]
GO
GRANT EXECUTE ON [dbo].[sp_dw_inv_costing] TO [IBP.COM\agt_sqlsDW1w400]
GO
use [IBP_DB]
GO
GRANT EXECUTE ON [dbo].[sp_dw_reversals] TO [IBP.COM\agt_sqlsDW1w400]
GO
use [IBP_DB]
GO
GRANT EXECUTE ON [dbo].[sp_dw_wip_phases] TO [IBP.COM\agt_sqlsDW1w400]
GO
use [IBP_DB]
GO
GRANT EXECUTE ON [dbo].[cDatePart] TO [IBP.COM\agt_sqlsDW1w400]
GO
use [IBP_DB]
GO
GRANT INSERT ON [dbo].[emp_employee] TO [IBP.COM\agt_sqlsDW1w400]
GO
GRANT EXECUTE ON [dbo].[sp_report_xfer] TO [IBP.COM\agt_sqlsDW1w400]
GO
GRANT EXECUTE ON [dbo].[sp_report_cash_receipts_and_applications_SQL] TO [IBP.COM\agt_sqlsDW1w400]
GO
GRANT EXECUTE ON [dbo].[sp_report_po_log] TO [IBP.COM\agt_sqlsDW1w400]
GO', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Sunday Wash', 
		@enabled=1, 
		@freq_type=8, 
		@freq_interval=1, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20241016, 
		@active_end_date=99991231, 
		@active_start_time=90000, 
		@active_end_time=235959, 
		@schedule_uid=N'438ce9a7-2066-4f04-a1e5-24c0eea143d7'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

