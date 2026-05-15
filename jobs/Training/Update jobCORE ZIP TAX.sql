/****** Object:  Job [Update jobCORE ZIP TAX]    Script Date: 5/15/2026 11:21:44 AM ******/
BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Object:  JobCategory [[Uncategorized (Local)]]    Script Date: 5/15/2026 11:21:44 AM ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Update jobCORE ZIP TAX', 
		@enabled=1, 
		@notify_level_eventlog=0, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Updates ibp_db.dbo.CCH_ZIP_TAX table with data from IBP_ZIPDATA_IMPORT.dbo.CCH_FLAT', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=N'IBP.COM\jwilson', @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Object:  Step [Check if Primary Replica]    Script Date: 5/15/2026 11:21:44 AM ******/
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
/****** Object:  Step [Update CCH_Tax_zip]    Script Date: 5/15/2026 11:21:44 AM ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Update CCH_Tax_zip', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=0, 
		@retry_interval=0, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'
if (select count(*) FROM IBP_ZIPDATA_IMPORT.dbo.CCH_FLAT) = 0
	RAISERROR(''CCH Flat file import is missing data!'',16,1)
go

delete from ibp_db.dbo.CCH_ZIP_TAX
where cch_manual_input = 0
go


WITH ToDelete AS (
    SELECT 
        CAST(ZIP AS INT) AS ZIP, 
        RTRIM(City) AS City, 
        RTRIM(County) AS County, 
        State
    FROM ibp_zipdata_import.dbo.CCH_FLAT F 
    JOIN ibp_db.dbo.CCH_ZIP_TAX jC 
        ON City = jC.cch_City 
        AND State = jC.cch_State 
        AND County = jC.cch_County 
        AND ZIP = jC.cch_ZIP
    WHERE ISNUMERIC(ZIP) = 1
)
DELETE FROM ibp_db.dbo.CCH_ZIP_TAX
WHERE CAST(cch_ZIP AS VARCHAR(5)) + ''_'' + cch_City + ''_'' + cch_County + ''_'' + cch_State 
      IN (SELECT CAST(ZIP AS VARCHAR(5)) + ''_'' + City + ''_'' + County + ''_'' + State FROM ToDelete);

go

insert into ibp_db.dbo.CCH_ZIP_TAX (cch_ZIP, cch_City, cch_County, cch_State, cch_CntyDef, cch_Default, cch_ComboStax, cch_ComboUTax, cch_EffDate)

SELECT    cast(ZIP as int) Zip, trim(City) City, trim(County) County , State, REPLACE(REPLACE(CntyDef,''Y'',''1''),'' '',''0'') CntyDef, REPLACE(REPLACE([Default],''Y'',''1''),'''' ,''0'') [Def], ComboStax, ComboUTax, EffDate
FROM         IBP_ZIPDATA_IMPORT.dbo.CCH_FLAT
WHERE     (isnumeric(ZIP) = 1)', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Update jobCORE ZIP/Tax v2', 
		@enabled=1, 
		@freq_type=16, 
		@freq_interval=6, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20250219, 
		@active_end_date=99991231, 
		@active_start_time=233000, 
		@active_end_time=235959, 
		@schedule_uid=N'755fa16b-3f85-4c1b-b5e4-24fb500f71ba'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:

