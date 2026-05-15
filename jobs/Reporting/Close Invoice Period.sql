/****** Object:  Job [Close Invoice Period]    Script Date: 5/15/2026 11:22:33 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [jobCORE Application Maintainance]    Script Date: 5/15/2026 11:22:33 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'jobCORE Application Maintainance' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'jobCORE Application Maintainance'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Close Invoice Period', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Set Invoice period to current month', 
		@category_name=N'jobCORE Application Maintainance', 
		@owner_login_name=N'sa', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Update Invoice Period Start]    Script Date: 5/15/2026 11:22:33 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Update Invoice Period Start', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'
declare @now as datetime, @then as varchar(10)

set @now = getdate()

select @then = cast(year(@now) as varchar(4)) + ''-'' + 
	case when month(@now) < 10 then ''0''	else ''''  
	end + cast(month(@now) as varchar(2)) + ''-01''
	
UPDATE prm_params SET param_value = @then, last_mod_date=getdate(),last_mod_by=1 WHERE param_name = ''InvoicePeriodStart''	', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Update Schedule]    Script Date: 5/15/2026 11:22:33 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Update Schedule', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'declare @nextRunDate as datetime, @nextRunINT as int

SELECT @nextRunDate = dbo.fn_dateBusinessDOM(2, dbo.cMonthID(dateadd(m,1,param_value))) from prm_params WHERE param_name = ''InvoicePeriodStart''

select @nextRunINT = cast(year(@nextRunDate) as varchar(4)) + 
	case when month(@nextRunDate) < 10 then ''0''	else ''''  
	end + cast(month(@nextRunDate) as varchar(2)) + 
	case when day(@nextRunDate) < 10 then ''0''	else ''''  
	end + cast(day(@nextRunDate) as varchar(2))


exec msdb.dbo.sp_update_jobschedule @job_name=N''Close Invoice Period'', 
        @name = N''CloseInvoice'',
		@enabled=1, 
		@freq_type=1, 
		@freq_interval=1, 
		@freq_subday_type=0, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=@nextRunINT, 
		@active_end_date=99991231, 
		@active_start_time=235958, 
		@active_end_time=235959		



', 
		@database_name=N'IBP_DB', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'CloseInvoice', 
		@enabled=1, 
		@freq_type=1, 
		@freq_interval=0, 
		@freq_subday_type=0, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=20260602, 
		@active_end_date=99991231, 
		@active_start_time=235958, 
		@active_end_time=235959, 
		@schedule_uid=N'95fe10df-0c05-4905-9c3a-22296de40167'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

