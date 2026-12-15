USE Aurora_DBMS;

INSERT INTO Student VALUES
(1, 'Aarav', NULL, 'Sharma', 'aarav@chitkara.edu.in', '9876500001', 'CSE', '2410991001'),
(2, 'Meera', NULL, 'Kapoor', 'meera@chitkara.edu.in', '9876500002', 'CSE-AI', '2410991002'),
(3, 'Kabir', NULL, 'Singh', 'kabir@chitkara.edu.in', '9876500003', 'ECE', '2410991003');

INSERT INTO Category VALUES
(10, 'Electronics', 'Electronic devices and accessories'),
(20, 'Bags', 'Bags and luggage'),
(30, 'Stationery', 'Books and stationery');

INSERT INTO Location VALUES
(101, 'Central Library', 'Library Block', 'Ground', 'Reading hall entrance'),
(102, 'Cafeteria', 'Student Centre', 'Ground', 'Near north counter'),
(103, 'Academic Block A', 'Block A', 'First', 'Outside Room 105');

INSERT INTO Help_Desk VALUES
(501, 'Ritika Verma', 'ritika.helpdesk@chitkara.edu.in', '9876510001', 'Administration'),
(502, 'Dev Malhotra', 'dev.helpdesk@chitkara.edu.in', '9876510002', 'Student Services');

INSERT INTO Found_Item VALUES
(1001, 'Wireless Earbuds', 'Black earbuds in charging case', 'Black', 'Noise', 'Good', '2026-10-12', 'Found', 10, 101),
(1002, 'Backpack', 'Blue backpack with two compartments', 'Blue', 'Skybags', 'Good', '2026-10-13', 'Claimed', 20, 102),
(1003, 'Notebook', 'Hardbound notebook with red cover', 'Red', NULL, 'Fair', '2026-10-14', 'Unclaimed', 30, 103);

INSERT INTO Found_Report VALUES
(2001, '2026-10-12', '10:30:00', 'Earbuds found near library', 'Accepted', 1, 1001),
(2002, '2026-10-13', '13:15:00', 'Backpack found near cafeteria', 'Accepted', 2, 1002),
(2003, '2026-10-14', '11:05:00', 'Notebook found outside Room 105', 'Submitted', 3, 1003);

INSERT INTO Claim (Claim_ID, Claim_Date, Claim_Time, Claim_Description, Claim_Status, Student_ID, Item_ID) VALUES
(3001, '2026-10-15', '09:30:00', 'Identifies scratch on case', 'Pending', 2, 1001),
(3002, '2026-10-15', '10:15:00', 'Describes keychain in front pocket', 'Approved', 1, 1002);

INSERT INTO Claim_Verification VALUES
(4001, '2026-10-15', 'Needs More Information', 'Asked for purchase detail', 501, 3001),
(4002, '2026-10-15', 'Approved', 'Ownership details matched', 502, 3002);

INSERT INTO Handover VALUES
(5001, '2026-10-16', '14:00:00', 'Campus Help Desk', 'Received by Aarav Sharma', 3002, 502);

INSERT INTO Item_Image VALUES
(6001, '/uploads/items/1001-front.jpg', '2026-10-12', 1001),
(6002, '/uploads/items/1001-case.jpg', '2026-10-12', 1001),
(6003, '/uploads/items/1002-front.jpg', '2026-10-13', 1002);

INSERT INTO Item_Status_History VALUES
(7001, 'Found', 'Claimed', '2026-10-15', '10:20:00', 'System', 1002),
(7002, 'Claimed', 'Returned', '2026-10-16', '14:05:00', '502', 1002),
(7003, NULL, 'Found', '2026-10-14', '11:05:00', '3', 1003);

INSERT INTO Notification VALUES
(8001, 'Claim Update', 'Claim is under review', '2026-10-15 10:00:00', 'Unread', 2, 3001),
(8002, 'Claim Approved', 'Claim has been approved', '2026-10-15 12:00:00', 'Read', 1, 3002),
(8003, 'Item Status', 'An item status changed', '2026-10-16 14:10:00', 'Unread', 1, 3002);