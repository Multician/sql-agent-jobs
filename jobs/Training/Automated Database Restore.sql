/****** Object:  Job [Automated Database Restore]    Script Date: 5/15/2026 11:21:42 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:21:42 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Automated Database Restore', 
		@enabled=1, 
		@notify_level_eventlog=2, 
		@notify_level_email=3, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'On-Demand Restore of LIVE data to Training Environment', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'sa', 
		@notify_email_operator_name=N'ITAlerts', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Copy Backup Files]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Copy Backup Files', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'CmdExec', 
		@command=N'powershell -file  C:\Source\PowerShell\Wash.ps1', 
		@flags=32
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Disable jobcoreuser prior to DB restore]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Disable jobcoreuser prior to DB restore', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE [master]
GO
DENY CONNECT SQL TO [jobcoreuser]
GO
ALTER LOGIN [jobcoreuser] DISABLE
GO', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Set SINGLE_USER]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Set SINGLE_USER', 
		@step_id=3, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'ALTER DATABASE  [IBP_DB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE ', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Backup log tail for restore]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Backup log tail for restore', 
		@step_id=4, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'BACKUP LOG [IBP_DB] TO  DISK = N''E:\UserDB\IBP_DB\ibp_db_tail.trn'' 
WITH  NO_TRUNCATE , NOFORMAT, NOINIT,  
NAME = N''IBP_DB-Transaction Log TAIL Backup'', 
SKIP, NOREWIND, NOUNLOAD,  NORECOVERY ,  STATS = 10
GO

declare @backupSetId as int
select @backupSetId = position from msdb..backupset where database_name=N''ibp_db'' and backup_set_id=(select max(backup_set_id) 
from msdb..backupset where database_name=N''ibp_db'' )
if @backupSetId is null begin raiserror(N''Verify failed. Backup information for database ''''ibp_db'''' not found.'', 16, 1) end
else 
RESTORE VERIFYONLY FROM  DISK =  N''E:\UserDB\IBP_DB\ibp_db_tail.trn''  
	WITH  FILE = @backupSetId,  NOUNLOAD,  NOREWIND
GO



', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Restore Database]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Restore Database', 
		@step_id=5, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'RESTORE DATABASE [IBP_DB]
FROM DISK = ''E:\sql\wash\IBP_DB_NIGHTLY.BAK''
WITH MOVE ''IBP_DB_DATA'' TO ''F:\SQL\IBP_DB_DATA.mdf'', 
      MOVE ''IBP_DB_Log'' TO ''G:\SQL\IBP_DB_log.ldf''', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Shrink Tran]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Shrink Tran', 
		@step_id=6, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE IBP_db
DBCC SHRINKFILE (IBP_db_log, TRUNCATEONLY)', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Set MULTI_USER]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Set MULTI_USER', 
		@step_id=7, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'ALTER DATABASE [IBP_DB] SET MULTI_USER
', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Enable jobcoreuser after DB restore]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Enable jobcoreuser after DB restore', 
		@step_id=8, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE [master]
GO
GRANT CONNECT SQL TO [jobcoreuser]
GO
ALTER LOGIN [jobcoreuser] ENABLE
GO', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Drop AuditCORE Triggers]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Drop AuditCORE Triggers', 
		@step_id=9, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'-- Created 2014-09-22 dsmith
-- Required for servers not running AuditCORE
--
if exists (select * from sys.triggers where name = ''tr_auditcore_track_routine'')
DROP TRIGGER tr_auditcore_track_routine ON database;
if exists (select * from sys.triggers where name = ''tr_auditcore_track_routine_drop'')
DROP TRIGGER tr_auditcore_track_routine_drop ON database;
if exists (select * from sys.triggers where name = ''tr_auditcore_track_table'')
DROP TRIGGER tr_auditcore_track_table ON database;
if exists (select * from sys.triggers where name = ''tr_auditcore_track_table_drop'')
DROP TRIGGER tr_auditcore_track_table_drop ON database;

if exists (select * from sys.triggers where name = ''tr_auditcore_track_view_drop'')
DROP TRIGGER tr_auditcore_track_view_drop ON database;
if exists (select * from sys.triggers where name = ''tr_auditcore_track_view'')
DROP TRIGGER tr_auditcore_track_view ON database;', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Relink users]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Relink users', 
		@step_id=10, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'use ibp_db 
EXEC sp_change_users_login ''Update_One'', ''reportuser'', ''reportuser'' 
use IBP_DB_ARCHIVE 
EXEC sp_change_users_login ''Update_One'', ''reportuser'', ''reportuser''', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [UpdateOne jobCORE Modernization and Mobile]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'UpdateOne jobCORE Modernization and Mobile', 
		@step_id=11, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'/*-------
GIVE PERMS
-------*/
/*
USE [master];


EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''FluentMigrator'', @LoginName = ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 
*/
use [ibp_db_stats];

EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''FluentMigrator'', @LoginName = ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 

grant select on dbo.pdf_archive to jfos_cdm;
grant insert on dbo.cdm_pickup_queue to jfos_cdm;


use [ibp_deletes];

EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''FluentMigrator'', @LoginName = ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 

grant insert on dbo.cdm_creditdebit_memo to jfos_cdm;
grant insert on dbo.cdm_apr_approvals to jfos_cdm;


use [ibp_db];

EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''FluentMigrator'', @LoginName = ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 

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
grant execute on sp_cdm_creditdebit_memo_edit to jfos_cdm;


use [ibp_db_archive];

EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''FluentMigrator'', @LoginName = ''FluentMigrator'' 
EXEC sp_change_users_login ''Update_One'', ''JFOS_CDM'', ''JFOS_CDM'' 

grant select on dbo.arc_ar_cashreceipt to jfos_cdm;
grant select on dbo.acd_cash_distribution to jfos_cdm;
grant select on dbo.jbp_job_phase to jfos_cdm;
grant select on dbo.jbn_job_number to jfos_cdm;
grant select on dbo.ari_invoice to jfos_cdm;


/*-------
MODERNIZATION ACCOUNT
-------*/

 
USE [ibp_db];

EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''jobcoreuser'', @LoginName = ''jobcoreuser'' 
grant CONNECT to jobcoreuser;
exec sp_addrolemember ''db_datareader'', ''jobcoreuser'';
exec sp_addrolemember ''db_datawriter'', ''jobcoreuser'';
grant exec to jobcoreuser;
 
use [ibp_db_archive];
EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''jobcoreuser'', @LoginName = ''jobcoreuser'' 
grant CONNECT to jobcoreuser;
exec sp_addrolemember ''db_datareader'', ''jobcoreuser'';
exec sp_addrolemember ''db_datawriter'', ''jobcoreuser'';
 
use [ibp_db_stats];
EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''jobcoreuser'', @LoginName = ''jobcoreuser'' 
grant CONNECT to jobcoreuser;
exec sp_addrolemember ''db_datareader'', ''jobcoreuser'';
exec sp_addrolemember ''db_datawriter'', ''jobcoreuser'';
 
use [ibp_deletes];
EXEC sp_change_users_login @Action = ''Update_One'', @UserNamePattern = ''jobcoreuser'', @LoginName = ''jobcoreuser'' 
grant CONNECT to jobcoreuser;
exec sp_addrolemember ''db_datareader'', ''jobcoreuser'';
exec sp_addrolemember ''db_datawriter'', ''jobcoreuser'';
', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Modern Update]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Modern Update', 
		@step_id=12, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'truncate table [IBP_DB].[dbo].[notification_queue]
GO
truncate table [IBP_DB].[dbo].[device_token]
GO', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Recreate CDM Email Job]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Recreate CDM Email Job', 
		@step_id=13, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'/*-------
SETUP DB MAIL
-------*/

USE [msdb]
GO

/****** Object:  Job [Send CDM Email]    Script Date: 11/23/2021 11:25:58 AM ******/
if exists (SELECT name FROM msdb.dbo.sysjobs where name like ''%Send CDM Email%'')
EXEC msdb.dbo.sp_delete_job @job_name=N''Send CDM Email'', @delete_unused_schedule=1
GO


use master
declare @server_name varchar(20),
	@smtp_server_name varchar(20),
	@display_name varchar(50) 

select @server_name = upper(@@servername)

if @server_name = ''VSVRJCPSQL1W901''
begin
	set @smtp_server_name = ''alpha.installed.net''
	set @display_name = ''jobCORE Notifications''
end
else if @server_name = ''VSVRJCRSQL1W901''
begin
	set @smtp_server_name = ''vsvrrpt01w901''
	set @display_name = ''jobCORE Notifications - Reporting''
end
else if @server_name = ''VSVRJCTSQL2W901''
begin
	set @smtp_server_name = ''vsvrTRAIN01w901''
	set @display_name = ''jobCORE Notifications - Training''
end
else if @server_name = ''VSVRJCUSQL1W400''
begin
	set @smtp_server_name = ''vsvrWEBUAT1w400''
	set @display_name = ''jobCORE Notifications - UAT''
end
else if @server_name = ''VSVRJCSSQL1W400''
begin
	set @smtp_server_name = ''vsvrWEBSTG3w400''
	set @display_name = ''jobCORE Notifications - STAGE''
end
else
begin
	set @smtp_server_name = ''vsvrSMTPdevW400''
	set @display_name = ''jobCORE Notifications - DEV''
end

if exists(
select * from [msdb].[dbo].[sysmail_profile]
	 where [sysmail_profile].[name] like ''%CDM Notifier%''
)
begin
	exec msdb.dbo.sysmail_delete_profile_sp @profile_name=''CDM Notifier''
end  
-- Create a Database Mail profile  
EXECUTE msdb.dbo.sysmail_add_profile_sp  
    @profile_name = ''CDM Notifier'',  
    @description = ''This profile is set up to send emails to users regarding CDMs.'' ;  

if exists(
SELECT [sysmail_account].[name] AS [Account Name]
FROM [msdb].[dbo].[sysmail_server]
     INNER JOIN [msdb].[dbo].[sysmail_account] ON [sysmail_server].[account_id] = [sysmail_account].[account_id] 
	 where [sysmail_account].[name] like ''%cdmEmailer%''
)
begin
	exec msdb.dbo.sysmail_delete_account_sp @account_name=''cdmEmailer''
end
-- Create a Database Mail account  
EXECUTE msdb.dbo.sysmail_add_account_sp  
    @account_name = ''cdmEmailer'',  
    @description = ''Sends messages regarding cdms.'',  
    @email_address = ''no-reply@installed.net'',
    @display_name = @display_name,  
    @mailserver_name = @smtp_server_name,
	@port = 25,
	@enable_ssl = 0,
	@use_default_credentials = 2;
  
-- Add the account to the profile  
EXECUTE msdb.dbo.sysmail_add_profileaccount_sp  
    @profile_name = ''CDM Notifier'',  
    @account_name = ''cdmEmailer'',  
    @sequence_number = 1 ;

/*-------
creates job to send emails out
-------*/

USE [msdb]

GO

/****** Object:  Job [Send CDM Email]    Script Date: 11/11/2020 3:02:54 PM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 11/11/2020 3:02:55 PM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N''[Uncategorized (Local)]'' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N''JOB'', @type=N''LOCAL'', @name=N''[Uncategorized (Local)]''
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

Declare @startDate char(8)
SELECT @startDate = CONVERT(CHAR(8),getdate(),112)

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N''Send CDM Email'', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N''Sends CDM notifications that are created either by web interface or mobile app.'', 
		@category_name=N''[Uncategorized (Local)]'', 
		@owner_login_name=N''sa'', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check / Send Mail]    Script Date: 11/11/2020 3:02:55 PM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N''Check / Send Mail'', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N''TSQL'', 
		@command=N''set nocount on 

--Submit cleanup request
declare @6month date = dateadd(MONTH, -6, Getdate())
declare @6Week date = dateadd(WEEK, -6, Getdate())

exec msdb.dbo.sysmail_delete_log_sp @logged_before = @6Week, @event_type = ''''success''''
exec msdb.dbo.sysmail_delete_mailitems_sp @sent_before = @6Week, @sent_status = ''''sent''''
exec msdb.dbo.sysmail_delete_log_sp @logged_before = @6month, @event_type = ''''information''''


-- declare local vars we need in the script
DECLARE 
	@vTO varchar(max),
	@vCC varchar(max),
	@vSubject  varchar(max),
	@vBody varchar(max),
	@EmailID uniqueidentifier,
	@flaged bit = 0 --using this to tell if there is an email that we need to send, if stays 0 then no email sent.
	;

-- declare cursor to get a result set w
DECLARE cdm_mail CURSOR LOCAL FAST_FORWARD READ_ONLY FOR
	select	coalesce(ibp_db.dbo.udf_cdm_get_approver_email_to(cdm_view.cdm_id, create_by, que.cdm_lvl_id), '''''''') as vTO,
			coalesce(ibp_db.dbo.udf_cdm_get_approver_cc_to(cdm_view.cdm_id, create_by, que.cdm_lvl_id), '''''''') as vCC,
			CASE WHEN que.cdm_apr_status = 5 THEN
			''''Rejected Memo''''			
			ELSE
			''''You have a memo ready for review'''' 
			END
			as vSubject,
			CASE WHEN que.cdm_apr_status = 5 THEN
			''''Rejected Memo: (CDM ID = '''' + convert(varchar(10), cdm_view.cdm_id) + ''''):<br>''''			
			ELSE
			''''Please review and approve / reject the following memo (CDM ID = '''' + convert(varchar(10), cdm_view.cdm_id) + ''''):<br>''''
			END +
			''''<br>'''' +
			''''Branch: '''' + cdm_view.ofm_name + ''''<br>'''' +
			''''Invoice: '''' + convert(varchar(20), cdm_view.ari_id) + ''''<br>'''' +
			''''Invoice Amount: $'''' + convert(varchar(20), cdm_view.ari_amount) + ''''<br>'''' +
			''''Invoice Balance: $'''' + convert(varchar(20), convert(money, cdm_view.balance)) + ''''<br>'''' +
			''''Customer Name: '''' + cdm_view.csm_name + ''''<br>'''' +
			''''Customer Code: '''' + cdm_view.csm_code + ''''<br>'''' +
			''''<br>'''' +
			''''Post Date: '''' + convert(varchar(20), cdm_view.cdm_post_date) + ''''<br>'''' +
			''''Request Type: '''' + cdm_view.cdm_type_desc + ''''<br>'''' +
			''''CDM Amount: $'''' + convert(varchar(20), cdm_view.cdm_amount) + ''''<br>'''' +
			''''Adjusted Invoice Balance: $'''' + convert(varchar(20), convert(money, cdm_view.pendingBalance)) + ''''<br>'''' +
			''''Reason for Adjustment: '''' + cdm_view.cdm_notes + ''''<br>'''' +
			''''Trans Type: '''' + cdm_view.art_type + ''''<br>'''' +
			''''Sub Trans Type: '''' + coalesce(cdm_view.ast_type, ''''Nothing Selected'''') + ''''<br>'''' +
			+ ''''<br>'''' +
			CASE WHEN @@servername = ''''VSVRJCPSQL1W901'''' THEN
			''''<a href="http://alpha.installed.net/jobCORE">http://alpha.installed.net/jobCORE</a>'''' + ''''<br>''''
			ELSE
			''''<a href="http://uat.installed.net/jobCORE">http://uat.installed.net/jobCORE</a>'''' + ''''<br>''''
			END +
			+ ''''<br>'''' +
			coalesce(replace(replace(ibp_db.dbo.udf_cdm_get_approvals(cdm_view.cdm_id), ''''&lt;'''', ''''<''''), ''''&gt;'''', ''''>''''), '''''''') as vBody,
			que.ID as EmailID
	from IBP_DB_STATS.DBO.cdm_pickup_queue que
	inner join IBP_DB.DBO.cdm_creditdebit_memo_view cdm_view on cdm_view.cdm_id = que.cdm_id
	where last_check is null

-- open result set
OPEN cdm_mail;

-- try to get first record
FETCH NEXT FROM cdm_mail INTO @vTO, @vCC, @vSubject, @vBody, @EmailID;
-- loop through all records until we found the last one
WHILE (@@fetch_status <> -1) BEGIN
	IF (@@fetch_status <> -2)
	BEGIN TRY
		set @flaged = 0;

		if len(@vTO) > 0 or len(@vCC) > 0
		begin
			EXEC msdb.dbo.sp_send_dbmail 
				@profile_name = ''''CDM Notifier'''',
				@recipients = @vTO,  
				@copy_recipients = @vCC,
				@body = @vBody,
				@subject = @vSubject,
				@body_format = ''''HTML''''
			;
			set @flaged = 1
		end

		UPDATE IBP_DB_STATS.DBO.cdm_pickup_queue SET flaged = @flaged, last_check = getdate() WHERE ID = @EmailID;
	END TRY
	BEGIN CATCH  
		DEALLOCATE cdm_mail;

		DECLARE @ErrorMessage NVARCHAR(4000), @ErrorSeverity INT, @ErrorState INT;
  		SELECT  @ErrorMessage = ERROR_MESSAGE(), @ErrorSeverity = ERROR_SEVERITY(),  @ErrorState = ERROR_STATE();  
  		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState);
	END CATCH;  

	-- get next record and go on with the loop
	FETCH NEXT FROM cdm_mail INTO  @vTO, @vCC, @vSubject, @vBody, @EmailID;
END; --WHILE

-- finished. so close cursor and deallocate the space
DEALLOCATE cdm_mail;


'', 
		@database_name=N''master'', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N''Send CDM Emails'', 
		@enabled=1, 
		@freq_type=4, 
		@freq_interval=1, 
		@freq_subday_type=4, 
		@freq_subday_interval=1, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=@startDate, 
		@active_end_date=99991231, 
		@active_start_time=0, 
		@active_end_time=235959, 
		@schedule_uid=N''897d6d48-580b-4aac-93ca-b01ce84b598a''
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N''(local)''
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:
GO


', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Enable Implementer Users]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Enable Implementer Users', 
		@step_id=14, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=1, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'update ofm_office_master set ofm_use_emailer = 0 where ofm_use_emailer <> 0
GO

update IBP_DB.dbo.apu_application_user set disable_user = 0, apu_disable_logon = null, create_jobs = 1, gen_invoice = 1, gen_rtl_invoice = 1,
apu_disable_cust_edit = 0, apu_modify_schedule = 1, app_id = 6, apu_dashboard_ID = 0, apu_dashboard_nav = 1, default_all_dsh_id = 0, tmp_ID = 9 --, apu_allow_arch_rpt = 1
where apu_id in (1763, 2021, 2095, 934, 3221, 2518, 3522, 4749,2472,4641,4989,5304,5938,5510,6296,1972,4477,5302, 5955,6817,6423)  

declare @tmp_ID int = 9
insert into tmp_menu(tmp_ID, mnu_ID, create_date, create_by)
select @tmp_ID, mnu.mnu_id, getdate(), 2095 from mnu_menu as mnu
left join tmp_menu as tmp on tmp.mnu_ID = mnu.mnu_id and tmp_ID = @tmp_ID
where tmp.mnu_ID is null and mnu.disabled = 0 and mnu.mnu_id > 0


GO
--Enable partial match
update [IBP_DB].[dbo].[ofm_office_master] set [ofm_partial_match] = 1, last_mod_by = 5, last_mod_date = getdate() 

UPDATE prm_params SET param_value = ''ibpdev@installed.net'' WHERE param_name = ''ARTeamEmail''', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Set live Branches to use Sample Forms]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Set live Branches to use Sample Forms', 
		@step_id=15, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'update ofm_office_master
set ofm_proposal_report_name = DEFAULT where ofm_proposal_report_name like ''%.rpt'' and ofm_branch_go_live_date < GETDATE() 
update ofm_office_master
set ofm_invoice_report_name = DEFAULT where ofm_invoice_report_name like ''%.rpt'' and ofm_branch_go_live_date < GETDATE() 
update ofm_office_master
set ofm_workorder_report_name = DEFAULT where ofm_workorder_report_name like ''%.rpt'' and ofm_branch_go_live_date < GETDATE() 
update ofm_office_master 
set ofm_retail_invoice_report_name = DEFAULT where ofm_retail_invoice_report_name like ''%.rpt'' and ofm_branch_go_live_date < GETDATE() 
update ofm_office_master
set ofm_job_summary_invoice_report_name = DEFAULT where ofm_job_summary_invoice_report_name  like ''%.rpt'' and ofm_branch_go_live_date < GETDATE() 
/*
INSERT INTO prm_params 
(param_name, param_value, create_date, create_by) 
VALUES (''watermark'', ''Training Sample'', GETDATE(), 2095)
*/
INSERT INTO prm_params
(prm_id, created_ts, param_name, param_value, create_date, create_by)
VALUES (newid(), getdate(), ''watermark'', ''Training Sample'', GETDATE(), 2095)', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Grant Write access to DEV group]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Grant Write access to DEV group', 
		@step_id=16, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE [IBP_DB]

EXEC sp_droprolemember N''db_datareader'', N''IBP.COM\DeveloperGroupProductionRO''
EXEC sp_droprolemember N''db_denydatawriter'', N''IBP.COM\DeveloperGroupProductionRO''
EXEC sp_addrolemember N''db_owner'', N''IBP.COM\DeveloperGroupProductionRO''

GO

USE [IBP_DB_ARCHIVE]

EXEC sp_droprolemember N''db_datareader'', N''IBP.COM\DeveloperGroupProductionRO''
EXEC sp_droprolemember N''db_denydatawriter'', N''IBP.COM\DeveloperGroupProductionRO''
EXEC sp_addrolemember N''db_owner'', N''IBP.COM\DeveloperGroupProductionRO''
GO

USE [IBP_DB]
GO

/****** Object:  Schema [IBP.COM\sowen] & [ibp.com\mbrandon]     Script Date: 01/21/2015 09:14:39 ******/
IF  EXISTS (SELECT * FROM sys.schemas WHERE name = N''IBP.COM\sowen'')
DROP SCHEMA [IBP.COM\sowen]
GO
IF  EXISTS (SELECT * FROM sys.schemas WHERE name = N''IBP.COM\mbrandon'')
DROP SCHEMA [ibp.com\mbrandon] 
GO

USE [IBP_DB]
GO

/****** Object:  User [IBP.COM\sowen] & [ibp.com\mbrandon]     Script Date: 01/21/2015 09:13:15 ******/
IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N''IBP.COM\sowen'')
DROP USER [IBP.COM\sowen]
GO

IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N''IBP.COM\mbrandon'')
DROP USER [ibp.com\mbrandon] 
GO

USE [IBP_DB_ARCHIVE]
GO
/****** Object:  Schema [IBP.COM\sowen] & [ibp.com\mbrandon]    Script Date: 01/21/2015 09:15:05 ******/
IF  EXISTS (SELECT * FROM sys.schemas WHERE name = N''IBP.COM\sowen'')
DROP SCHEMA [IBP.COM\sowen]
GO
IF  EXISTS (SELECT * FROM sys.schemas WHERE name = N''IBP.COM\mbrandon'')
DROP SCHEMA [ibp.com\mbrandon] 
GO

USE [IBP_DB_ARCHIVE]
GO

/****** Object:  User [IBP.COM\sowen] & [ibp.com\mbrandon]    Script Date: 01/21/2015 09:13:52 ******/
IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N''IBP.COM\sowen'')
DROP USER [IBP.COM\sowen]
GO
IF  EXISTS (SELECT * FROM sys.database_principals WHERE name = N''IBP.COM\mbrandon'')
DROP USER [ibp.com\mbrandon] 
GO', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Run Dashboard]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Run Dashboard', 
		@step_id=17, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'EXECUTE msdb.dbo.sp_start_job @job_name = ''Dashboard Batch Processing''	
GO
', 
		@database_name=N'msdb', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Enable Replication]    Script Date: 5/15/2026 11:21:42 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Enable Replication', 
		@step_id=18, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=1, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'--', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'3AM', 
		@enabled=0, 
		@freq_type=1, 
		@freq_interval=0, 
		@freq_subday_type=0, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=20260525, 
		@active_end_date=99991231, 
		@active_start_time=30000, 
		@active_end_time=235959, 
		@schedule_uid=N'd2c0bf98-29cd-4439-b7e5-f1d8d148dddc'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

