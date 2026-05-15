/****** Object:  Job [Send MA Emails]    Script Date: 5/15/2026 11:23:22 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:23:22 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Send MA Emails', 
		@enabled=0, 
		@notify_level_eventlog=2, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Execute package: Send MA Emails', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'sa', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check if Primary Replica]    Script Date: 5/15/2026 11:23:22 AM ******/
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
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Send MA Emails]    Script Date: 5/15/2026 11:23:22 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Send MA Emails', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'set nocount on 

--Submit cleanup request
declare @6month date = dateadd(MONTH, -6, Getdate())
declare @6Week date = dateadd(WEEK, -6, Getdate())

exec msdb.dbo.sysmail_delete_log_sp @logged_before =@6Week,  @event_type =''success''
exec msdb.dbo.sysmail_delete_mailitems_sp @sent_before =@6Week,  @sent_status =''sent''
exec msdb.dbo.sysmail_delete_log_sp @logged_before =@6month,  @event_type =''information''


-- declare local vars we need in the script
DECLARE 
	@vTO varchar(max),
	@vCC varchar(max),
	@vSubject  varchar(max),
	@vBody varchar(max),
	@EmailID integer
	;

-- declare cursor to get a result set w
DECLARE c_mail CURSOR LOCAL FAST_FORWARD READ_ONLY FOR
	SELECT vTO, vCC, vSubject, vBody, EmailID FROM IBP_ISSUES.DBO.EmailLog WHERE SentTime IS NULL;

-- open result set
OPEN c_mail;

-- try to get first record
FETCH NEXT FROM c_mail INTO @vTO, @vCC, @vSubject, @vBody, @EmailID;
-- loop through all records until we found the last one
WHILE (@@fetch_status <> -1) BEGIN
	IF (@@fetch_status <> -2)
	BEGIN TRY
		EXEC msdb.dbo.sp_send_dbmail 
			@from_address =''help@installed.net'',
			@recipients = @vTO,  
			@copy_recipients = @vCC,
			@body = @vBody,
			@subject = @vSubject,
			@body_format = ''HTML''
		;
			
		UPDATE IBP_ISSUES.DBO.EmailLog SET SentTime = getdate() WHERE EmailID = @EmailID;		
	END TRY
	BEGIN CATCH  
		DEALLOCATE c_mail;

		DECLARE @ErrorMessage NVARCHAR(4000), @ErrorSeverity INT, @ErrorState INT;
  		SELECT  @ErrorMessage = ERROR_MESSAGE(), @ErrorSeverity = ERROR_SEVERITY(),  @ErrorState = ERROR_STATE();  
  		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState);  
	END CATCH;  

	-- get next record and go on with the loop
	FETCH NEXT FROM c_mail INTO  @vTO, @vCC, @vSubject, @vBody, @EmailID;
END; --WHILE

-- finished. so close cursor and deallocate the space
DEALLOCATE c_mail;


', 
		@database_name=N'IBP_ISSUES', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Send MA Emails', 
		@enabled=1, 
		@freq_type=4, 
		@freq_interval=1, 
		@freq_subday_type=4, 
		@freq_subday_interval=60, 
		@freq_relative_interval=1, 
		@freq_recurrence_factor=0, 
		@active_start_date=20040422, 
		@active_end_date=99991231, 
		@active_start_time=0, 
		@active_end_time=235959, 
		@schedule_uid=N'97db7b4c-5a68-4f02-99e6-4081230495c8'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

