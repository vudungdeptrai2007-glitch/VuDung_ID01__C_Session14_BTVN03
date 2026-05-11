
-- Bối cảnh:
-- Phòng khám muốn theo dõi lịch sử thay đổi giá thuốc.
-- Mỗi lần giá thuốc thay đổi thì hệ thống phải tự động:
-- 1. Kiểm tra giá mới có hợp lệ không
-- 2. Tính chênh lệch giá
-- 3. Ghi log vào bảng Price_Changes_Log
-- Các trường hợp:
-- NEW.price > OLD.price  -> TĂNG GIÁ
-- NEW.price < OLD.price  -> GIẢM GIÁ
-- NEW.price = OLD.price  -> Không ghi log
-- Ngoài ra:
-- Nếu giá mới <= 0
-- thì phải chặn UPDATE ngay lập tức.



-- Bảng dùng để lưu lịch sử thay đổi giá thuốc

CREATE TABLE Price_Changes_Log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    medicine_id INT,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    change_type VARCHAR(20),
    price_difference DECIMAL(10,2),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP

);

-- OLD.price
-- Là giá cũ đang có trong database.
-- NEW.price
-- Là giá mới nhân viên vừa nhập.
-- Trigger sẽ chạy BEFORE UPDATE
-- để kiểm tra giá mới trước khi lưu.
-- Nếu giá mới <= 0
-- -> báo lỗi và chặn cập nhật.
-- Nếu giá thay đổi:
-- -> hệ thống tự ghi log.
-- Nếu giá không đổi:
-- -> không ghi log rác.


DROP TRIGGER IF EXISTS LogMedicinePriceChanges;


DELIMITER //


CREATE TRIGGER LogMedicinePriceChanges
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN


    IF NEW.price <= 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loi: Gia thuoc moi khong hop le';

    END IF;


    IF NEW.price <> OLD.price THEN

        IF NEW.price > OLD.price THEN

            INSERT INTO Price_Changes_Log
            (
                medicine_id,
                old_price,
                new_price,
                change_type,
                price_difference
            )
            VALUES
            (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'TANG GIA',
                NEW.price - OLD.price
            );

        END IF;

        IF NEW.price < OLD.price THEN

            INSERT INTO Price_Changes_Log
            (
                medicine_id,
                old_price,
                new_price,
                change_type,
                price_difference
            )
            VALUES
            (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'GIAM GIA',
                OLD.price - NEW.price
            );

        END IF;

    END IF;

END //


DELIMITER ;



-- 1. TĂNG GIÁ HỢP LỆ


UPDATE Medicines
SET price = 120000
WHERE medicine_id = 1;


-- 2. GIẢM GIÁ HỢP LỆ


UPDATE Medicines
SET price = 90000
WHERE medicine_id = 1;


-- 3. CẬP NHẬT TỒN KHO


UPDATE Medicines
SET stock_quantity = 200
WHERE medicine_id = 1;

-- Kết quả:
-- Không sinh log
-- Vì giá không thay đổi

-- 4. NHẬP GIÁ ÂM

UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1;

-- Kết quả:
-- Hệ thống chặn UPDATE
-- Thông báo:
-- Loi: Gia thuoc moi khong hop le



-- =========================================================
-- XEM DỮ LIỆU LOG
-- =========================================================

SELECT * FROM Price_Changes_Log;