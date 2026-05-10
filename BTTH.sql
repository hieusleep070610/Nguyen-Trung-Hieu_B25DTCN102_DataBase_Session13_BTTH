USE RikkeiClinicDB;

DELIMITER //

CREATE TRIGGER trg_ServicePayment
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE service_price DECIMAL(18,2);
    DECLARE wallet_balance DECIMAL(18,2);
    DECLARE wallet_status VARCHAR(20);
    
    SELECT price INTO service_price 
    FROM Services 
    WHERE service_id = NEW.service_id;

    SELECT balance, status INTO wallet_balance, wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;

-- Kiểm tra thẻ bị khóa (Inactive)
    IF wallet_status = 'Inactive' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Ví trả trước đang bị khóa';
    END IF;

-- Kiểm tra số dư 
    IF wallet_balance < service_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Số dư ví không đủ để thanh toán';
    END IF;
--  Gán giá thực tế vào dòng mới
    SET NEW.actual_price = service_price;
--   Cập nhật trừ tiền trong bảng Wallets
    UPDATE Wallets 
    SET balance = balance - service_price
    WHERE patient_id = NEW.patient_id;

END //

DELIMITER ;
-- Test case
INSERT INTO Service_Usages (patient_id, service_id) VALUES (1, 1);
INSERT INTO Service_Usages (patient_id, service_id) VALUES (3, 2);
SELECT * FROM service_usages;

INSERT INTO Service_Usages (patient_id, service_id) VALUES (2, 1);
-- Error Code: 1644. Thất bại: Số dư ví không đủ để thanh toán
SELECT patient_id, balance 
FROM Wallets
 WHERE patient_id = 2;