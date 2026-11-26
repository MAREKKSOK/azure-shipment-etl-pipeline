# Azure Shipment Data Pipeline

## Project Overview

An end-to-end ETL pipeline for processing shipment data using Azure Data Factory, Azure Data Lake Storage Gen2 and Azure SQL Database.

The project focuses on data quality, deduplication, idempotent processing, incremental upserts and transactional error handling.

## Technology Stack

- Azure Data Factory
- Azure Data Lake Storage Gen2
- Azure SQL Database
- T-SQL
- Managed Identity
- Git and GitHub

## Pipeline Architecture

`CSV → ADLS Gen2 → ADF → SQL Staging → Stored Procedure → Target / Rejected`

### Pipeline Activities

1. **Get Metadata** – retrieve source files.
2. **Filter** – select CSV files.
3. **Script** – truncate the staging table.
4. **ForEach + Copy Data** – load source records.
5. **Stored Procedure** – validate, transform and load data.

## Key Features

- Dynamic file processing
- Data type conversion using TRY_CAST
- Data quality validation
- Rejected records with rejection reasons
- Idempotent rejected record loading using EXCEPT
- Deduplication using ROW_NUMBER
- Incremental upserts using MERGE
- Protection against overwriting newer records
- Transaction management using COMMIT and ROLLBACK
- Error handling using TRY/CATCH and THROW

## Test Results

| Table | Initial run | Rerun | Rollback test |
|---|---:|---:|---:|
| Staging | 45 | 45 | 47 |
| Rejected | 11 | 11 | 11 |
| Target | 26 | 26 | 26 |

The sequential rerun did not increase the number of records in the target or rejected tables.

The rollback test confirmed that newly inserted target and rejected records were not persisted after a simulated failure.

## Repository Structure

- `adf/` – Azure Data Factory configuration
- `sql/` – table definitions, stored procedure and rollback test
- `data/` – three sample CSV files containing valid and intentionally invalid records

## Design Decisions

- Preserve raw source values in staging and rejected tables.
- Select the latest valid record for each shipment.
- Prevent older records from overwriting newer target records.
- Process target and rejected records within a single SQL transaction.

The pipeline reloads the source files into staging on each execution and applies incremental upserts to the target table. Source-level incremental ingestion is outside the scope of this project.

## Project Status

Completed and successfully executed in Azure.
