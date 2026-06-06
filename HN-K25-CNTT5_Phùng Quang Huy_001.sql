CREATE DATABASE shipperr;
USE shipperr;

CREATE TABLE Shippers (
    driver_id INT PRIMARY KEY,
    full_name VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20) UNIQUE,
    license_type VARCHAR(10),
    rating DECIMAL(3,2) DEFAULT 5.0
);

CREATE TABLE Vehicle_Details (
    vehicle_id INT PRIMARY KEY,
    driver_id INT,
    license_plate VARCHAR(20) UNIQUE,
    vehicle_type VARCHAR(50),
    max_payload INT CHECK (max_payload > 0),
    FOREIGN KEY (driver_id) REFERENCES Shippers(driver_id)
);

CREATE TABLE Shipments (
    shipment_id INT PRIMARY KEY,
    product_name VARCHAR(255),
    actual_weight DECIMAL(10,2) CHECK (actual_weight > 0),
    shipment_value DECIMAL(15,2),
    shipment_status VARCHAR(50)
);

CREATE TABLE Delivery_Orders (
    order_id INT PRIMARY KEY,
    shipment_id INT,
    driver_id INT,
    vehicle_id INT,
    assigned_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    shipping_fee DECIMAL(15,2),
    order_status VARCHAR(50),
    FOREIGN KEY (shipment_id) REFERENCES Shipments(shipment_id),
    FOREIGN KEY (driver_id) REFERENCES Shippers(driver_id),
    FOREIGN KEY (vehicle_id) REFERENCES Vehicle_Details(vehicle_id)
);

CREATE TABLE Delivery_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    current_location VARCHAR(255),
    log_time DATETIME,
    note VARCHAR(255),
    FOREIGN KEY (order_id) REFERENCES Delivery_Orders(order_id)
);

INSERT INTO Shippers (driver_id, full_name, phone_number, license_type, rating) VALUES
(1, 'Nguyen Van An', '0901234567', 'C', 4.8),
(2, 'Tran Thi Binh', '0912345678', 'A2', 5.0),
(3, 'Le Hoang Nam', '0983456789', 'FC', 4.2),
(4, 'Pham Minh Duc', '0354567890', 'B2', 4.9),
(5, 'Hoang Quoc Viet', '0775678901', 'C', 4.7);

INSERT INTO Vehicle_Details (vehicle_id, driver_id, license_plate, vehicle_type, max_payload) VALUES
(101, 1, '29C-123.45', 'Truck', 3500),
(102, 2, '59A-888.88', 'Motorbike', 500),
(103, 3, '15R-999.99', 'Container', 32000),
(104, 4, '30F-111.22', 'Truck', 1500),
(105, 5, '43C-444.55', 'Truck', 5000);

INSERT INTO Shipments (shipment_id, product_name, actual_weight, shipment_value, shipment_status) VALUES
(5001, 'Smart TV Samsung 55 inch', 25.5, 15000000, 'In Transit'),
(5002, 'Laptop Dell XPS', 2.0, 35000000, 'Delivered'),
(5003, 'Máy nén khí công nghiệp', 450.0, 120000000, 'In Transit'),
(5004, 'Thùng trái cây nhập khẩu', 115.0, 2500000, 'Returned'),
(5005, 'Máy giặt LG Inverter', 70.0, 9500000, 'In Transit');

INSERT INTO Delivery_Orders (order_id, shipment_id, driver_id, vehicle_id, assigned_time, shipping_fee, order_status) VALUES
(9001, 5001, 1, 101, '2024-05-20 08:00:00', 2000000, 'Processing'),
(9002, 5002, 2, 102, '2024-05-20 09:30:00', 3500000, 'Finished'),
(9003, 5003, 3, 103, '2024-05-20 10:15:00', 2500000, 'Processing'),
(9004, 5004, 5, 105, '2024-05-21 07:00:00', 1500000, 'Finished'),
(9005, 5005, 4, 104, '2024-05-21 08:45:00', 2500000, 'Pending');

INSERT INTO Delivery_Log (log_id, order_id, current_location, log_time, note) VALUES
(1, 9001, 'Kho tổng (Hà Nội)', '2024-05-20 08:15:00', 'Rời kho'),
(2, 9001, 'Trạm thu phí Phủ Lý', '2024-05-20 10:00:00', 'Đang giao'),
(3, 9002, 'Quận 1, TP.HCM', '2024-05-20 10:30:00', 'Đã đến điểm đích'),
(4, 9003, 'Cảng Hải Phòng', '2024-05-21 11:00:00', 'Rời kho'),
(5, 9004, 'Kho hoàn hàng (Đà Nẵng)', '2024-05-21 14:00:00', 'Đã nhập kho trả hàng');

SET SQL_SAFE_UPDATES = 0;
UPDATE Delivery_Orders o
JOIN Shipments s ON o.shipment_id = s.shipment_id
SET o.shipping_fee = o.shipping_fee * 1.1
WHERE o.order_status = 'Finished' AND s.actual_weight > 100;

DELETE FROM Delivery_Log 
WHERE log_time < '2024-05-21';

SELECT license_plate, vehicle_type, max_payload 
FROM Vehicle_Details 
WHERE max_payload > 5000 OR vehicle_type = 'Container';

SELECT full_name, phone_number 
FROM Shippers 
WHERE rating >= 4.5 AND rating <= 5.0 AND phone_number LIKE '090%';

SELECT * FROM Shipments 
ORDER BY shipment_value DESC 
LIMIT 2 OFFSET 2;

SELECT s.full_name, o.shipment_id, sh.product_name, o.shipping_fee, o.assigned_time
FROM Delivery_Orders o
JOIN Shippers s ON o.driver_id = s.driver_id
JOIN Shipments sh ON o.shipment_id = sh.shipment_id;

SELECT s.full_name, SUM(o.shipping_fee) AS total_fee
FROM Delivery_Orders o
JOIN Shippers s ON o.driver_id = s.driver_id
GROUP BY s.full_name
HAVING total_fee > 3000000;

SELECT * FROM Shippers 
ORDER BY rating DESC 
LIMIT 1;

CREATE INDEX idx_shipment_status_value
ON Shipments (shipment_status, shipment_value);

CREATE VIEW vw_driver_performance AS
SELECT s.full_name, COUNT(o.order_id) AS total_orders, SUM(o.shipping_fee) AS total_revenue
FROM Shippers s
LEFT JOIN Delivery_Orders o ON s.driver_id = o.driver_id AND o.order_status != 'Cancelled'
GROUP BY s.driver_id, s.full_name;

DELIMITER $$
CREATE TRIGGER trg_after_delivery_finish
AFTER UPDATE ON Delivery_Orders
FOR EACH ROW
BEGIN
    IF NEW.order_status = 'Finished' AND OLD.order_status != 'Finished' THEN
        INSERT INTO Delivery_Log (order_id, current_location, log_time, note)
        VALUES (NEW.order_id, 'Destination Point', NOW(), 'Delivery Completed Successfully');
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE TRIGGER trg_update_driver_rating
AFTER UPDATE ON Delivery_Orders
FOR EACH ROW
BEGIN
    IF NEW.order_status = 'Finished' AND OLD.order_status != 'Finished' THEN
        UPDATE Shippers
        SET rating = LEAST(5.0, rating + 0.1)
        WHERE driver_id = NEW.driver_id;
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_check_payload_status (
    IN p_order_id INT,
    OUT p_status VARCHAR(50)
)
BEGIN
    DECLARE v_weight DECIMAL(10,2);
    DECLARE v_max_payload INT;
    
    SELECT s.actual_weight, v.max_payload INTO v_weight, v_max_payload
    FROM Delivery_Orders o
    JOIN Shipments s ON o.shipment_id = s.shipment_id
    JOIN Vehicle_Details v ON o.vehicle_id = v.vehicle_id
    WHERE o.order_id = p_order_id;
    
    IF v_weight > v_max_payload THEN
        SET p_status = 'Overloaded';
    ELSEIF v_weight = v_max_payload THEN
        SET p_status = 'Fully Loaded';
    ELSE
        SET p_status = 'Safe';
    END IF;
END$$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_reassign_driver (
    IN p_order_id INT,
    IN p_new_driver_id INT,
    IN p_new_vehicle_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    START TRANSACTION;
    
    UPDATE Delivery_Orders
    SET driver_id = p_new_driver_id, vehicle_id = p_new_vehicle_id
    WHERE order_id = p_order_id;
    
    COMMIT;
END$$
DELIMITER ;
    


    

