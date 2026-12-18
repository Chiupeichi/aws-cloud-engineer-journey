# DynamoDB Backup and Restore Drill

## Objective

Demonstrate that PropertyLite data can be recovered to a separate table without modifying the production table. Terraform enables point-in-time recovery on `propertylite-properties-week12`.

## Recovery targets

- RPO: up to five minutes, subject to DynamoDB PITR behavior
- RTO exercise target: 30 minutes
- Restore destination: a new table; never overwrite the source table

## Drill procedure

1. Record the source table item count:

   ```bash
   aws dynamodb scan --table-name propertylite-properties-week12 --select COUNT --region us-east-1
   ```

2. Confirm continuous backups are enabled:

   ```bash
   aws dynamodb describe-continuous-backups --table-name propertylite-properties-week12 --region us-east-1
   ```

3. Choose a UTC recovery timestamp within the available recovery window and restore to a uniquely named table:

   ```bash
   aws dynamodb restore-table-to-point-in-time --source-table-name propertylite-properties-week12 --target-table-name propertylite-properties-week12-restore-drill --restore-date-time YYYY-MM-DDTHH:MM:SSZ --region us-east-1
   ```

4. Wait until the restored table becomes active:

   ```bash
   aws dynamodb wait table-exists --table-name propertylite-properties-week12-restore-drill --region us-east-1
   ```

5. Compare item counts and retrieve a known record:

   ```bash
   aws dynamodb scan --table-name propertylite-properties-week12-restore-drill --select COUNT --region us-east-1
   aws dynamodb get-item --table-name propertylite-properties-week12-restore-drill --key '{"L_ListingID":{"S":"R100234"}}' --region us-east-1
   ```

6. Record start time, finish time, source count, restored count, and any errors.

7. After evidence has been saved, delete only the drill table:

   ```bash
   aws dynamodb delete-table --table-name propertylite-properties-week12-restore-drill --region us-east-1
   ```

## Pass criteria

- PITR status is `ENABLED`.
- Restored table reaches `ACTIVE` within 30 minutes.
- Item count matches the selected recovery point.
- Known listing `R100234` is readable.
- Production traffic remains available during the drill.
