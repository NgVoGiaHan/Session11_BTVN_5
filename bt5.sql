/* 
PHAN PHAN TICH:
- Tham so vao: p_patient_id, p_target_dept_id
- Tham so ra: p_new_bed_id, p_status_msg
- Giai phap: Tach rieng logic tim giuong ra mot procedure phu FindAvailableBed de de quan ly. 
  Procedure chinh TransferPatient se goi procedure phu nay, sau do check cac dieu kien:
  benh nhan da xuat vien chua, khoa moi co ton tai khong, khoa moi con giuong khong.
*/

-- 1. Procedure phu: Tim giuong con trong
DROP PROCEDURE IF EXISTS FindAvailableBed;
DELIMITER $$
CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT Bed_ID INTO p_bed_id
    FROM Beds
    WHERE Dept_ID = p_dept_id AND Status = 'Available'
    LIMIT 1;
END $$
DELIMITER ;

-- 2. Procedure chinh: Dieu phoi chuyen khoa
DROP PROCEDURE IF EXISTS TransferPatient;
DELIMITER $$
CREATE PROCEDURE TransferPatient(
    IN p_patient_id INT,
    IN p_target_dept_id INT,
    OUT p_new_bed_id INT,
    OUT p_status_msg VARCHAR(255)
)
BEGIN
    DECLARE v_current_status VARCHAR(50);
    DECLARE v_found_bed_id INT;
    DECLARE v_dept_name VARCHAR(100);

    -- Kiem tra trang thai benh nhan
    SELECT Status INTO v_current_status FROM Patients WHERE Patient_ID = p_patient_id;
    
    IF v_current_status = 'Completed' THEN
        SET p_new_bed_id = NULL;
        SET p_status_msg = 'Loi: Benh nhan da xuat vien.';
    ELSE
        -- Kiem tra khoa moi
        SELECT Dept_Name INTO v_dept_name FROM Departments WHERE Dept_ID = p_target_dept_id;
        
        IF v_dept_name IS NULL THEN
            SET p_status_msg = 'Loi: Ma khoa khong ton tai.';
        ELSE
            -- Goi procedure phu tim giuong
            CALL FindAvailableBed(p_target_dept_id, v_found_bed_id);

            IF v_found_bed_id IS NULL THEN
                SET p_new_bed_id = NULL;
                SET p_status_msg = CONCAT('Tu choi: Khoa ', v_dept_name, ' da het giuong.');
            ELSE
                -- Thuc hien cap nhat
                UPDATE Beds SET Status = 'Available' 
                WHERE Bed_ID = (SELECT Bed_ID FROM Patients WHERE Patient_ID = p_patient_id);
                
                UPDATE Beds SET Status = 'Occupied' WHERE Bed_ID = v_found_bed_id;
                
                UPDATE Patients 
                SET Dept_ID = p_target_dept_id, Bed_ID = v_found_bed_id 
                WHERE Patient_ID = p_patient_id;

                SET p_new_bed_id = v_found_bed_id;
                SET p_status_msg = 'Chuyen khoa thanh cong.';
            END IF;
        END IF;
    END IF;
END $$
DELIMITER ;

-- KIEM THU
SET @out_bed = 0;
SET @out_msg = '';

-- Case 1: Thanh cong
CALL TransferPatient(1, 2, @out_bed, @out_msg);
SELECT @out_bed, @out_msg;

-- Case 2: Het giuong
CALL TransferPatient(2, 3, @out_bed, @out_msg);
SELECT @out_bed, @out_msg;

-- Case 3: Da xuat vien
CALL TransferPatient(5, 2, @out_bed, @out_msg);
SELECT @out_bed, @out_msg;

-- Case 4: Sai ma khoa
CALL TransferPatient(1, 888, @out_bed, @out_msg);
SELECT @out_bed, @out_msg;