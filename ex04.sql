
-- (IN):
-- p_patient_id (INT)
-- p_amount (DECIMAL)

-- (OUT):
--   - p_message (VARCHAR) -> Thông báo trạng thái hiển thị lên màn hình

-- giải pháp
-- 1:- Chạy thẳng lệnh cập nhật, chỉ sử dụng cơ chế bắt ngoại lệ (Exception) mặc định của Database để rào lỗi:
-- 2: Truy xuất và đối chiếu dữ liệu trước. Chủ động ngắt giao dịch và hoàn nguyên trạng thái nếu vi phạm quy tắc, chỉ cho phép đi tiếp khi dữ liệu hoàn toàn hợp lệ:

-- So sánh 
--  Tiêu chí: Đơn giản
--   - Chiến lược 1: Ít code hơn
--   - Chiến lược 2: Phức tạp hơn
--
--  Tiêu chí: Kiểm soát nghiệp vụ
--   - Chiến lược 1: Không chặn ví âm
--   - Chiến lược 2: Chủ động chặn trước
--
--  Tiêu chí: An toàn dữ liệu
--   - Chiến lược 1: Có thể mất tiền oan
--   - Chiến lược 2: Đảm bảo toàn vẹn
--
--  Tiêu chí: Thông báo thân thiện
--   - Chiến lược 1: Thông báo lỗi thô
--   - Chiến lược 2: Thông báo rõ ràng cho người dùng



-- Luồng xử lý chi tiết:
-- Bước 1: Bắt đầu Transaction.
-- Bước 2: Lấy số dư ví hiện tại.
-- Bước 3: Kiểm tra các điều kiện logic nghiệp vụ:
--        - Nếu số tiền nhỏ hơn 0 -> rollback, báo lỗi "Số tiền không hợp lệ".
--        - Nếu số dư nhỏ hơn số tiền thanh toán -> rollback, báo lỗi "Số dư ví không đủ".
-- Bước 4: Nếu dữ liệu hoàn toàn hợp lệ, tiến hành:
--        - Trừ tiền trong ví của bệnh nhân.
--        - Giảm công nợ tương ứng cho bệnh nhân.
-- Bước 5: Thực hiện Commit để chính thức ghi nhận thay đổi vào Database.
-- Bước 6: Trả về thông báo "Thanh toán thành công" lên màn hình.

DELIMITER //
	CREATE PROCEDURE PayHospitalFee( IN p_patient_id INT, IN p_amount DECIMAL(18,2), OUT p_message VARCHAR(100) )
	BEGIN
		DECLARE localBalance DECIMAL(18,2);

		START TRANSACTION;
		SELECT balance INTO localBalance
		FROM Wallets
		WHERE patient_id = p_patient_id;

		IF p_amount < 0 THEN
			SET p_message = 'Lỗi Số tiền thanh toán không hợp lệ!';
			ROLLBACK;
		ELSEIF localBalance < p_amount THEN
			SET p_message = 'Lỗi Số dư ví không đủ!';
			ROLLBACK;
		ELSE
			UPDATE Wallets
			SET balance = balance - p_amount
			WHERE patient_id = p_patient_id;

			UPDATE Patient_Invoices
			SET total_due = COALESCE(total_due,0) - p_amount
			WHERE patient_id = p_patient_id;

			COMMIT;
			SET p_message = 'Đã thanh toán thành công!';
		END IF;
	END //
DELIMITER ;

-- GIAO DỊCH HỢP LỆ
SET @msg = '';
CALL PayHospitalFee(1, 500000, @msg);
SELECT @msg;

-- SỐ DƯ VÍ KHÔNG ĐỦ
SET @msg = '';
CALL PayHospitalFee(1, 99999999, @msg);
SELECT @msg;

-- SỐ TIỀN ÂM
SET @msg = '';
CALL PayHospitalFee(1, -50000, @msg);
SELECT @msg;
