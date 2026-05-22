CREATE DATABASE projects;
USE projects;

-- PHẦN 1
CREATE TABLE customers(
	customer_id VARCHAR(255) PRIMARY KEY,
    full_name VARCHAR(255) NOT NULL,
    phone_number INT NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL,
    join_date DATE DEFAULT (CURRENT_DATE()) 
);

CREATE TABLE insurance_packages(
	package_id VARCHAR(255) PRIMARY KEY,
    package_name VARCHAR(255) NOT NULL,
    max_limit DECIMAL(12, 2) NOT NULL CHECK(max_limit > 0),
	base_premium DECIMAL(10, 2) NOT NULL
);

CREATE TABLE policies(
	policy_id VARCHAR(255) PRIMARY KEY,
    customer_id VARCHAR(255),
	package_id VARCHAR(255),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    policy_status ENUM('Active', 'Expired', 'Cancelled') NOT NULL,
	FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (package_id) REFERENCES insurance_packages(package_id)
);

CREATE TABLE claims(
	claims_id VARCHAR(255) PRIMARY KEY,
    policy_id VARCHAR(255),
    claim_date DATE NOT NULL,
    claims_amount DECIMAL(12, 2) NOT NULL CHECK(claims_amount > 0),
    claim_status ENUM('Pending', 'Approved', 'Rejected') NOT NULL,
    FOREIGN KEY (policy_id) REFERENCES policies(policy_id)
);

CREATE TABLE claim_processing_log(
	log_id VARCHAR(255) PRIMARY KEY,
    claims_id VARCHAR(255),
	action_detail VARCHAR(255) NOT NULL,
    recorded_at DATETIME NOT NULL,
    processor VARCHAR(255),
    FOREIGN KEY (claims_id) REFERENCES claims(claims_id)
);

INSERT INTO customers VALUES
('C001', 'Nguyen Hoang Long', 0901112223, 'long.nh@gmail.com', '2024-01-15'),
('C002', 'Tran Thi Kim Anh', 0988877766, 'anh.tk@yahoo.com', '2024-03-10'),
('C003', 'Le Hoang Nam', 0903334445, 'nam.lh@outlook.com', '2025-05-20'),
('C004', 'Pham Minh Duc', 0355556667, 'duc.pm@gmail.com', '2025-08-12'),
('C005', 'Hoang Thu Thao', 0779998881, 'thao.ht@gmail.com', '2026-05-01');

INSERT INTO insurance_packages VALUES
('PKG01', 'Bảo hiểm Sức khoẻ Gold', 500000000, 5000000),
('PKG02', 'Bảo hiểm Ô tô Liberty', 1000000000, 15000000),
('PKG03', 'Bảo hiểm Nhân thọ An Bình', 2000000000, 25000000),
('PKG04', 'Bảo hiểm Du lịch Quốc tế', 100000000, 1000000),
('PKG05', 'Bảo hiểm Tai nạn 24/7', 200000000, 2500000);

INSERT INTO policies VALUES
('POL101', 'C001', 'PKG01', '2024-01-15', '2025-01-15', 'Expired'),
('POL102', 'C002', 'PKG02', '2024-03-10', '2026-03-10', 'Active'),
('POL103', 'C003', 'PKG03', '2025-05-20', '2035-05-20', 'Active'),
('POL104', 'C004', 'PKG04', '2025-08-12', '2025-09-12', 'Expired'),
('POL105', 'C005', 'PKG01', '2026-01-01', '2027-01-01', 'Active');

INSERT INTO claims VALUES
('CLM901', 'POL102', '2024-06-15', 12000000, 'Approved'),
('CLM902', 'POL103', '2025-10-20', 50000000, 'Pending'),
('CLM903', 'POL101', '2024-11-05', 5500000, 'Approved'),
('CLM904', 'POL105', '2026-01-15', 2000000, 'Rejected'),
('CLM905', 'POL102', '2025-02-10', 120000000, 'Approved');

INSERT INTO claim_processing_log VALUES
('L001', 'CLM901', 'Đã nhận hồ sơ hiện trường', '2024-06-15 09:00', 'Admin_01'),
('L002', 'CLM901', 'Chấp nhận bồi thường xe tai nạn', '2024-06-15 14:30', 'Admin_01'),
('L003', 'CLM902', 'Đang thẩm định hồ sơ bệnh án', '2025-06-15 10:00', 'Admin_02'),
('L004', 'CLM904', 'Từ chối do lỗi cố ý của khách hàng', '2026-06-15 16:00', 'Admin_03'),
('L005', 'CLM905', 'Đã thanh toán qua chuyển khoản', '2025-06-15 08:30', 'Accountant_01');

SET SQL_SAFE_UPDATES = 0;
UPDATE insurance_packages
SET base_premium = base_premium + (base_premium * 15 / 100)
WHERE max_limit > 500000000;

DELETE FROM claim_processing_log
WHERE DATE(recorded_at) <'2025-06-17';

-- PHẦN 2
SELECT *FROM policies
WHERE policy_status = 'Active' AND end_date BETWEEN '2026-01-01' AND '2026-12-31';

SELECT full_name, email FROM customers
WHERE full_name LIKE '%Hoang%' AND join_date >= '2025-01-01';

SELECT *FROM claims
ORDER BY claims_amount DESC
LIMIT 3 OFFSET 1;

-- PHẦN 3
SELECT full_name, package_name, start_date
FROM policies as p
INNER JOIN customers as c ON p.customer_id = c.customer_id
INNER JOIN insurance_packages as ip ON p.package_id = ip.package_id;

-- PHẦN 4
CREATE INDEX idx_policy_status_date ON
policies(policy_status, start_date);

CREATE VIEW vw_customer_sumary AS
	SELECT full_name, COUNT(policy_id) , SUM(base_premium)
    FROM policies as p
	INNER JOIN customers as c ON p.customer_id = c.customer_id
    INNER JOIN insurance_packages as ip ON p.package_id = ip.package_id
    GROUP BY full_name;
    
-- PHẦN 5
DELIMITER //
CREATE TRIGGER trg_after_claim_approved
AFTER UPDATE ON claim
FOR EACH ROW
	BEGIN
		IF NEW.claim_status = 'Approved'
		THEN INSERT INTO claim_processing_log(action_detail) VALUE ('Payment processed to customer');
        END IF;
	END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_before_delete_policies
BEFORE DELETE ON policies
FOR EACH ROW
	BEGIN
		IF OLD.policy_status = 'Active'
		THEN SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Không xoá được!';;
        END IF;
	END //
DELIMITER ;

-- PHẦN 6
CREATE PROCEDURE sp_check_claim_limit(IN cl_claim_id VARCHAR(255))
