CREATE DATABASE HospitalDB;
USE HospitalDB;

CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100)
);

CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT,
    status VARCHAR(20),
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id)
);

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    patient_name VARCHAR(100),
    dept_id INT,
    bed_id INT,
    status VARCHAR(20),
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (bed_id) REFERENCES Beds(bed_id)
);

INSERT INTO Departments VALUES
(1, 'Emergency'),
(2, 'Cardiology'),
(3, 'Neurology'),
(5, 'ICU');

INSERT INTO Beds VALUES
(101, 1, 'Occupied'),
(102, 1, 'Available'),
(201, 2, 'Available'),
(202, 2, 'Available'),
(301, 3, 'Available'),
(501, 5, 'Occupied');

INSERT INTO Patients VALUES
(1, 'John', 1, 101, 'Active'),
(2, 'David', 1, 102, 'Active'),
(8, 'Mike', 3, 301, 'Completed');

DELIMITER //
CREATE PROCEDURE sp_FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
    AND status = 'Available'
    LIMIT 1
    FOR UPDATE;
END //
DELIMITER ;

DELIMITER //

CREATE PROCEDURE sp_TransferPatient(
    IN p_patient_id INT,
    IN p_target_dept_id INT
)
BEGIN
    DECLARE v_old_bed INT;
    DECLARE v_new_bed INT;
    DECLARE v_status VARCHAR(20);
    DECLARE v_dept_name VARCHAR(100);

    START TRANSACTION;

    SELECT status, bed_id
    INTO v_status, v_old_bed
    FROM Patients
    WHERE patient_id = p_patient_id;

    IF v_status = 'Completed' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Patient already discharged';
    END IF;

    IF NOT EXISTS (
        SELECT *
        FROM Departments
        WHERE dept_id = p_target_dept_id
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Department does not exist';
    END IF;

    SELECT dept_name
    INTO v_dept_name
    FROM Departments
    WHERE dept_id = p_target_dept_id;

    CALL sp_FindAvailableBed(
        p_target_dept_id,
        v_new_bed
    );

	IF v_new_bed IS NULL THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Transfer rejected: No available beds';
	END IF;

    UPDATE Beds
    SET status = 'Available'
    WHERE bed_id = v_old_bed;

    UPDATE Beds
    SET status = 'Occupied'
    WHERE bed_id = v_new_bed;

    UPDATE Patients
    SET dept_id = p_target_dept_id,
        bed_id = v_new_bed
    WHERE patient_id = p_patient_id;
    COMMIT;
    SELECT v_new_bed AS new_bed_id;
END //

DELIMITER ;

CALL sp_TransferPatient(1, 2);
CALL sp_TransferPatient(2, 5);
CALL sp_TransferPatient(8, 3);
CALL sp_TransferPatient(1, 999);
