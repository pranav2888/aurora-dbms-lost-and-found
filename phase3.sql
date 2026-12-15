USE Aurora_DBMS;

SHOW TABLES;

SELECT fi.Item_ID, fi.Item_Name, fi.Item_Status,
       c.Category_Name, l.Location_Name, l.Building, l.Floor
FROM Found_Item fi
JOIN Category c ON fi.Category_ID = c.Category_ID
JOIN Location l ON fi.Location_ID = l.Location_ID;

SELECT fr.Report_ID, fr.Report_Date, s.First_Name, s.Last_Name, fi.Item_Name
FROM Found_Report fr
JOIN Student s ON fr.Student_ID = s.Student_ID
JOIN Found_Item fi ON fr.Item_ID = fi.Item_ID;

SELECT cl.Claim_ID, cl.Claim_Status, s.First_Name, fi.Item_Name,
       cv.Verification_Result, hd.Staff_Name AS Verified_By
FROM Claim cl
JOIN Student s ON cl.Student_ID = s.Student_ID
JOIN Found_Item fi ON cl.Item_ID = fi.Item_ID
LEFT JOIN Claim_Verification cv ON cl.Claim_ID = cv.Claim_ID
LEFT JOIN Help_Desk hd ON cv.Verified_By = hd.HelpDesk_ID;

SELECT h.Handover_ID, h.Handover_Date, h.Handover_Time,
       h.Receiver_Confirmation, hd.Staff_Name
FROM Handover h
JOIN Help_Desk hd ON h.HelpDesk_ID = hd.HelpDesk_ID;

SELECT 'Student' AS Table_Name, COUNT(*) AS Rows_Count FROM Student
UNION ALL SELECT 'Category', COUNT(*) FROM Category
UNION ALL SELECT 'Location', COUNT(*) FROM Location
UNION ALL SELECT 'Help_Desk', COUNT(*) FROM Help_Desk
UNION ALL SELECT 'Found_Item', COUNT(*) FROM Found_Item
UNION ALL SELECT 'Found_Report', COUNT(*) FROM Found_Report
UNION ALL SELECT 'Claim', COUNT(*) FROM Claim
UNION ALL SELECT 'Claim_Verification', COUNT(*) FROM Claim_Verification
UNION ALL SELECT 'Handover', COUNT(*) FROM Handover
UNION ALL SELECT 'Item_Image', COUNT(*) FROM Item_Image
UNION ALL SELECT 'Item_Status_History', COUNT(*) FROM Item_Status_History
UNION ALL SELECT 'Notification', COUNT(*) FROM Notification;

SELECT fr.Report_ID, fi.Item_ID, fi.Item_Name,
       s.First_Name AS Finder_First_Name,
       cl.Claim_ID, cl.Claim_Status, im.Image_Path, sh.New_Status
FROM Found_Report fr
JOIN Student s ON fr.Student_ID = s.Student_ID
JOIN Found_Item fi ON fr.Item_ID = fi.Item_ID
LEFT JOIN Claim cl ON fi.Item_ID = cl.Item_ID
LEFT JOIN Item_Image im ON fi.Item_ID = im.Item_ID
LEFT JOIN Item_Status_History sh ON fi.Item_ID = sh.Item_ID;