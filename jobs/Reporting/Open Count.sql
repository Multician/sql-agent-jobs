/****** Object:  Job [Open Count]    Script Date: 5/15/2026 11:22:34 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:22:34 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Open Count', 
		@enabled=0, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Runs an hour after Close & Post Inventory Count job to resolve the issue with caching data on the Inventory Count results web page.', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'sa', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Open Counts]    Script Date: 5/15/2026 11:22:34 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Open Counts', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'UPDATE ofm_office_master SET ofm_inc_isClosed = 0, last_mod_by = 1 where ofm_inc_isClosed <> 0 and ( ofm_close_date is null or  ofm_close_date > dateadd(month, datediff(month, -1, getdate()) - 1, -1))
', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Set Next Run Date]    Script Date: 5/15/2026 11:22:34 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Set Next Run Date', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'declare @next_run_date as datetime, @tmp_run as datetime, @next_run_int as int

select @tmp_run = dbo.fn_dateBusinessDOM(2, dbo.cMonthID(dateadd(m, 1, getdate()))) 

select @next_run_date = DATEADD(day, 1, @tmp_run)

select @next_run_int = cast(year(@next_run_date) as varchar(4)) + case when month(@next_run_date) < 10 then ''0'' else '''' end + cast(month(@next_run_date) as varchar(2)) + case when day(@next_run_date) < 10 then ''0'' else '''' end + cast(day(@next_run_date) as varchar(2))

exec msdb.dbo.sp_update_jobschedule
	@job_name = N''Open Count'',
	@name = N''Open Count'',
	@freq_type =  1,
	@freq_interval = 1,
	@freq_subday_type = 0,
	@freq_subday_interval = 0,
	@freq_relative_interval = 0,
	@freq_recurrence_factor = 1, 
	@active_start_date = @next_run_int,
	@active_end_date = 99991231,
	@active_start_time = 10000,
	@active_end_time = 23000


', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Open Count', 
		@enabled=0, 
		@freq_type=1, 
		@freq_interval=0, 
		@freq_subday_type=0, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=20200603, 
		@active_end_date=99991231, 
		@active_start_time=10000, 
		@active_end_time=23000, 
		@schedule_uid=N'507f5618-2e77-4d83-a1e6-a9de81d989f3'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

