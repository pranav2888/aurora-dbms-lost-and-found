CREATE DATABASE IF NOT EXISTS Aurora_DBMS;
USE Aurora_DBMS;

CREATE TABLE Student (
    Student_ID INT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Middle_Name VARCHAR(50),
    Last_Name VARCHAR(50) NOT NULL,
    Email VARCHAR(120) NOT NULL UNIQUE,
    Phone VARCHAR(15),
    Department VARCHAR(80) NOT NULL,
    Roll_Number VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE Category (
    Category_ID INT PRIMARY KEY,
    Category_Name VARCHAR(60) NOT NULL UNIQUE,
    Category_Description VARCHAR(255)
);

CREATE TABLE Location (
    Location_ID INT PRIMARY KEY,
    Location_Name VARCHAR(100) NOT NULL,
    Building VARCHAR(80) NOT NULL,
    Floor VARCHAR(30) NOT NULL,
    Area_Description VARCHAR(150) NOT NULL
);

CREATE TABLE Help_Desk (
    HelpDesk_ID INT PRIMARY KEY,
    Staff_Name VARCHAR(120) NOT NULL,
    Email VARCHAR(120) NOT NULL UNIQUE,
    Contact_Number VARCHAR(15) NOT NULL,
    Department VARCHAR(80) NOT NULL
);

CREATE TABLE Found_Item (
    Item_ID INT PRIMARY KEY,
    Item_Name VARCHAR(100) NOT NULL,
    Description VARCHAR(500) NOT NULL,
    Color VARCHAR(40),
    Brand VARCHAR(80),
    Item_Condition VARCHAR(40),
    Found_Date DATE NOT NULL,
    Item_Status ENUM('Found', 'Claimed', 'Returned', 'Unclaimed', 'Donated') NOT NULL DEFAULT 'Found',
    Category_ID INT NOT NULL,
    Location_ID INT NOT NULL,
    FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID),
    FOREIGN KEY (Location_ID) REFERENCES Location(Location_ID)
);

CREATE TABLE Found_Report (
    Report_ID INT PRIMARY KEY,
    Report_Date DATE NOT NULL,
    Report_Time TIME NOT NULL,
    Description VARCHAR(500) NOT NULL,
    Report_Status VARCHAR(30) NOT NULL,
    Student_ID INT NOT NULL,
    Item_ID INT NOT NULL UNIQUE,
    FOREIGN KEY (Student_ID) REFERENCES Student(Student_ID),
    FOREIGN KEY (Item_ID) REFERENCES Found_Item(Item_ID)
);

CREATE TABLE Claim (
    Claim_ID INT PRIMARY KEY,
    Claim_Date DATE NOT NULL,
    Claim_Time TIME NOT NULL,
    Claim_Description VARCHAR(500) NOT NULL,
    Claim_Status ENUM('Pending', 'Approved', 'Rejected', 'Cancelled') NOT NULL DEFAULT 'Pending',
    Student_ID INT NOT NULL,
    Item_ID INT NOT NULL,
    Active_Claim_Flag TINYINT GENERATED ALWAYS AS (
        CASE WHEN Claim_Status IN ('Pending', 'Approved') THEN 1 ELSE NULL END
    ) STORED,
    FOREIGN KEY (Student_ID) REFERENCES Student(Student_ID),
    FOREIGN KEY (Item_ID) REFERENCES Found_Item(Item_ID),
    UNIQUE (Student_ID, Item_ID, Active_Claim_Flag)
);

CREATE TABLE Claim_Verification (
    Verification_ID INT PRIMARY KEY,
    Verification_Date DATE NOT NULL,
    Verification_Result ENUM('Approved', 'Rejected', 'Needs More Information') NOT NULL,
    Verification_Notes VARCHAR(500),
    Verified_By INT NOT NULL,
    Claim_ID INT NOT NULL UNIQUE,
    FOREIGN KEY (Verified_By) REFERENCES Help_Desk(HelpDesk_ID),
    FOREIGN KEY (Claim_ID) REFERENCES Claim(Claim_ID)
);

CREATE TABLE Handover (
    Handover_ID INT PRIMARY KEY,
    Handover_Date DATE NOT NULL,
    Handover_Time TIME NOT NULL,
    Collection_Location VARCHAR(150) NOT NULL,
    Receiver_Confirmation VARCHAR(150) NOT NULL,
    Claim_ID INT NOT NULL UNIQUE,
    HelpDesk_ID INT NOT NULL,
    FOREIGN KEY (Claim_ID) REFERENCES Claim(Claim_ID),
    FOREIGN KEY (HelpDesk_ID) REFERENCES Help_Desk(HelpDesk_ID)
);

CREATE TABLE Item_Image (
    Image_ID INT PRIMARY KEY,
    Image_Path VARCHAR(500) NOT NULL,
    Upload_Date DATE NOT NULL,
    Item_ID INT NOT NULL,
    FOREIGN KEY (Item_ID) REFERENCES Found_Item(Item_ID)
);

CREATE TABLE Item_Status_History (
    Status_History_ID INT PRIMARY KEY,
    Old_Status ENUM('Found', 'Claimed', 'Returned', 'Unclaimed', 'Donated'),
    New_Status ENUM('Found', 'Claimed', 'Returned', 'Unclaimed', 'Donated') NOT NULL,
    Changed_Date DATE NOT NULL,
    Changed_Time TIME NOT NULL,
    Changed_By VARCHAR(120) NOT NULL,
    Item_ID INT NOT NULL,
    FOREIGN KEY (Item_ID) REFERENCES Found_Item(Item_ID)
);

CREATE TABLE Notification (
    Notification_ID INT PRIMARY KEY,
    Notification_Type VARCHAR(60) NOT NULL,
    Message VARCHAR(500) NOT NULL,
    Notification_Date DATETIME NOT NULL,
    Read_Status ENUM('Read', 'Unread') NOT NULL DEFAULT 'Unread',
    Student_ID INT NOT NULL,
    Claim_ID INT NULL,
    FOREIGN KEY (Student_ID) REFERENCES Student(Student_ID),
    FOREIGN KEY (Claim_ID) REFERENCES Claim(Claim_ID)
);