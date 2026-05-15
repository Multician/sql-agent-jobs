/****** Object:  Job [Disable jobCORE Users Disabled in AD]    Script Date: 5/15/2026 11:13:20 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:13:20 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Disable jobCORE Users Disabled in AD', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Pull the list of AD users into [IBP_DB]. [dbo].[ADData]', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'IBP.COM\jwilson', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check if Primary Replica]    Script Date: 5/15/2026 11:13:20 AM ******/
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
  THROW 50000, ''This is not the primary replica.'', 1;
', 
		@database_name=N'IBP_DB', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Populate AD Table]    Script Date: 5/15/2026 11:13:20 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Populate AD Table', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=4, 
		@on_success_step_id=3, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'USE IBP_DB
GO

truncate table ADData
go

DECLARE @Query      VARCHAR (2000)
DECLARE @Filter     VARCHAR(200)
DECLARE @Rowcount   INT

select @Filter =''''



WHILE ISNULL(@rowcount,901)  = 901 
begin
	set @Query = ''
			SELECT top 901 sAMAccountName, mail, userAccountControl, employeeid, cn, usnCreated FROM OPENQUERY(ADSI,
			''''SELECT mail, userAccountControl, cn, employeeid, sAMAccountName, usnCreated
			FROM ''''''''LDAP://dc=ibp,dc=com''''''''
			WHERE objectClass  = ''''''''user'''''''' and objectCategory = ''''''''person'''''''''' + @Filter + ''
			ORDER BY usnCreated'''')''
			INSERT INTO ADData EXEC (@Query) 
			SELECT @Rowcount = @@ROWCOUNT
			SELECT @Filter = ''and usnCreated > ''+ LTRIM(STR((SELECT MAX(usnCreated) FROM ADData)))
end 

select * from ADData', 
		@database_name=N'IBP_DB', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Disable jobCORE users Disabled in AD]    Script Date: 5/15/2026 11:13:20 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Disable jobCORE users Disabled in AD', 
		@step_id=3, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'UPDATE apu
	set apu.disable_user = 1, apu.apu_AD_username = ''''
FROM dbo.apu_application_user as apu
join dbo.ADData as ad on ad.sAMAccountName = SUBSTRING(apu.apu_AD_username, CHARINDEX(''\'', apu.apu_AD_username) + 1, LEN(apu.apu_AD_username))
where apu.disable_user = 0 and ad.userAccountControl = 514
', 
		@database_name=N'ibp_db', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Daily at 5pm', 
		@enabled=1, 
		@freq_type=4, 
		@freq_interval=1, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=20230515, 
		@active_end_date=99991231, 
		@active_start_time=174500, 
		@active_end_time=235959, 
		@schedule_uid=N'c5541653-7c10-43f6-a075-fcd89ab3aeff'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

