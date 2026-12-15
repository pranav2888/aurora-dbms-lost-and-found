USE Aurora_DBMS;

DELIMITER //

CREATE FUNCTION GetDaysUnclaimed(p_item_id INT)
RETURNS INT
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_found_date DATE;
    DECLARE v_status VARCHAR(20);

    SELECT Found_Date, Item_Status
    INTO v_found_date, v_status
    FROM Found_Item
    WHERE Item_ID = p_item_id;

    IF v_found_date IS NULL THEN
        RETURN -1;
    ELSEIF v_status = 'Returned' THEN
        RETURN 0;
    ELSE
        RETURN DATEDIFF(CURDATE(), v_found_date);
    END IF;
END //

CREATE FUNCTION HasActiveClaim(p_student_id INT, p_item_id INT)
RETURNS BOOLEAN
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_active_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_active_count
    FROM Claim
    WHERE Student_ID = p_student_id
      AND Item_ID = p_item_id
      AND Claim_Status IN ('Pending', 'Approved');

    RETURN (v_active_count > 0);
END //

CREATE TRIGGER AfterItemStatusUpdate
AFTER UPDATE ON Found_Item
FOR EACH ROW
BEGIN
    DECLARE v_next_history_id INT;

    IF OLD.Item_Status <> NEW.Item_Status THEN
        SELECT COALESCE(MAX(Status_History_ID), 7000) + 1
        INTO v_next_history_id
        FROM Item_Status_History;

        INSERT INTO Item_Status_History (
            Status_History_ID, Old_Status, New_Status,
            Changed_Date, Changed_Time, Changed_By, Item_ID
        )
        VALUES (
            v_next_history_id, OLD.Item_Status, NEW.Item_Status,
            CURDATE(), CURTIME(), SUBSTRING_INDEX(USER(), '@', 1), NEW.Item_ID
        );
    END IF;
END //

CREATE TRIGGER BeforeClaimInsert
BEFORE INSERT ON Claim
FOR EACH ROW
BEGIN
    DECLARE v_item_status VARCHAR(20);
    DECLARE v_finder_id INT;

    SELECT Item_Status INTO v_item_status
    FROM Found_Item
    WHERE Item_ID = NEW.Item_ID;

    IF v_item_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Claim Rejected: Referenced Found_Item does not exist.';
    END IF;

    IF v_item_status IN ('Returned', 'Donated') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Claim Rejected: Item has already been returned or donated.';
    END IF;

    SELECT Student_ID INTO v_finder_id
    FROM Found_Report
    WHERE Item_ID = NEW.Item_ID;

    IF v_finder_id = NEW.Student_ID THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Claim Rejected: Reporting finder cannot submit an ownership claim for their own found report.';
    END IF;

    IF HasActiveClaim(NEW.Student_ID, NEW.Item_ID) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Claim Rejected: Student already has an active (Pending or Approved) claim for this item.';
    END IF;
END //

CREATE PROCEDURE ProcessOverdueUnclaimedItems()
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_item_id INT;
    DECLARE v_item_name VARCHAR(100);
    DECLARE v_old_status VARCHAR(20);
    DECLARE v_finder_id INT;
    DECLARE v_next_hist_id INT;
    DECLARE v_next_notif_id INT;

    DECLARE GetOverdueUnclaimedItemsCursor CURSOR FOR
        SELECT fi.Item_ID, fi.Item_Name, fi.Item_Status, fr.Student_ID
        FROM Found_Item fi
        JOIN Found_Report fr ON fi.Item_ID = fr.Item_ID
        WHERE fi.Item_Status IN ('Found', 'Unclaimed')
          AND DATEDIFF(CURDATE(), fi.Found_Date) > 30;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    OPEN GetOverdueUnclaimedItemsCursor;

    read_loop: LOOP
        FETCH GetOverdueUnclaimedItemsCursor INTO v_item_id, v_item_name, v_old_status, v_finder_id;
        IF v_done THEN
            LEAVE read_loop;
        END IF;

        IF v_old_status = 'Found' THEN
            UPDATE Found_Item
            SET Item_Status = 'Unclaimed'
            WHERE Item_ID = v_item_id;
        END IF;

        SELECT COALESCE(MAX(Status_History_ID), 7000) + 1 INTO v_next_hist_id FROM Item_Status_History;
        INSERT INTO Item_Status_History (
            Status_History_ID, Old_Status, New_Status, Changed_Date, Changed_Time, Changed_By, Item_ID
        )
        VALUES (
            v_next_hist_id, v_old_status, 'Unclaimed', CURDATE(), CURTIME(), 'Overdue_Batch_Cursor', v_item_id
        );

        SELECT COALESCE(MAX(Notification_ID), 8000) + 1 INTO v_next_notif_id FROM Notification;
        INSERT INTO Notification (
            Notification_ID, Notification_Type, Message, Notification_Date, Read_Status, Student_ID, Claim_ID
        )
        VALUES (
            v_next_notif_id,
            'Donation / Review Alert',
            CONCAT('Item "', v_item_name, '" (ID: ', v_item_id, ') has exceeded 30 days unclaimed and is flagged for Help Desk donation review.'),
            NOW(),
            'Unread',
            v_finder_id,
            NULL
        );
    END LOOP;

    CLOSE GetOverdueUnclaimedItemsCursor;
END //

CREATE PROCEDURE EscalatePendingClaimsReview()
BEGIN
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_claim_id INT;
    DECLARE v_item_id INT;
    DECLARE v_item_name VARCHAR(100);
    DECLARE v_student_id INT;
    DECLARE v_claim_date DATE;
    DECLARE v_verif_status VARCHAR(50);
    DECLARE v_next_notif_id INT;

    DECLARE PendingClaimsReviewCursor CURSOR FOR
        SELECT cl.Claim_ID, cl.Item_ID, fi.Item_Name, cl.Student_ID, cl.Claim_Date,
               COALESCE(cv.Verification_Result, 'Unreviewed') AS Verif_State
        FROM Claim cl
        JOIN Found_Item fi ON cl.Item_ID = fi.Item_ID
        LEFT JOIN Claim_Verification cv ON cl.Claim_ID = cv.Claim_ID
        WHERE cl.Claim_Status = 'Pending';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    OPEN PendingClaimsReviewCursor;

    review_loop: LOOP
        FETCH PendingClaimsReviewCursor INTO v_claim_id, v_item_id, v_item_name, v_student_id, v_claim_date, v_verif_status;
        IF v_done THEN
            LEAVE review_loop;
        END IF;

        IF DATEDIFF(CURDATE(), v_claim_date) >= 3 THEN
            SELECT COALESCE(MAX(Notification_ID), 8000) + 1 INTO v_next_notif_id FROM Notification;
            INSERT INTO Notification (
                Notification_ID, Notification_Type, Message, Notification_Date, Read_Status, Student_ID, Claim_ID
            )
            VALUES (
                v_next_notif_id,
                'High-Priority Claim Escalation',
                CONCAT('Claim #', v_claim_id, ' for "', v_item_name, '" (Status: ', v_verif_status, ') is queued for priority Help Desk review.'),
                NOW(),
                'Unread',
                v_student_id,
                v_claim_id
            );
        END IF;
    END LOOP;

    CLOSE PendingClaimsReviewCursor;
END //

CREATE PROCEDURE ReportFoundItemWithImage (
    IN p_item_id INT,
    IN p_item_name VARCHAR(100),
    IN p_description VARCHAR(500),
    IN p_color VARCHAR(40),
    IN p_brand VARCHAR(80),
    IN p_condition VARCHAR(40),
    IN p_category_id INT,
    IN p_location_id INT,
    IN p_report_id INT,
    IN p_student_id INT,
    IN p_image_id INT,
    IN p_image_path VARCHAR(500)
)
BEGIN
    DECLARE v_err_msg TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = v_err_msg;
    END;

    START TRANSACTION;

    INSERT INTO Found_Item (
        Item_ID, Item_Name, Description, Color, Brand,
        Item_Condition, Found_Date, Item_Status, Category_ID, Location_ID
    )
    VALUES (
        p_item_id, p_item_name, p_description, p_color, p_brand,
        p_condition, CURDATE(), 'Found', p_category_id, p_location_id
    );

    INSERT INTO Found_Report (
        Report_ID, Report_Date, Report_Time, Description,
        Report_Status, Student_ID, Item_ID
    )
    VALUES (
        p_report_id, CURDATE(), CURTIME(), p_description,
        'Accepted', p_student_id, p_item_id
    );

    IF p_image_path IS NOT NULL AND TRIM(p_image_path) <> '' THEN
        INSERT INTO Item_Image (Image_ID, Image_Path, Upload_Date, Item_ID)
        VALUES (p_image_id, p_image_path, CURDATE(), p_item_id);
    END IF;

    COMMIT;
END //

CREATE PROCEDURE ProcessHandoverWithVerification(
    IN p_handover_id INT,
    IN p_claim_id INT,
    IN p_helpdesk_id INT,
    IN p_collection_location VARCHAR(150),
    IN p_receiver_confirmation VARCHAR(150)
)
BEGIN
    DECLARE v_claim_status VARCHAR(20);
    DECLARE v_verif_result VARCHAR(30);
    DECLARE v_item_id INT;
    DECLARE v_student_id INT;
    DECLARE v_next_notif_id INT;
    DECLARE v_err_msg TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = v_err_msg;
    END;

    START TRANSACTION;

    SELECT Claim_Status, Item_ID, Student_ID
    INTO v_claim_status, v_item_id, v_student_id
    FROM Claim
    WHERE Claim_ID = p_claim_id;

    IF v_claim_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Handover Error: Claim ID does not exist.';
    END IF;

    IF v_claim_status <> 'Approved' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Handover Error: Claim must be in Approved status before handover.';
    END IF;

    SELECT Verification_Result
    INTO v_verif_result
    FROM Claim_Verification
    WHERE Claim_ID = p_claim_id;

    IF v_verif_result IS NULL OR v_verif_result <> 'Approved' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Handover Error: Approved Claim_Verification record is missing.';
    END IF;

    INSERT INTO Handover (
        Handover_ID, Handover_Date, Handover_Time,
        Collection_Location, Receiver_Confirmation, Claim_ID, HelpDesk_ID
    )
    VALUES (
        p_handover_id, CURDATE(), CURTIME(),
        p_collection_location, p_receiver_confirmation, p_claim_id, p_helpdesk_id
    );

    UPDATE Found_Item
    SET Item_Status = 'Returned'
    WHERE Item_ID = v_item_id;

    SELECT COALESCE(MAX(Notification_ID), 8000) + 1 INTO v_next_notif_id FROM Notification;
    INSERT INTO Notification (
        Notification_ID, Notification_Type, Message,
        Notification_Date, Read_Status, Student_ID, Claim_ID
    )
    VALUES (
        v_next_notif_id,
        'Handover Completed',
        CONCAT('Item #', v_item_id, ' handed over at ', p_collection_location, '. Confirmation: ', p_receiver_confirmation),
        NOW(),
        'Unread',
        v_student_id,
        p_claim_id
    );

    COMMIT;
END //

DELIMITER ;