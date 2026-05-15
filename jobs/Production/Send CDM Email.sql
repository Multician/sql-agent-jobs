/****** Object:  Job [Send CDM Email]    Script Date: 5/15/2026 11:23:22 AM ******/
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
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Send CDM Email', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Sends CDM notifications that are created either by web interface or mobile app.', 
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
THROW 50000, ''This is not the primary replica.'', 1;', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check / Send Mail]    Script Date: 5/15/2026 11:23:22 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Check / Send Mail', 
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

exec msdb.dbo.sysmail_delete_log_sp @logged_before = @6Week, @event_type = ''success''
exec msdb.dbo.sysmail_delete_mailitems_sp @sent_before = @6Week, @sent_status = ''sent''
exec msdb.dbo.sysmail_delete_log_sp @logged_before = @6month, @event_type = ''information''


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
	select	CASE WHEN que.cdm_apr_status = 5 THEN
				apu.email
			ELSE
				coalesce(ibp_db.dbo.udf_cdm_get_approver_email_to(cdm_view.cdm_id, que.create_by, que.cdm_lvl_id), '''')
			END AS vTO,
			CASE WHEN que.cdm_apr_status = 5 THEN
				null
			ELSE
				coalesce(ibp_db.dbo.udf_cdm_get_approver_cc_to(cdm_view.cdm_id, que.create_by, que.cdm_lvl_id), '''')
			END AS vCC,
			CASE WHEN que.cdm_apr_status = 5 THEN
			''Rejected Memo''			
			ELSE
			''You have a memo ready for review'' 
			END
			as vSubject,
			CASE WHEN que.cdm_apr_status = 5 THEN
			''Rejected Memo: (CDM ID = '' + convert(varchar(10), cdm_view.cdm_id) + ''):<br>''			
			ELSE
			''Please review and approve / reject the following memo (CDM ID = '' + convert(varchar(10), cdm_view.cdm_id) + ''):<br>''
			END +
			''<br>'' +
			''Branch: '' + cdm_view.ofm_name + ''<br>'' +
			''Invoice: '' + convert(varchar(20), cdm_view.ari_id) + ''<br>'' +
			''Invoice Amount: $'' + convert(varchar(20), cdm_view.ari_amount) + ''<br>'' +
			''Invoice Balance: $'' + convert(varchar(20), convert(money, cdm_view.balance)) + ''<br>'' +
			''Customer Name: '' + cdm_view.csm_name + ''<br>'' +
			''Customer Code: '' + cdm_view.csm_code + ''<br>'' +
			''<br>'' +
			''Post Date: '' + convert(varchar(20), cdm_view.cdm_post_date) + ''<br>'' +
			''Request Type: '' + cdm_view.cdm_type_desc + ''<br>'' +
			''CDM Amount: $'' + convert(varchar(20), cdm_view.cdm_amount) + ''<br>'' +
			''Adjusted Invoice Balance: $'' + convert(varchar(20), convert(money, cdm_view.pendingBalance)) + ''<br>'' +
			''Reason for Adjustment: '' + cdm_view.cdm_notes + ''<br>'' +
			''Trans Type: '' + cdm_view.art_type + ''<br>'' +
			''Sub Trans Type: '' + coalesce(cdm_view.ast_type, ''Nothing Selected'') + ''<br>'' +
			+ ''<br>'' +
			CASE WHEN @@servername = ''VSVRJCPSQL1W901'' THEN
			''<a href="http://alpha.installed.net/jobCORE">http://alpha.installed.net/jobCORE</a>'' + ''<br>''
			ELSE
			''<a href="http://uat.installed.net/jobCORE">http://uat.installed.net/jobCORE</a>'' + ''<br>''
			END +
			+ ''<br>'' +
			coalesce(replace(replace(ibp_db.dbo.udf_cdm_get_approvals(cdm_view.cdm_id), ''&lt;'', ''<''), ''&gt;'', ''>''), '''') as vBody,
			que.ID as EmailID
	from IBP_DB_STATS.DBO.cdm_pickup_queue que
	inner join IBP_DB.DBO.cdm_creditdebit_memo_view cdm_view on cdm_view.cdm_id = que.cdm_id
	left join IBP_DB.DBO.apu_application_user apu on cdm_view.cdm_submitted_by = apu.apu_id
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
				@profile_name = ''CDM Notifier'',
				@recipients = @vTO,  
				@copy_recipients = @vCC,
				@body = @vBody,
				@subject = @vSubject,
				@body_format = ''HTML''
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


', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Send CDM Emails', 
		@enabled=1, 
		@freq_type=4, 
		@freq_interval=1, 
		@freq_subday_type=4, 
		@freq_subday_interval=15, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=0, 
		@active_start_date=20220317, 
		@active_end_date=99991231, 
		@active_start_time=55700, 
		@active_end_time=235959, 
		@schedule_uid=N'897d6d48-580b-4aac-93ca-b01ce84b598a'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

