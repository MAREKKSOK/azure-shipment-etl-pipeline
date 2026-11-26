CREATE OR ALTER PROCEDURE dbo.usp_process_shipments_rollback_test
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DROP TABLE IF EXISTS #DANE;

        SELECT
            shipment_sk, shipment_id, order_id,
            warehouse_id, weight_kg, status, updated_at,
            CASE
                WHEN (TRY_CAST(shipment_sk AS INT) <= 0 OR TRY_CAST(shipment_sk AS INT) IS NULL OR TRIM(shipment_sk) = '') THEN 'WRONG_SHIPMENT_SK'
                WHEN (TRY_CAST(shipment_id AS INT) <= 0 OR TRY_CAST(shipment_id AS INT) IS NULL OR TRIM(shipment_id) = '') THEN 'WRONG_SHIPMENT_ID'
                WHEN (TRY_CAST(order_id AS INT) <= 0 OR TRY_CAST(order_id AS INT) IS NULL OR TRIM(order_id) = '') THEN 'WRONG_ORDER_ID'
                WHEN (TRY_CAST(warehouse_id AS INT) <= 0 OR TRY_CAST(warehouse_id AS INT) IS NULL OR TRIM(warehouse_id) = '') THEN 'WRONG_WAREHOUSE_ID'
                WHEN (TRY_CAST(weight_kg AS DECIMAL(12,2)) <= 0 OR TRY_CAST(weight_kg AS DECIMAL(12,2)) IS NULL OR TRIM(weight_kg) = '') THEN 'WRONG_WEIGHT'
                WHEN status IS NULL OR UPPER(TRIM(status)) NOT IN ('CREATED','SHIPPED','DELIVERED') THEN 'WRONG_STATUS'
                WHEN (TRY_CAST(updated_at AS DATETIME2) IS NULL OR TRIM(updated_at) = '') THEN 'WRONG_UPDATED_AT'
                ELSE NULL
            END AS rejected_reason
        INTO #DANE
        FROM dbo.shipments_staging;

        INSERT INTO dbo.shipments_rejected
            (shipment_sk, shipment_id, order_id,
             warehouse_id, weight_kg, status,
             updated_at, rejected_reason)

        SELECT shipment_sk, shipment_id, order_id,
               warehouse_id, weight_kg, status,
               updated_at, rejected_reason
        FROM #DANE
        WHERE rejected_reason IS NOT NULL

        EXCEPT

        SELECT shipment_sk, shipment_id, order_id,
               warehouse_id, weight_kg, status,
               updated_at, rejected_reason
        FROM dbo.shipments_rejected;

        WITH CTE AS (
            SELECT
                TRY_CAST(TRIM(shipment_sk) AS INT) AS shipment_sk,
                TRY_CAST(TRIM(shipment_id) AS INT) AS shipment_id,
                TRY_CAST(TRIM(order_id) AS INT) AS order_id,
                TRY_CAST(TRIM(warehouse_id) AS INT) AS warehouse_id,
                TRY_CAST(TRIM(weight_kg) AS DECIMAL(12,2)) AS weight_kg,
                UPPER(TRIM(status)) AS status,
                TRY_CAST(TRIM(updated_at) AS DATETIME2) AS updated_at
            FROM #DANE
            WHERE rejected_reason IS NULL
        ),
        CTE2 AS (
            SELECT
                shipment_sk, shipment_id, order_id,
                warehouse_id, weight_kg, status, updated_at,
                ROW_NUMBER() OVER (
                    PARTITION BY shipment_id
                    ORDER BY updated_at DESC, shipment_sk DESC
                ) AS RN
            FROM CTE
        )

        MERGE dbo.shipments_target AS t
        USING (SELECT * FROM CTE2 WHERE RN = 1) AS s
        ON t.shipment_id = s.shipment_id

        WHEN MATCHED AND (
            s.updated_at > t.updated_at
            OR (
                s.updated_at = t.updated_at
                AND s.shipment_sk > t.shipment_sk
            )
        ) THEN
            UPDATE SET
                t.shipment_sk = s.shipment_sk,
                t.order_id = s.order_id,
                t.warehouse_id = s.warehouse_id,
                t.weight_kg = s.weight_kg,
                t.status = s.status,
                t.updated_at = s.updated_at

        WHEN NOT MATCHED THEN
            INSERT (
                shipment_sk, shipment_id, order_id,
                warehouse_id, weight_kg, status, updated_at
            )
            VALUES (
                s.shipment_sk, s.shipment_id, s.order_id,
                s.warehouse_id, s.weight_kg, s.status, s.updated_at
            );

        THROW 50001, 'Pipeline failure simulation', 1;

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;
GO

INSERT INTO dbo.shipments_staging
    (shipment_sk, shipment_id, order_id,
     warehouse_id, weight_kg, status, updated_at)
VALUES
    ('9001','9001','901','101','5.50','CREATED','2026-11-24 10:00:00'),
    ('9002','9002','902','101','-5.50','CREATED','2026-11-24 10:00:00');

BEGIN TRY
    EXEC dbo.usp_process_shipments_rollback_test;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50001
        THROW;

    SELECT ERROR_MESSAGE() AS error_message;
END CATCH;

SELECT COUNT(*) AS staging_count FROM dbo.shipments_staging;
SELECT COUNT(*) AS rejected_count FROM dbo.shipments_rejected;
SELECT COUNT(*) AS target_count FROM dbo.shipments_target;

DELETE FROM dbo.shipments_staging
WHERE shipment_sk IN ('9001', '9002');

DROP PROCEDURE dbo.usp_process_shipments_rollback_test;
