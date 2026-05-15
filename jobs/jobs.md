# Job: Automated Database Restore

### Overview
Restores ibp_db datbase from last production full backup

### Environments
| Environment | Server Name        | Exists | Enabled | Notes                  |
|-------------|-------------------|--------|---------|------------------------|
| Development   | dev-listener          | No    | N/A    | Uses Wash job for HA Cluster   |
| Staging       | stage-listener          | No    | N/A     | Uses Wash job for HA Cluster     |
| Training      | train-listener         | Yes    | Yes     | Runs Only when Requested by the implementors    |
| Reporting     | report-listener         | Yes    | Yes     | Runs Daily    |
| Production    | jc-listener         | No    | N/A     | N/A    |

### Schedule
- Frequency: Daily on Reporting/only by request on Training
- Time: 00:45 - on reporting
- Time Zone: EST

### Dependencies
- Access to backup files
- PowerShell

### Owner
- sa (or service account)

### Notes

# Job: Batch Unarchive

### Overview
Legacy job to pull requested jobs out of the archive database ibp_db_archive

### Environments
| Environment | Server Name        | Exists | Enabled | Notes                  |
|-------------|-------------------|--------|---------|------------------------|
| Development   | dev-listener          | No    | N/A    |    |
| Staging       | stage-listener          | Yes    | No     |      |
| Training      | train-listener         | Yes    | No     |     |
| Reporting     | report-listener         | Yes    | No     |     |
| Production    | jc-listener         | Yes    | No     |     |

### Schedule
- N/A

### Dependencies

### Owner
- sa (or service account)

### Notes

# Job: Close & Post Inventory Count

### Overview
Automatcially closes and post branch inventory counts

### Environments
| Environment | Server Name        | Exists | Enabled | Notes                  |
|-------------|-------------------|--------|---------|------------------------|
| Development   | dev-listener          | Yes    | No    |    |
| Staging       | stage-listener          | Yes    | No     |      |
| Training      | train-listener         | Yes    | No     |     |
| Reporting     | report-listener         | Yes    | No     |     |
| Production    | jc-listener         | Yes    | No     |     |

### Schedule
- Business  Day 2 @ 21:45

### Dependencies
- PowerShell

### Owner
- sa (or service account)

### Notes

