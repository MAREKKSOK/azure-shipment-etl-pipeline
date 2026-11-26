CREATE TABLE dbo.shipments_staging (
    shipment_sk NVARCHAR(100),
    shipment_id NVARCHAR(100),
    order_id NVARCHAR(100),
    warehouse_id NVARCHAR(100),
    weight_kg NVARCHAR(100),
    status NVARCHAR(100),
    updated_at NVARCHAR(100));

CREATE TABLE dbo.shipments_rejected (
    shipment_sk NVARCHAR(100),
    shipment_id NVARCHAR(100),
    order_id NVARCHAR(100),
    warehouse_id NVARCHAR(100),
    weight_kg NVARCHAR(100),
    status NVARCHAR(100),
    updated_at NVARCHAR(100),
    rejected_reason NVARCHAR(100));

    CREATE TABLE dbo.shipments_target (
    shipment_sk INT NOT NULL CHECK(shipment_sk>0),
    shipment_id INT PRIMARY KEY CHECK(shipment_id>0),
    order_id INT NOT NULL CHECK(order_id>0),
    warehouse_id INT NOT NULL CHECK(warehouse_id>0),
    weight_kg DECIMAL(12,2) NOT NULL CHECK(weight_kg>0),
    status NVARCHAR(100) NOT NULL CHECK (status IN ('CREATED','SHIPPED','DELIVERED')),
    updated_at DATETIME2 NOT NULL);
