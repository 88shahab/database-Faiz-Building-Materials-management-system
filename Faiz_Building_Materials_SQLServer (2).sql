IF DB_ID('FaizBuildingMaterials') IS NULL
    CREATE DATABASE FaizBuildingMaterials;

USE FaizBuildingMaterials;

CREATE TABLE Employee (
    EmployeeID        INT IDENTITY(1,1) NOT NULL,
    FirstName         VARCHAR(50)   NOT NULL,
    LastName          VARCHAR(50)   NOT NULL,
    JobTitle          VARCHAR(40)   NOT NULL,
    Phone             VARCHAR(20)   NOT NULL,
    Email             VARCHAR(100)  NOT NULL,
    HireDate          DATE          NOT NULL,
    Salary            DECIMAL(10,2) NOT NULL,
    EmploymentStatus  VARCHAR(15)   NOT NULL CONSTRAINT DF_Employee_Status DEFAULT 'Active',
    Username          VARCHAR(30)   NOT NULL,
    CONSTRAINT PK_Employee          PRIMARY KEY (EmployeeID),
    CONSTRAINT UQ_Employee_Email    UNIQUE (Email),
    CONSTRAINT UQ_Employee_Username UNIQUE (Username),
    CONSTRAINT CK_Employee_Salary   CHECK (Salary >= 0),
    CONSTRAINT CK_Employee_Status   CHECK (EmploymentStatus IN ('Active','On Leave','Terminated'))
);

CREATE TABLE Party (
    PartyID         INT IDENTITY(1,1) NOT NULL,
    PartyName       VARCHAR(100)  NOT NULL,
    PartyType       VARCHAR(10)   NOT NULL,
    CustomerType    VARCHAR(15)   NULL,
    Phone           VARCHAR(20)   NOT NULL,
    Email           VARCHAR(100)  NULL,
    Address         VARCHAR(200)  NOT NULL,
    CreditLimit     DECIMAL(12,2) NOT NULL CONSTRAINT DF_Party_CreditLimit DEFAULT 0,
    OpeningBalance  DECIMAL(12,2) NOT NULL CONSTRAINT DF_Party_OpeningBalance DEFAULT 0,
    IsActive        BIT           NOT NULL CONSTRAINT DF_Party_IsActive DEFAULT 1,
    CONSTRAINT PK_Party PRIMARY KEY (PartyID),
    CONSTRAINT CK_Party_Type         CHECK (PartyType IN ('Customer','Supplier','Both')),
    CONSTRAINT CK_Party_CustomerType CHECK (CustomerType IS NULL OR CustomerType IN ('Walk-in','Contractor','Company')),
    CONSTRAINT CK_Party_CreditLimit  CHECK (CreditLimit >= 0),
    CONSTRAINT CK_Party_OpeningBal   CHECK (OpeningBalance >= 0)
);

CREATE TABLE Product (
    ProductID        INT IDENTITY(1,1) NOT NULL,
    ProductName      VARCHAR(100)  NOT NULL,
    Category         VARCHAR(15)   NOT NULL,
    UnitOfMeasure    VARCHAR(20)   NOT NULL,
    PurchasePrice    DECIMAL(12,2) NOT NULL,
    SellingPrice     DECIMAL(12,2) NOT NULL,
    Specification    VARCHAR(200)  NULL,
    QuantityInStock  INT           NOT NULL CONSTRAINT DF_Product_Stock DEFAULT 0,
    ReorderLevel     INT           NOT NULL CONSTRAINT DF_Product_Reorder DEFAULT 0,
    IsActive         BIT           NOT NULL CONSTRAINT DF_Product_IsActive DEFAULT 1,
    CONSTRAINT PK_Product PRIMARY KEY (ProductID),
    CONSTRAINT UQ_Product_Name UNIQUE (ProductName),
    CONSTRAINT CK_Product_Category CHECK (Category IN ('Cement','Sariya','Crush','Sand','Accessory')),
    CONSTRAINT CK_Product_PurchasePrice CHECK (PurchasePrice >= 0),
    CONSTRAINT CK_Product_SellingPrice  CHECK (SellingPrice >= 0),
    CONSTRAINT CK_Product_Stock   CHECK (QuantityInStock >= 0),
    CONSTRAINT CK_Product_Reorder CHECK (ReorderLevel >= 0)
);

EXEC('CREATE FUNCTION dbo.fn_GetProductCategory (@ProductID INT)
RETURNS VARCHAR(15)
AS
BEGIN
    RETURN (SELECT Category FROM dbo.Product WHERE ProductID = @ProductID);
END');

CREATE TABLE Cement (
    ProductID              INT           NOT NULL,
    CompanyName            VARCHAR(60)   NOT NULL,
    CementType             VARCHAR(10)   NOT NULL,
    GradeName              VARCHAR(30)   NOT NULL,
    BagWeightKg            DECIMAL(5,2)  NOT NULL CONSTRAINT DF_Cement_Weight DEFAULT 50,
    PackagingType          VARCHAR(30)   NOT NULL,
    ManufacturingOrigin    VARCHAR(60)   NOT NULL,
    ShelfLifeDays          INT           NOT NULL,
    StorageInstructions    VARCHAR(200)  NULL,
    BatchTrackingRequired  BIT           NOT NULL CONSTRAINT DF_Cement_Batch DEFAULT 1,
    CONSTRAINT PK_Cement PRIMARY KEY (ProductID),
    CONSTRAINT FK_Cement_Product FOREIGN KEY (ProductID) REFERENCES Product(ProductID) ON DELETE CASCADE,
    CONSTRAINT CK_Cement_Type   CHECK (CementType IN ('OPC','SRC','PPC','White')),
    CONSTRAINT CK_Cement_Weight CHECK (BagWeightKg > 0),
    CONSTRAINT CK_Cement_Shelf  CHECK (ShelfLifeDays > 0),
    CONSTRAINT CK_Cement_Category CHECK (dbo.fn_GetProductCategory(ProductID) = 'Cement')
);

CREATE TABLE Sariya (
    ProductID         INT           NOT NULL,
    SariyaGrade       VARCHAR(20)   NOT NULL,
    Manufacturer      VARCHAR(60)   NOT NULL,
    DiameterMm        DECIMAL(5,2)  NOT NULL,
    StandardLengthM   DECIMAL(5,2)  NOT NULL CONSTRAINT DF_Sariya_Length DEFAULT 12,
    WeightPerMeterKg  FLOAT         NOT NULL,
    SaleBasis         VARCHAR(15)   NOT NULL,
    SteelType         VARCHAR(40)   NOT NULL,
    SurfaceType       VARCHAR(20)   NOT NULL,
    StrengthClass     VARCHAR(20)   NOT NULL,
    CONSTRAINT PK_Sariya PRIMARY KEY (ProductID),
    CONSTRAINT FK_Sariya_Product FOREIGN KEY (ProductID) REFERENCES Product(ProductID) ON DELETE CASCADE,
    CONSTRAINT CK_Sariya_Diameter CHECK (DiameterMm > 0),
    CONSTRAINT CK_Sariya_Length   CHECK (StandardLengthM > 0),
    CONSTRAINT CK_Sariya_Weight   CHECK (WeightPerMeterKg > 0),
    CONSTRAINT CK_Sariya_Basis    CHECK (SaleBasis IN ('Per Ton','Per Kg','Per Piece')),
    CONSTRAINT CK_Sariya_Category CHECK (dbo.fn_GetProductCategory(ProductID) = 'Sariya')
);

EXEC('CREATE FUNCTION dbo.fn_GetPartyType (@PartyID INT)
RETURNS VARCHAR(10)
AS
BEGIN
    RETURN (SELECT PartyType FROM dbo.Party WHERE PartyID = @PartyID);
END');

CREATE TABLE Purchase (
    PurchaseID      INT IDENTITY(1,1) NOT NULL,
    PartyID         INT           NOT NULL,
    EmployeeID      INT           NOT NULL,
    InvoiceNumber   VARCHAR(30)   NOT NULL,
    PurchaseDate    DATE          NOT NULL CONSTRAINT DF_Purchase_Date DEFAULT (CAST(GETDATE() AS DATE)),
    DueDate         DATE          NOT NULL,
    SubTotal        DECIMAL(14,2) NOT NULL,
    DiscountAmount  DECIMAL(14,2) NOT NULL CONSTRAINT DF_Purchase_Discount DEFAULT 0,
    GrandTotal      DECIMAL(14,2) NOT NULL,
    PaymentStatus   VARCHAR(10)   NOT NULL CONSTRAINT DF_Purchase_PayStatus DEFAULT 'Unpaid',
    CONSTRAINT PK_Purchase PRIMARY KEY (PurchaseID),
    CONSTRAINT UQ_Purchase_Invoice UNIQUE (InvoiceNumber),
    CONSTRAINT FK_Purchase_Party    FOREIGN KEY (PartyID)    REFERENCES Party(PartyID),
    CONSTRAINT FK_Purchase_Employee FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID),
    CONSTRAINT CK_Purchase_Due      CHECK (DueDate >= PurchaseDate),
    CONSTRAINT CK_Purchase_Amounts  CHECK (SubTotal >= 0 AND DiscountAmount >= 0 AND GrandTotal >= 0),
    CONSTRAINT CK_Purchase_Total    CHECK (GrandTotal = SubTotal - DiscountAmount),
    CONSTRAINT CK_Purchase_Status   CHECK (PaymentStatus IN ('Unpaid','Partial','Paid')),
    CONSTRAINT CK_Purchase_Supplier CHECK (dbo.fn_GetPartyType(PartyID) IN ('Supplier','Both'))
);

CREATE TABLE PurchaseDetails (
    PurchaseID        INT           NOT NULL,
    LineNumber        INT           NOT NULL,
    ProductID         INT           NOT NULL,
    Quantity          INT           NOT NULL,
    ReceivedQuantity  INT           NOT NULL CONSTRAINT DF_PurchaseDetails_Received DEFAULT 0,
    UnitCost          DECIMAL(12,2) NOT NULL,
    DiscountAmount    DECIMAL(12,2) NOT NULL CONSTRAINT DF_PurchaseDetails_Discount DEFAULT 0,
    LineTotal         AS (ReceivedQuantity * UnitCost - DiscountAmount) PERSISTED,
    BatchOrLotNo      VARCHAR(30)   NULL,
    Remarks           VARCHAR(200)  NULL,
    CONSTRAINT PK_PurchaseDetails PRIMARY KEY (PurchaseID, LineNumber),
    CONSTRAINT FK_PurchaseDetails_Purchase FOREIGN KEY (PurchaseID) REFERENCES Purchase(PurchaseID) ON DELETE CASCADE,
    CONSTRAINT FK_PurchaseDetails_Product  FOREIGN KEY (ProductID)  REFERENCES Product(ProductID),
    CONSTRAINT CK_PurchaseDetails_Line     CHECK (LineNumber > 0),
    CONSTRAINT CK_PurchaseDetails_Qty      CHECK (Quantity > 0),
    CONSTRAINT CK_PurchaseDetails_Received CHECK (ReceivedQuantity >= 0 AND ReceivedQuantity <= Quantity),
    CONSTRAINT CK_PurchaseDetails_Cost     CHECK (UnitCost >= 0),
    CONSTRAINT CK_PurchaseDetails_Discount CHECK (DiscountAmount >= 0 AND DiscountAmount <= ReceivedQuantity * UnitCost)
);

CREATE TABLE Sale (
    SaleID          INT IDENTITY(1,1) NOT NULL,
    PartyID         INT           NOT NULL,
    EmployeeID      INT           NOT NULL,
    InvoiceNumber   VARCHAR(30)   NOT NULL,
    SaleDate        DATE          NOT NULL CONSTRAINT DF_Sale_Date DEFAULT (CAST(GETDATE() AS DATE)),
    DueDate         DATE          NOT NULL,
    SubTotal        DECIMAL(14,2) NOT NULL,
    DiscountAmount  DECIMAL(14,2) NOT NULL CONSTRAINT DF_Sale_Discount DEFAULT 0,
    GrandTotal      DECIMAL(14,2) NOT NULL,
    SaleStatus      VARCHAR(10)   NOT NULL CONSTRAINT DF_Sale_Status DEFAULT 'Draft',
    CONSTRAINT PK_Sale PRIMARY KEY (SaleID),
    CONSTRAINT UQ_Sale_Invoice UNIQUE (InvoiceNumber),
    CONSTRAINT FK_Sale_Party    FOREIGN KEY (PartyID)    REFERENCES Party(PartyID),
    CONSTRAINT FK_Sale_Employee FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID),
    CONSTRAINT CK_Sale_Due      CHECK (DueDate >= SaleDate),
    CONSTRAINT CK_Sale_Amounts  CHECK (SubTotal >= 0 AND DiscountAmount >= 0 AND GrandTotal >= 0),
    CONSTRAINT CK_Sale_Total    CHECK (GrandTotal = SubTotal - DiscountAmount),
    CONSTRAINT CK_Sale_Status   CHECK (SaleStatus IN ('Draft','Confirmed','Cancelled')),
    CONSTRAINT CK_Sale_Customer CHECK (dbo.fn_GetPartyType(PartyID) IN ('Customer','Both'))
);

CREATE TABLE SaleDetails (
    SaleDetailID      INT IDENTITY(1,1) NOT NULL,
    SaleID            INT           NOT NULL,
    ProductID         INT           NOT NULL,
    LineNumber        INT           NOT NULL,
    Quantity          INT           NOT NULL,
    UnitPrice         DECIMAL(12,2) NOT NULL,
    DiscountAmount    DECIMAL(12,2) NOT NULL CONSTRAINT DF_SaleDetails_Discount DEFAULT 0,
    LineTotal         AS (Quantity * UnitPrice - DiscountAmount) PERSISTED,
    ReturnedQuantity  INT           NOT NULL CONSTRAINT DF_SaleDetails_Returned DEFAULT 0,
    Notes             VARCHAR(200)  NULL,
    CONSTRAINT PK_SaleDetails PRIMARY KEY (SaleDetailID),
    CONSTRAINT UQ_SaleDetails_Line UNIQUE (SaleID, LineNumber),
    CONSTRAINT FK_SaleDetails_Sale    FOREIGN KEY (SaleID)    REFERENCES Sale(SaleID) ON DELETE CASCADE,
    CONSTRAINT FK_SaleDetails_Product FOREIGN KEY (ProductID) REFERENCES Product(ProductID),
    CONSTRAINT CK_SaleDetails_Line     CHECK (LineNumber > 0),
    CONSTRAINT CK_SaleDetails_Qty      CHECK (Quantity > 0),
    CONSTRAINT CK_SaleDetails_Price    CHECK (UnitPrice >= 0),
    CONSTRAINT CK_SaleDetails_Discount CHECK (DiscountAmount >= 0 AND DiscountAmount <= Quantity * UnitPrice),
    CONSTRAINT CK_SaleDetails_Returned CHECK (ReturnedQuantity >= 0 AND ReturnedQuantity <= Quantity)
);

CREATE TABLE Payment (
    PaymentID         INT IDENTITY(1,1) NOT NULL,
    PaymentDirection  VARCHAR(10)   NOT NULL,
    SaleID            INT           NULL,
    PurchaseID        INT           NULL,
    EmployeeID        INT           NOT NULL,
    PaymentDate       DATETIME      NOT NULL CONSTRAINT DF_Payment_Date DEFAULT GETDATE(),
    Amount            DECIMAL(14,2) NOT NULL,
    PaymentMethod     VARCHAR(15)   NOT NULL,
    ReceiptVoucherNo  VARCHAR(30)   NOT NULL,
    PaymentStatus     VARCHAR(10)   NOT NULL CONSTRAINT DF_Payment_Status DEFAULT 'Valid',
    CONSTRAINT PK_Payment PRIMARY KEY (PaymentID),
    CONSTRAINT UQ_Payment_Receipt UNIQUE (ReceiptVoucherNo),
    CONSTRAINT FK_Payment_Sale     FOREIGN KEY (SaleID)     REFERENCES Sale(SaleID),
    CONSTRAINT FK_Payment_Purchase FOREIGN KEY (PurchaseID) REFERENCES Purchase(PurchaseID),
    CONSTRAINT FK_Payment_Employee FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID),
    CONSTRAINT CK_Payment_Direction CHECK (PaymentDirection IN ('Received','Paid')),
    CONSTRAINT CK_Payment_Amount    CHECK (Amount > 0),
    CONSTRAINT CK_Payment_Method    CHECK (PaymentMethod IN ('Cash','Bank Transfer','Cheque','Easypaisa','JazzCash')),
    CONSTRAINT CK_Payment_Status    CHECK (PaymentStatus IN ('Valid','Cancelled')),
    CONSTRAINT CK_Payment_Link CHECK (
        (PaymentDirection = 'Received' AND SaleID IS NOT NULL AND PurchaseID IS NULL) OR
        (PaymentDirection = 'Paid'     AND PurchaseID IS NOT NULL AND SaleID IS NULL))
);

ALTER TABLE Employee ADD CNIC CHAR(15) NULL;

ALTER TABLE Party ADD City VARCHAR(40) NULL;

ALTER TABLE Product ADD Barcode VARCHAR(30) NULL;

ALTER TABLE Sale ADD DeliveryAddress VARCHAR(200) NULL;

ALTER TABLE Payment ADD ChequeNo VARCHAR(20) NULL;

SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_NAME = 'Employee' AND COLUMN_NAME = 'CNIC')
   OR (TABLE_NAME = 'Party' AND COLUMN_NAME = 'City')
   OR (TABLE_NAME = 'Product' AND COLUMN_NAME = 'Barcode')
   OR (TABLE_NAME = 'Sale' AND COLUMN_NAME = 'DeliveryAddress')
   OR (TABLE_NAME = 'Payment' AND COLUMN_NAME = 'ChequeNo')
ORDER BY TABLE_NAME;

ALTER TABLE Employee ALTER COLUMN Phone VARCHAR(25) NOT NULL;

ALTER TABLE Party ALTER COLUMN Address VARCHAR(250) NOT NULL;

ALTER TABLE Product ALTER COLUMN Specification VARCHAR(300) NULL;

ALTER TABLE Cement ALTER COLUMN StorageInstructions VARCHAR(250) NULL;

ALTER TABLE Sariya ALTER COLUMN Manufacturer VARCHAR(80) NOT NULL;

SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE (TABLE_NAME = 'Employee' AND COLUMN_NAME = 'Phone')
   OR (TABLE_NAME = 'Party' AND COLUMN_NAME = 'Address')
   OR (TABLE_NAME = 'Product' AND COLUMN_NAME = 'Specification')
   OR (TABLE_NAME = 'Cement' AND COLUMN_NAME = 'StorageInstructions')
   OR (TABLE_NAME = 'Sariya' AND COLUMN_NAME = 'Manufacturer')
ORDER BY TABLE_NAME;

EXEC sp_rename 'Employee.Phone', 'MobileNumber', 'COLUMN';

EXEC sp_rename 'Party.Address', 'PartyAddress', 'COLUMN';

EXEC sp_rename 'Product.Specification', 'ProductSpecification', 'COLUMN';

EXEC sp_rename 'Payment.ReceiptVoucherNo', 'ReceiptNumber', 'COLUMN';

SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME IN ('MobileNumber', 'PartyAddress', 'ProductSpecification', 'ReceiptNumber')
ORDER BY TABLE_NAME;

EXEC sp_rename 'Employee.MobileNumber', 'Phone', 'COLUMN';

EXEC sp_rename 'Party.PartyAddress', 'Address', 'COLUMN';

EXEC sp_rename 'Product.ProductSpecification', 'Specification', 'COLUMN';

EXEC sp_rename 'Payment.ReceiptNumber', 'ReceiptVoucherNo', 'COLUMN';

ALTER TABLE Employee DROP COLUMN CNIC;

ALTER TABLE Party DROP COLUMN City;

ALTER TABLE Product DROP COLUMN Barcode;

ALTER TABLE Sale DROP COLUMN DeliveryAddress;

ALTER TABLE Payment DROP COLUMN ChequeNo;

SELECT TABLE_NAME, COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE COLUMN_NAME IN ('CNIC', 'City', 'Barcode', 'DeliveryAddress', 'ChequeNo');

INSERT INTO Employee (FirstName, LastName, JobTitle, Phone, Email, HireDate, Salary, EmploymentStatus, Username) VALUES
    ('Faiz', 'Ahmed', 'Owner', '0328-5550001', 'faiz.ahmed@faizbuilding.pk', '2014-09-11', 250000, 'Active', 'fahmed'),
    ('Imran', 'Siddiqui', 'Manager', '0303-5550002', 'imran.siddiqui@faizbuilding.pk', '2023-07-03', 120000, 'Active', 'isiddiqui'),
    ('Tariq', 'Mehmood', 'Accountant', '0339-5550003', 'tariq.mehmood@faizbuilding.pk', '2024-07-04', 75000, 'Active', 'tmehmood'),
    ('Nadia', 'Parveen', 'Accountant', '0339-5550004', 'nadia.parveen@faizbuilding.pk', '2024-04-23', 70000, 'Active', 'nparveen'),
    ('Usman', 'Ghani', 'Accountant', '0310-5550005', 'usman.ghani@faizbuilding.pk', '2021-12-01', 68000, 'Active', 'ughani'),
    ('Bilal', 'Hussain', 'Cashier', '0304-5550006', 'bilal.hussain@faizbuilding.pk', '2013-11-01', 48000, 'Active', 'bhussain'),
    ('Hamza', 'Yousaf', 'Cashier', '0330-5550007', 'hamza.yousaf@faizbuilding.pk', '2014-03-23', 46000, 'Active', 'hyousaf'),
    ('Adeel', 'Raza', 'Cashier', '0323-5550008', 'adeel.raza@faizbuilding.pk', '2023-01-08', 45000, 'Active', 'araza'),
    ('Saad', 'Anwar', 'Cashier', '0325-5550009', 'saad.anwar@faizbuilding.pk', '2020-12-07', 44000, 'Active', 'sanwar'),
    ('Kashif', 'Mahmood', 'Cashier', '0338-5550010', 'kashif.mahmood@faizbuilding.pk', '2020-01-09', 42000, 'Active', 'kmahmood'),
    ('Rizwan', 'Aslam', 'Cashier', '0321-5550011', 'rizwan.aslam@faizbuilding.pk', '2013-09-26', 41000, 'On Leave', 'raslam'),
    ('Fahad', 'Iqbal', 'Sales Executive', '0324-5550012', 'fahad.iqbal@faizbuilding.pk', '2024-07-11', 55000, 'Active', 'fiqbal'),
    ('Shoaib', 'Akhtar', 'Sales Executive', '0319-5550013', 'shoaib.akhtar@faizbuilding.pk', '2022-04-14', 54000, 'Active', 'sakhtar'),
    ('Waqas', 'Ahmed', 'Sales Executive', '0305-5550014', 'waqas.ahmed@faizbuilding.pk', '2018-12-15', 52000, 'Active', 'wahmed'),
    ('Zeeshan', 'Haider', 'Sales Executive', '0336-5550015', 'zeeshan.haider@faizbuilding.pk', '2020-03-06', 51000, 'Active', 'zhaider'),
    ('Naveed', 'Shah', 'Sales Executive', '0339-5550016', 'naveed.shah@faizbuilding.pk', '2014-01-21', 50000, 'Active', 'nshah'),
    ('Danish', 'Farooq', 'Sales Executive', '0331-5550017', 'danish.farooq@faizbuilding.pk', '2024-06-17', 49000, 'Active', 'dfarooq'),
    ('Junaid', 'Khalid', 'Sales Executive', '0336-5550018', 'junaid.khalid@faizbuilding.pk', '2021-07-26', 48000, 'Terminated', 'jkhalid'),
    ('Asif', 'Javed', 'Purchase Officer', '0326-5550019', 'asif.javed@faizbuilding.pk', '2023-10-16', 62000, 'Active', 'ajaved'),
    ('Mubashir', 'Hassan', 'Purchase Officer', '0338-5550020', 'mubashir.hassan@faizbuilding.pk', '2024-09-03', 60000, 'Active', 'mhassan'),
    ('Rashid', 'Ali', 'Purchase Officer', '0309-5550021', 'rashid.ali@faizbuilding.pk', '2023-08-23', 58000, 'Active', 'rali'),
    ('Kamran', 'Butt', 'Purchase Officer', '0310-5550022', 'kamran.butt@faizbuilding.pk', '2017-01-22', 57000, 'Active', 'kbutt'),
    ('Salman', 'Tariq', 'Store Keeper', '0309-5550023', 'salman.tariq@faizbuilding.pk', '2023-10-05', 40000, 'Active', 'stariq'),
    ('Arslan', 'Nawaz', 'Store Keeper', '0332-5550024', 'arslan.nawaz@faizbuilding.pk', '2021-08-27', 39000, 'Active', 'anawaz'),
    ('Yasir', 'Arafat', 'Store Keeper', '0311-5550025', 'yasir.arafat@faizbuilding.pk', '2022-11-02', 38000, 'Active', 'yarafat'),
    ('Haris', 'Mukhtar', 'Store Keeper', '0338-5550026', 'haris.mukhtar@faizbuilding.pk', '2022-04-09', 37000, 'On Leave', 'hmukhtar'),
    ('Talha', 'Zafar', 'Database Administrator', '0334-5550027', 'talha.zafar@faizbuilding.pk', '2017-08-27', 90000, 'Active', 'tzafar'),
    ('Ghulam', 'Abbas', 'Loader Supervisor', '0336-5550028', 'ghulam.abbas@faizbuilding.pk', '2024-04-26', 35000, 'Active', 'gabbas'),
    ('Sajid', 'Mehmood', 'Loader Supervisor', '0314-5550029', 'sajid.mehmood@faizbuilding.pk', '2021-09-26', 34000, 'Active', 'smehmood'),
    ('Noman', 'Qureshi', 'Loader Supervisor', '0300-5550030', 'noman.qureshi@faizbuilding.pk', '2018-01-21', 33000, 'Terminated', 'nqureshi');

INSERT INTO Party (PartyName, PartyType, CustomerType, Phone, Email, Address, CreditLimit, OpeningBalance, IsActive) VALUES
    ('Al-Madina Cement Traders', 'Supplier', NULL, '0319-7770001', 'almadinacement@mail.pk', 'Shop 12, Cement Market, Badami Bagh, Lahore', 0, 45000, 1),
    ('Noor Cement Distribution', 'Supplier', NULL, '0338-7770002', 'noorcementdist@mail.pk', 'Plot 7, Industrial Area, Sargodha Road, Faisalabad', 0, 0, 1),
    ('Shaheen Cement Agency', 'Supplier', NULL, '0335-7770003', 'shaheencementa@mail.pk', 'Main GT Road, Gujranwala', 0, 0, 1),
    ('Lahore Steel Corporation', 'Supplier', NULL, '0314-7770004', 'lahoresteelcor@mail.pk', 'Steel Market, Bund Road, Lahore', 0, 120000, 1),
    ('Punjab Rebar Traders', 'Supplier', NULL, '0337-7770005', 'punjabrebartra@mail.pk', 'Warehouse 3, Sheikhupura Road, Lahore', 0, 0, 1),
    ('Ittehad Steel Dealers', 'Supplier', NULL, '0336-7770006', 'ittehadsteelde@mail.pk', 'Shop 21, Iron Market, Gujrat', 0, 30000, 1),
    ('Ravi Sand Suppliers', 'Supplier', NULL, '0304-7770007', 'ravisandsuppli@mail.pk', 'Ravi Bridge Road, Shahdara, Lahore', 0, 0, 1),
    ('Chenab Rait and Crush Company', 'Supplier', NULL, '0327-7770008', 'chenabraitandc@mail.pk', 'Chenab Bridge Road, Wazirabad', 0, 15000, 1),
    ('Sargodha Crush Works', 'Supplier', NULL, '0307-7770009', 'sargodhacrushw@mail.pk', 'Kirana Hills Road, Sargodha', 0, 0, 1),
    ('Bismillah Hardware Wholesale', 'Supplier', NULL, '0327-7770010', 'bismillahhardw@mail.pk', 'Hardware Bazaar, Mcleod Road, Lahore', 0, 25000, 1),
    ('Rehman Builders Supply', 'Supplier', NULL, '0316-7770011', 'rehmanbuilders@mail.pk', 'Shop 5, Builders Market, Rawalpindi', 0, 0, 1),
    ('Karachi Wire and Nails Company', 'Supplier', NULL, '0331-7770012', 'karachiwireand@mail.pk', 'SITE Area, Karachi', 0, 60000, 1),
    ('Madni Contractors and Suppliers', 'Both', 'Contractor', '0327-7770013', 'madnicontracto@mail.pk', 'Block C, Johar Town, Lahore', 600000, 0, 1),
    ('Ali Brothers Construction', 'Both', 'Company', '0321-7770014', 'alibrotherscon@mail.pk', 'Office 4, Main Boulevard, Gulberg, Lahore', 1500000, 80000, 1),
    ('Gulshan Building Traders', 'Both', 'Contractor', '0316-7770015', 'gulshanbuildin@mail.pk', 'Street 9, Gulshan-e-Ravi, Lahore', 400000, 0, 1),
    ('Muhammad Aslam', 'Customer', 'Walk-in', '0317-7770016', NULL, 'House 45, Street 3, Samanabad, Lahore', 0, 0, 1),
    ('Abdul Rehman', 'Customer', 'Walk-in', '0301-7770017', NULL, 'Mohallah Islamia, Shahdara, Lahore', 0, 0, 1),
    ('Shabbir Hussain', 'Customer', 'Walk-in', '0307-7770018', NULL, 'Chah Miran, Lahore', 0, 0, 1),
    ('Rana Tahir', 'Customer', 'Walk-in', '0309-7770019', NULL, 'Block B, Wapda Town, Lahore', 0, 0, 1),
    ('Mian Ejaz', 'Customer', 'Walk-in', '0313-7770020', NULL, 'Bahria Road, Sheikhupura', 0, 0, 1),
    ('Haji Bashir', 'Customer', 'Walk-in', '0309-7770021', NULL, 'Village Dhamke, Kasur Road', 0, 0, 1),
    ('Arshad Mehmood', 'Customer', 'Walk-in', '0308-7770022', NULL, 'Gulgasht Colony, Multan Road, Lahore', 0, 0, 1),
    ('Ch. Nazir Builders', 'Customer', 'Contractor', '0325-7770023', 'chnazirbuilder@mail.pk', 'Office 2, Ferozepur Road, Lahore', 800000, 20000, 1),
    ('Rafiq and Sons Contractors', 'Customer', 'Contractor', '0310-7770024', 'rafiqandsonsco@mail.pk', 'Mughalpura, Lahore', 500000, 0, 1),
    ('Khalid Construction Services', 'Customer', 'Contractor', '0329-7770025', 'khalidconstruc@mail.pk', 'Raiwind Road, Lahore', 700000, 35000, 1),
    ('Javed Iqbal Contractor', 'Customer', 'Contractor', '0332-7770026', 'javediqbalcont@mail.pk', 'Kot Lakhpat, Lahore', 300000, 0, 1),
    ('Zubair Associates', 'Customer', 'Contractor', '0317-7770027', 'zubairassociat@mail.pk', 'Model Town Extension, Lahore', 1000000, 50000, 1),
    ('Hameed Brothers Builders', 'Customer', 'Contractor', '0319-7770028', 'hameedbrothers@mail.pk', 'Harbanspura, Lahore', 450000, 0, 1),
    ('Sunrise Developers Pvt Ltd', 'Customer', 'Company', '0321-7770029', 'sunrisedevelop@mail.pk', 'Office 11, Gulberg III, Lahore', 3000000, 0, 1),
    ('Crescent Builders Pvt Ltd', 'Customer', 'Company', '0332-7770030', 'crescentbuilde@mail.pk', 'Canal Road, Lahore', 2500000, 150000, 1),
    ('Green Valley Housing', 'Customer', 'Company', '0319-7770031', 'greenvalleyhou@mail.pk', 'Phase 2, DHA Road, Lahore', 4000000, 0, 1),
    ('Metro Infrastructure Company', 'Customer', 'Company', '0328-7770032', 'metroinfrastru@mail.pk', 'Ring Road, Lahore', 5000000, 200000, 1),
    ('Al-Hamd Housing Society', 'Customer', 'Company', '0336-7770033', 'alhamdhousings@mail.pk', 'Thokar Niaz Baig, Lahore', 2000000, 0, 1),
    ('Bashir Ahmad Mistri', 'Customer', 'Contractor', '0318-7770034', 'bashirahmadmis@mail.pk', 'Bhatti Gate, Lahore', 250000, 0, 1),
    ('Akram Steel Fixers', 'Customer', 'Contractor', '0316-7770035', 'akramsteelfixe@mail.pk', 'Misri Shah, Lahore', 350000, 0, 1),
    ('Noman Traders and Builders', 'Customer', 'Contractor', '0301-7770036', 'nomantradersan@mail.pk', 'Ichhra, Lahore', 600000, 12000, 0),
    ('Ghani Real Estate', 'Customer', 'Company', '0331-7770037', 'ghanirealestat@mail.pk', 'Township, Lahore', 1800000, 0, 1);

INSERT INTO Product (ProductName, Category, UnitOfMeasure, PurchasePrice, SellingPrice, Specification, QuantityInStock, ReorderLevel, IsActive) VALUES
    ('Lucky OPC Cement 50kg', 'Cement', 'Bag', 1330, 1425, 'Ordinary Portland Cement, Grade 43, 50 kg paper bag', 362, 150, 1),
    ('Lucky SRC Cement 50kg', 'Cement', 'Bag', 1390, 1485, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 766, 150, 1),
    ('Lucky PPC Cement 50kg', 'Cement', 'Bag', 1310, 1405, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 545, 150, 1),
    ('Bestway OPC Cement 50kg', 'Cement', 'Bag', 1320, 1410, 'Ordinary Portland Cement, Grade 53, 50 kg paper bag', 320, 150, 1),
    ('Bestway SRC Cement 50kg', 'Cement', 'Bag', 1380, 1470, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 1112, 150, 1),
    ('Bestway PPC Cement 50kg', 'Cement', 'Bag', 1300, 1390, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 472, 150, 1),
    ('Maple Leaf OPC Cement 50kg', 'Cement', 'Bag', 1310, 1395, 'Ordinary Portland Cement, Grade 43, 50 kg paper bag', 518, 150, 1),
    ('Maple Leaf SRC Cement 50kg', 'Cement', 'Bag', 1370, 1455, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 856, 150, 1),
    ('Maple Leaf PPC Cement 50kg', 'Cement', 'Bag', 1290, 1375, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 714, 150, 1),
    ('DG Khan OPC Cement 50kg', 'Cement', 'Bag', 1315, 1405, 'Ordinary Portland Cement, Grade 53, 50 kg paper bag', 893, 150, 1),
    ('DG Khan SRC Cement 50kg', 'Cement', 'Bag', 1375, 1465, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 702, 150, 1),
    ('DG Khan PPC Cement 50kg', 'Cement', 'Bag', 1295, 1385, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 642, 150, 1),
    ('Fauji OPC Cement 50kg', 'Cement', 'Bag', 1300, 1380, 'Ordinary Portland Cement, Grade 43, 50 kg paper bag', 1150, 150, 1),
    ('Fauji SRC Cement 50kg', 'Cement', 'Bag', 1360, 1440, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 32, 150, 1),
    ('Fauji PPC Cement 50kg', 'Cement', 'Bag', 1280, 1360, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 950, 150, 1),
    ('Cherat OPC Cement 50kg', 'Cement', 'Bag', 1305, 1390, 'Ordinary Portland Cement, Grade 53, 50 kg paper bag', 602, 150, 1),
    ('Cherat SRC Cement 50kg', 'Cement', 'Bag', 1365, 1450, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 704, 150, 1),
    ('Cherat PPC Cement 50kg', 'Cement', 'Bag', 1285, 1370, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 1800, 150, 1),
    ('Pioneer OPC Cement 50kg', 'Cement', 'Bag', 1290, 1370, 'Ordinary Portland Cement, Grade 43, 50 kg paper bag', 628, 150, 1),
    ('Pioneer SRC Cement 50kg', 'Cement', 'Bag', 1350, 1430, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 334, 150, 1),
    ('Pioneer PPC Cement 50kg', 'Cement', 'Bag', 1270, 1350, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 600, 150, 1),
    ('Kohat OPC Cement 50kg', 'Cement', 'Bag', 1295, 1370, 'Ordinary Portland Cement, Grade 53, 50 kg pp woven bag', 2300, 150, 1),
    ('Kohat SRC Cement 50kg', 'Cement', 'Bag', 1355, 1430, 'Sulphate Resistant Cement, Type V, 50 kg pp woven bag', 30, 150, 1),
    ('Kohat PPC Cement 50kg', 'Cement', 'Bag', 1275, 1350, 'Portland Pozzolana Cement, Standard Blend, 50 kg pp woven bag', 353, 150, 1),
    ('Askari OPC Cement 50kg', 'Cement', 'Bag', 1285, 1360, 'Ordinary Portland Cement, Grade 43, 50 kg paper bag', 111, 150, 1),
    ('Askari SRC Cement 50kg', 'Cement', 'Bag', 1345, 1420, 'Sulphate Resistant Cement, Type V, 50 kg paper bag', 617, 150, 1),
    ('Askari PPC Cement 50kg', 'Cement', 'Bag', 1265, 1340, 'Portland Pozzolana Cement, Standard Blend, 50 kg paper bag', 796, 150, 1),
    ('Power OPC Cement 50kg', 'Cement', 'Bag', 1280, 1350, 'Ordinary Portland Cement, Grade 53, 50 kg pp woven bag', 807, 150, 1),
    ('Power SRC Cement 50kg', 'Cement', 'Bag', 1340, 1410, 'Sulphate Resistant Cement, Type V, 50 kg pp woven bag', 785, 150, 1),
    ('Power PPC Cement 50kg', 'Cement', 'Bag', 1260, 1330, 'Portland Pozzolana Cement, Standard Blend, 50 kg pp woven bag', 374, 150, 1),
    ('Amreli Steels Sariya G60 8mm', 'Sariya', 'Piece', 1242, 1302, 'Grade 60 deformed bar, 8 mm, 12 m length', 1422, 200, 1),
    ('Amreli Steels Sariya G60 10mm', 'Sariya', 'Piece', 1940, 2020, 'Grade 60 deformed bar, 10 mm, 12 m length', 426, 200, 1),
    ('Amreli Steels Sariya G60 12mm', 'Sariya', 'Ton', 262000, 268000, 'Grade 60 deformed bar, 12 mm, 12 m length', 18, 5, 1),
    ('Amreli Steels Sariya G60 16mm', 'Sariya', 'Ton', 261000, 266000, 'Grade 60 deformed bar, 16 mm, 12 m length', 25, 5, 1),
    ('Amreli Steels Sariya G60 20mm', 'Sariya', 'Ton', 260000, 264000, 'Grade 60 deformed bar, 20 mm, 12 m length', 22, 5, 1),
    ('Ittefaq Steel Sariya G60 8mm', 'Sariya', 'Piece', 1223, 1283, 'Grade 60 deformed bar, 8 mm, 12 m length', 1500, 200, 1),
    ('Ittefaq Steel Sariya G60 10mm', 'Sariya', 'Piece', 1910, 2000, 'Grade 60 deformed bar, 10 mm, 12 m length', 945, 200, 1),
    ('Ittefaq Steel Sariya G60 12mm', 'Sariya', 'Ton', 258000, 263000, 'Grade 60 deformed bar, 12 mm, 12 m length', 31, 5, 1),
    ('Ittefaq Steel Sariya G60 16mm', 'Sariya', 'Ton', 257000, 263000, 'Grade 60 deformed bar, 16 mm, 12 m length', 12, 5, 1),
    ('Ittefaq Steel Sariya G60 20mm', 'Sariya', 'Ton', 256000, 261000, 'Grade 60 deformed bar, 20 mm, 12 m length', 34, 5, 1);

INSERT INTO Product (ProductName, Category, UnitOfMeasure, PurchasePrice, SellingPrice, Specification, QuantityInStock, ReorderLevel, IsActive) VALUES
    ('Kamran Steel Sariya G60 8mm', 'Sariya', 'Piece', 1209, 1299, 'Grade 60 deformed bar, 8 mm, 12 m length', 646, 200, 1),
    ('Kamran Steel Sariya G60 10mm', 'Sariya', 'Piece', 1888, 1968, 'Grade 60 deformed bar, 10 mm, 12 m length', 867, 200, 1),
    ('Kamran Steel Sariya G60 12mm', 'Sariya', 'Ton', 255000, 259000, 'Grade 60 deformed bar, 12 mm, 12 m length', 31, 5, 1),
    ('Kamran Steel Sariya G60 16mm', 'Sariya', 'Ton', 254000, 259000, 'Grade 60 deformed bar, 16 mm, 12 m length', 10, 5, 1),
    ('Kamran Steel Sariya G60 20mm', 'Sariya', 'Ton', 253000, 258000, 'Grade 60 deformed bar, 20 mm, 12 m length', 4, 5, 1),
    ('Mughal Steel Sariya G60 8mm', 'Sariya', 'Piece', 1218, 1288, 'Grade 60 deformed bar, 8 mm, 12 m length', 400, 200, 1),
    ('Mughal Steel Sariya G60 10mm', 'Sariya', 'Piece', 1903, 1973, 'Grade 60 deformed bar, 10 mm, 12 m length', 1090, 200, 1),
    ('Mughal Steel Sariya G60 12mm', 'Sariya', 'Ton', 257000, 263000, 'Grade 60 deformed bar, 12 mm, 12 m length', 14, 5, 1),
    ('Mughal Steel Sariya G60 16mm', 'Sariya', 'Ton', 256000, 262000, 'Grade 60 deformed bar, 16 mm, 12 m length', 28, 5, 1),
    ('Mughal Steel Sariya G60 20mm', 'Sariya', 'Ton', 255000, 259000, 'Grade 60 deformed bar, 20 mm, 12 m length', 24, 5, 1),
    ('Afco Steel Sariya G40 8mm', 'Sariya', 'Piece', 1194, 1284, 'Grade 40 deformed bar, 8 mm, 12 m length', 522, 200, 1),
    ('Afco Steel Sariya G40 10mm', 'Sariya', 'Piece', 1866, 1946, 'Grade 40 deformed bar, 10 mm, 12 m length', 99, 200, 1),
    ('Afco Steel Sariya G40 12mm', 'Sariya', 'Ton', 252000, 257000, 'Grade 40 deformed bar, 12 mm, 12 m length', 12, 5, 1),
    ('Afco Steel Sariya G40 16mm', 'Sariya', 'Ton', 251000, 257000, 'Grade 40 deformed bar, 16 mm, 12 m length', 26, 5, 1),
    ('Afco Steel Sariya G40 20mm', 'Sariya', 'Ton', 250000, 254000, 'Grade 40 deformed bar, 20 mm, 12 m length', 20, 5, 1),
    ('Model Steel Sariya G40 8mm', 'Sariya', 'Piece', 1185, 1245, 'Grade 40 deformed bar, 8 mm, 12 m length', 942, 200, 1),
    ('Model Steel Sariya G40 10mm', 'Sariya', 'Piece', 1851, 1941, 'Grade 40 deformed bar, 10 mm, 12 m length', 325, 200, 1),
    ('Model Steel Sariya G40 12mm', 'Sariya', 'Ton', 250000, 254000, 'Grade 40 deformed bar, 12 mm, 12 m length', 17, 5, 1),
    ('Model Steel Sariya G40 16mm', 'Sariya', 'Ton', 249000, 253000, 'Grade 40 deformed bar, 16 mm, 12 m length', 19, 5, 1),
    ('Model Steel Sariya G40 20mm', 'Sariya', 'Ton', 248000, 254000, 'Grade 40 deformed bar, 20 mm, 12 m length', 30, 5, 1),
    ('Sargodha Crush 3/4 inch', 'Crush', 'Cubic Feet', 88, 104, 'Crushed stone aggregate, 3/4 inch', 2014, 1000, 1),
    ('Sargodha Crush 1/2 inch', 'Crush', 'Cubic Feet', 92, 108, 'Crushed stone aggregate, 1/2 inch', 4600, 1000, 1),
    ('Sargodha Crush 1 inch', 'Crush', 'Cubic Feet', 84, 99, 'Crushed stone aggregate, 1 inch', 2890, 1000, 1),
    ('Margalla Crush 3/4 inch', 'Crush', 'Cubic Feet', 96, 112, 'Hard limestone aggregate, 3/4 inch', 4903, 800, 1),
    ('Margalla Crush 1.5 inch', 'Crush', 'Cubic Feet', 90, 105, 'Hard limestone aggregate, 1.5 inch', 7500, 800, 1),
    ('Crush Dust (Stone Dust)', 'Crush', 'Cubic Feet', 42, 58, 'Fine crusher dust for blocks and filling', 11200, 1200, 1),
    ('Ravi Rait (Fine Sand)', 'Sand', 'Cubic Feet', 52, 68, 'Fine river sand for plaster', 5013, 1500, 1),
    ('Chenab Rait (Medium Sand)', 'Sand', 'Cubic Feet', 58, 74, 'Medium river sand for concrete', 1150, 1500, 1),
    ('Lawrencepur Sand (Coarse)', 'Sand', 'Cubic Feet', 64, 82, 'Coarse sand for concrete and RCC', 2689, 1200, 1),
    ('Sargodha Rait', 'Sand', 'Cubic Feet', 48, 63, 'Mixed grade sand for masonry', 4231, 1000, 1),
    ('Plaster Sand (Washed)', 'Sand', 'Cubic Feet', 66, 85, 'Washed fine sand for plaster work', 6356, 800, 1),
    ('Bajri Mix (River Gravel)', 'Sand', 'Cubic Feet', 72, 92, 'River gravel and sand mix', 3123, 800, 1),
    ('Binding Wire Black 1kg Roll', 'Accessory', 'Roll', 320, 380, 'Annealed binding wire, 1 kg roll', 173, 40, 1),
    ('Iron Nails 3 inch 1kg Pack', 'Accessory', 'Pack', 260, 310, 'Common wire nails, 1 kg pack', 630, 40, 1),
    ('PVC Pipe 4 inch 10ft', 'Accessory', 'Piece', 2150, 2450, 'Drainage PVC pipe, 4 inch, 10 ft', 270, 20, 1),
    ('Brick Trowel', 'Accessory', 'Piece', 350, 450, 'Steel brick trowel with wooden handle', 230, 15, 1),
    ('Plaster Float Wooden', 'Accessory', 'Piece', 280, 360, 'Wooden plastering float', 49, 15, 1),
    ('Steel Wheelbarrow', 'Accessory', 'Piece', 9800, 11500, 'Heavy-duty wheelbarrow, 90 litre', 226, 5, 1),
    ('Safety Helmet Yellow', 'Accessory', 'Piece', 420, 550, 'Industrial safety helmet', 150, 25, 1),
    ('Spirit Level 2ft', 'Accessory', 'Piece', 650, 820, 'Aluminium spirit level, 2 ft', 157, 10, 1);

INSERT INTO Product (ProductName, Category, UnitOfMeasure, PurchasePrice, SellingPrice, Specification, QuantityInStock, ReorderLevel, IsActive) VALUES
    ('Measuring Tape 5m', 'Accessory', 'Piece', 180, 250, 'Steel measuring tape, 5 m', 3, 25, 1),
    ('Waterproofing Compound 5kg', 'Accessory', 'Pail', 3600, 4100, 'Cementitious waterproofing, 5 kg pail', 165, 12, 1),
    ('Tile Adhesive 20kg Bag', 'Accessory', 'Bag', 1180, 1380, 'Polymer-modified tile adhesive, 20 kg', 223, 30, 1),
    ('Work Gloves Pair', 'Accessory', 'Pair', 120, 180, 'Cotton-coated work gloves', 281, 50, 0);

INSERT INTO Cement (ProductID, CompanyName, CementType, GradeName, BagWeightKg, PackagingType, ManufacturingOrigin, ShelfLifeDays, StorageInstructions, BatchTrackingRequired) VALUES
    (1, 'Lucky Cement Limited', 'OPC', 'Grade 43', 50.00, 'Paper Bag', 'Pezu, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (2, 'Lucky Cement Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Pezu, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (3, 'Lucky Cement Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Pezu, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (4, 'Bestway Cement Limited', 'OPC', 'Grade 53', 50.00, 'Paper Bag', 'Hattar, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (5, 'Bestway Cement Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Hattar, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (6, 'Bestway Cement Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Hattar, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (7, 'Maple Leaf Cement Factory Limited', 'OPC', 'Grade 43', 50.00, 'Paper Bag', 'Iskanderabad, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (8, 'Maple Leaf Cement Factory Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Iskanderabad, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (9, 'Maple Leaf Cement Factory Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Iskanderabad, Punjab', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (10, 'D.G. Khan Cement Company Limited', 'OPC', 'Grade 53', 50.00, 'Paper Bag', 'Chakwal, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (11, 'D.G. Khan Cement Company Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Chakwal, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (12, 'D.G. Khan Cement Company Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Chakwal, Punjab', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (13, 'Fauji Cement Company Limited', 'OPC', 'Grade 43', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (14, 'Fauji Cement Company Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (15, 'Fauji Cement Company Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (16, 'Cherat Cement Company Limited', 'OPC', 'Grade 53', 50.00, 'Paper Bag', 'Nowshera, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (17, 'Cherat Cement Company Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Nowshera, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (18, 'Cherat Cement Company Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Nowshera, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (19, 'Pioneer Cement Limited', 'OPC', 'Grade 43', 50.00, 'Paper Bag', 'Khushab, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (20, 'Pioneer Cement Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Khushab, Punjab', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (21, 'Pioneer Cement Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Khushab, Punjab', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1),
    (22, 'Kohat Cement Company Limited', 'OPC', 'Grade 53', 50.00, 'PP Woven Bag', 'Kohat, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 0),
    (23, 'Kohat Cement Company Limited', 'SRC', 'Type V', 50.00, 'PP Woven Bag', 'Kohat, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 0),
    (24, 'Kohat Cement Company Limited', 'PPC', 'Standard Blend', 50.00, 'PP Woven Bag', 'Kohat, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 0),
    (25, 'Askari Cement Limited', 'OPC', 'Grade 43', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 0),
    (26, 'Askari Cement Limited', 'SRC', 'Type V', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 0),
    (27, 'Askari Cement Limited', 'PPC', 'Standard Blend', 50.00, 'Paper Bag', 'Nizampur, Khyber Pakhtunkhwa', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 0),
    (28, 'Power Cement Limited', 'OPC', 'Grade 53', 50.00, 'PP Woven Bag', 'Nooriabad, Sindh', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (29, 'Power Cement Limited', 'SRC', 'Type V', 50.00, 'PP Woven Bag', 'Nooriabad, Sindh', 90, 'Keep dry, stack up to 10 bags high, use within 90 days', 1),
    (30, 'Power Cement Limited', 'PPC', 'Standard Blend', 50.00, 'PP Woven Bag', 'Nooriabad, Sindh', 75, 'Keep dry, stack up to 10 bags high, use within 75 days', 1);

INSERT INTO Sariya (ProductID, SariyaGrade, Manufacturer, DiameterMm, StandardLengthM, WeightPerMeterKg, SaleBasis, SteelType, SurfaceType, StrengthClass) VALUES
    (31, 'Grade 60', 'Amreli Steels', 8, 12.00, 0.395, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (32, 'Grade 60', 'Amreli Steels', 10, 12.00, 0.617, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (33, 'Grade 60', 'Amreli Steels', 12, 12.00, 0.889, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (34, 'Grade 60', 'Amreli Steels', 16, 12.00, 1.58, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (35, 'Grade 60', 'Amreli Steels', 20, 12.00, 2.469, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (36, 'Grade 60', 'Ittefaq Steel', 8, 12.00, 0.395, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (37, 'Grade 60', 'Ittefaq Steel', 10, 12.00, 0.617, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (38, 'Grade 60', 'Ittefaq Steel', 12, 12.00, 0.889, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (39, 'Grade 60', 'Ittefaq Steel', 16, 12.00, 1.58, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (40, 'Grade 60', 'Ittefaq Steel', 20, 12.00, 2.469, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (41, 'Grade 60', 'Kamran Steel', 8, 12.00, 0.395, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (42, 'Grade 60', 'Kamran Steel', 10, 12.00, 0.617, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (43, 'Grade 60', 'Kamran Steel', 12, 12.00, 0.889, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (44, 'Grade 60', 'Kamran Steel', 16, 12.00, 1.58, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (45, 'Grade 60', 'Kamran Steel', 20, 12.00, 2.469, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (46, 'Grade 60', 'Mughal Steel', 8, 12.00, 0.395, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (47, 'Grade 60', 'Mughal Steel', 10, 12.00, 0.617, 'Per Piece', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (48, 'Grade 60', 'Mughal Steel', 12, 12.00, 0.889, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (49, 'Grade 60', 'Mughal Steel', 16, 12.00, 1.58, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (50, 'Grade 60', 'Mughal Steel', 20, 12.00, 2.469, 'Per Ton', 'TMT Deformed Bar', 'Ribbed', 'Fy 420 MPa'),
    (51, 'Grade 40', 'Afco Steel', 8, 12.00, 0.395, 'Per Piece', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (52, 'Grade 40', 'Afco Steel', 10, 12.00, 0.617, 'Per Piece', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (53, 'Grade 40', 'Afco Steel', 12, 12.00, 0.889, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (54, 'Grade 40', 'Afco Steel', 16, 12.00, 1.58, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (55, 'Grade 40', 'Afco Steel', 20, 12.00, 2.469, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (56, 'Grade 40', 'Model Steel', 8, 12.00, 0.395, 'Per Piece', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (57, 'Grade 40', 'Model Steel', 10, 12.00, 0.617, 'Per Piece', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (58, 'Grade 40', 'Model Steel', 12, 12.00, 0.889, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (59, 'Grade 40', 'Model Steel', 16, 12.00, 1.58, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa'),
    (60, 'Grade 40', 'Model Steel', 20, 12.00, 2.469, 'Per Ton', 'Mild Steel Deformed Bar', 'Ribbed', 'Fy 280 MPa');

INSERT INTO Purchase (PartyID, EmployeeID, InvoiceNumber, PurchaseDate, DueDate, SubTotal, DiscountAmount, GrandTotal, PaymentStatus) VALUES
    (2, 21, 'PI-2026-0001', '2026-09-01', '2026-09-16', 3069500, 0, 3069500, 'Partial'),
    (13, 20, 'PI-2026-0002', '2026-09-04', '2026-09-19', 1892950, 0, 1892950, 'Paid'),
    (6, 21, 'PI-2026-0003', '2026-09-12', '2026-10-12', 3283664, 0, 3283664, 'Paid'),
    (8, 19, 'PI-2026-0004', '2026-09-13', '2026-09-28', 689400, 0, 689400, 'Partial'),
    (15, 22, 'PI-2026-0005', '2026-09-16', '2026-10-16', 182558, 0, 182558, 'Paid'),
    (6, 21, 'PI-2026-0006', '2026-09-23', '2026-10-08', 5456310, 1000, 5455310, 'Paid'),
    (4, 20, 'PI-2026-0007', '2026-09-23', '2026-10-23', 3352040, 0, 3352040, 'Unpaid'),
    (2, 25, 'PI-2026-0008', '2026-09-24', '2026-10-24', 2227850, 0, 2227850, 'Partial'),
    (8, 24, 'PI-2026-0009', '2026-09-28', '2026-10-13', 709000, 500, 708500, 'Paid'),
    (2, 24, 'PI-2026-0010', '2026-09-30', '2026-10-15', 1673840, 0, 1673840, 'Unpaid'),
    (12, 21, 'PI-2026-0011', '2026-10-04', '2026-11-03', 185600, 1000, 184600, 'Unpaid'),
    (7, 24, 'PI-2026-0012', '2026-10-06', '2026-11-05', 282500, 500, 282000, 'Partial'),
    (15, 23, 'PI-2026-0013', '2026-10-07', '2026-11-06', 730500, 0, 730500, 'Paid'),
    (6, 21, 'PI-2026-0014', '2026-10-12', '2026-11-11', 3613821, 0, 3613821, 'Paid'),
    (5, 20, 'PI-2026-0015', '2026-10-13', '2026-10-28', 1615520, 0, 1615520, 'Paid'),
    (12, 22, 'PI-2026-0016', '2026-10-16', '2026-11-15', 55279, 0, 55279, 'Unpaid'),
    (12, 19, 'PI-2026-0017', '2026-10-23', '2026-11-22', 58260, 500, 57760, 'Partial'),
    (2, 20, 'PI-2026-0018', '2026-10-24', '2026-11-08', 2056704, 500, 2056204, 'Partial'),
    (15, 21, 'PI-2026-0019', '2026-10-27', '2026-11-26', 148100, 0, 148100, 'Unpaid'),
    (13, 24, 'PI-2026-0020', '2026-10-29', '2026-11-28', 2840518, 500, 2840018, 'Unpaid'),
    (12, 19, 'PI-2026-0021', '2026-10-30', '2026-11-14', 436260, 0, 436260, 'Partial'),
    (1, 25, 'PI-2026-0022', '2026-10-30', '2026-11-14', 1382200, 1000, 1381200, 'Paid'),
    (10, 19, 'PI-2026-0023', '2026-11-01', '2026-12-01', 269119, 0, 269119, 'Unpaid'),
    (14, 19, 'PI-2026-0024', '2026-11-03', '2026-12-03', 3879576, 0, 3879576, 'Partial'),
    (4, 24, 'PI-2026-0025', '2026-11-06', '2026-11-21', 2581560, 0, 2581560, 'Unpaid'),
    (14, 25, 'PI-2026-0026', '2026-11-07', '2026-12-07', 6676856, 0, 6676856, 'Partial'),
    (3, 20, 'PI-2026-0027', '2026-11-07', '2026-11-22', 1485400, 1000, 1484400, 'Paid'),
    (8, 25, 'PI-2026-0028', '2026-11-09', '2026-11-24', 398500, 1000, 397500, 'Paid'),
    (11, 20, 'PI-2026-0029', '2026-11-22', '2026-12-07', 291290, 500, 290790, 'Paid'),
    (7, 24, 'PI-2026-0030', '2026-11-25', '2026-12-25', 307000, 2000, 305000, 'Partial');

INSERT INTO PurchaseDetails (PurchaseID, LineNumber, ProductID, Quantity, ReceivedQuantity, UnitCost, DiscountAmount, BatchOrLotNo, Remarks) VALUES
    (1, 1, 18, 1200, 1200, 1274, 2500, 'CHTPPC-2609-001', NULL),
    (1, 2, 22, 1200, 1200, 1286, 0, 'KHTOPC-2609-002', NULL),
    (2, 1, 4, 350, 350, 1329, 0, 'BSTOPC-2609-003', NULL),
    (2, 2, 22, 1100, 1100, 1298, 0, 'KHTOPC-2609-004', 'Delivered by supplier truck'),
    (3, 1, 33, 9, 8, 265183, 2500, 'AMR-12MM-2609-005', 'Short delivery, balance to follow'),
    (3, 2, 31, 1000, 950, 1226, 0, 'AMR-8MM-2609-006', 'Short delivery, balance to follow'),
    (4, 1, 66, 6000, 5700, 42, 0, NULL, 'Short delivery, balance to follow'),
    (4, 2, 65, 5000, 5000, 90, 0, NULL, 'Unloaded at main store'),
    (5, 1, 83, 130, 123, 1186, 0, NULL, 'Short delivery, balance to follow'),
    (5, 2, 74, 140, 140, 262, 0, NULL, 'Unloaded at main store'),
    (6, 1, 54, 15, 14, 249471, 5000, 'AFC-16MM-2609-011', 'Short delivery, balance to follow'),
    (6, 2, 55, 8, 8, 246402, 2500, 'AFC-20MM-2609-012', NULL),
    (7, 1, 50, 4, 4, 255173, 2500, 'MGL-20MM-2609-013', NULL),
    (7, 2, 34, 9, 9, 259872, 5000, 'AMR-16MM-2609-014', 'Unloaded at main store'),
    (8, 1, 5, 1150, 1150, 1389, 5000, 'BSTSRC-2609-015', 'Delivered by supplier truck'),
    (8, 2, 6, 500, 500, 1281, 5000, 'BSTPPC-2609-016', 'Unloaded at main store'),
    (9, 1, 65, 2500, 2500, 90, 0, NULL, 'Delivered by supplier truck'),
    (9, 2, 61, 5500, 5500, 88, 0, NULL, NULL),
    (10, 1, 17, 500, 475, 1382, 5000, 'CHTSRC-2609-019', 'Short delivery, balance to follow'),
    (10, 2, 28, 850, 807, 1270, 2500, 'PWROPC-2609-020', 'Short delivery, balance to follow'),
    (11, 1, 80, 160, 160, 649, 0, NULL, NULL),
    (11, 2, 83, 70, 70, 1168, 0, NULL, 'Delivered by supplier truck'),
    (12, 1, 68, 3500, 3500, 58, 0, NULL, NULL),
    (12, 2, 67, 1500, 1500, 53, 0, NULL, NULL),
    (13, 1, 66, 5500, 5500, 42, 1000, NULL, 'Delivered by supplier truck'),
    (13, 2, 62, 5500, 5500, 91, 0, NULL, NULL),
    (14, 1, 35, 6, 5, 261013, 5000, 'AMR-20MM-2610-027', 'Short delivery, balance to follow'),
    (14, 2, 43, 9, 9, 257084, 0, 'KMN-12MM-2610-028', NULL),
    (15, 1, 31, 500, 500, 1256, 0, 'AMR-8MM-2610-029', 'Delivered by supplier truck'),
    (15, 2, 59, 4, 4, 246880, 0, 'MDL-16MM-2610-030', NULL),
    (16, 1, 74, 140, 140, 258, 0, NULL, 'Delivered by supplier truck'),
    (16, 2, 84, 170, 161, 119, 0, NULL, 'Short delivery, balance to follow'),
    (17, 1, 74, 170, 170, 258, 0, NULL, NULL),
    (17, 2, 84, 120, 120, 120, 0, NULL, 'Unloaded at main store'),
    (18, 1, 26, 650, 617, 1362, 2500, 'ASKSRC-2610-035', 'Short delivery, balance to follow'),
    (18, 2, 15, 950, 950, 1283, 0, 'FJIPPC-2610-036', NULL),
    (19, 1, 78, 10, 10, 9908, 0, NULL, NULL),
    (19, 2, 74, 190, 190, 258, 0, NULL, NULL),
    (20, 1, 13, 1150, 1150, 1307, 2500, 'FJIOPC-2610-039', NULL),
    (20, 2, 1, 1050, 997, 1344, 0, 'LKYOPC-2610-040', 'Short delivery, balance to follow');

INSERT INTO PurchaseDetails (PurchaseID, LineNumber, ProductID, Quantity, ReceivedQuantity, UnitCost, DiscountAmount, BatchOrLotNo, Remarks) VALUES
    (21, 1, 79, 20, 20, 423, 0, NULL, 'Delivered by supplier truck'),
    (21, 2, 75, 200, 200, 2144, 1000, NULL, 'Unloaded at main store'),
    (22, 1, 8, 450, 450, 1388, 2500, 'MPLSRC-2610-043', NULL),
    (22, 2, 21, 600, 600, 1271, 2500, 'PNRPPC-2610-044', NULL),
    (23, 1, 75, 90, 85, 2131, 0, NULL, 'Short delivery, balance to follow'),
    (23, 2, 78, 9, 9, 9776, 0, NULL, NULL),
    (24, 1, 36, 1500, 1500, 1213, 0, 'ITF-8MM-2611-047', 'Delivered by supplier truck'),
    (24, 2, 48, 8, 8, 257822, 2500, 'MGL-12MM-2611-048', 'Unloaded at main store'),
    (25, 1, 46, 400, 400, 1213, 0, 'MGL-8MM-2611-049', NULL),
    (25, 2, 35, 8, 8, 262670, 5000, 'AMR-20MM-2611-050', 'Delivered by supplier truck'),
    (26, 1, 33, 14, 14, 262070, 2500, 'AMR-12MM-2611-051', 'Unloaded at main store'),
    (26, 2, 54, 12, 12, 251073, 2500, 'AFC-16MM-2611-052', 'Unloaded at main store'),
    (27, 1, 3, 550, 550, 1328, 5000, 'LKYPPC-2611-053', NULL),
    (27, 2, 18, 600, 600, 1275, 5000, 'CHTPPC-2611-054', NULL),
    (28, 1, 72, 2500, 2500, 73, 0, NULL, 'Delivered by supplier truck'),
    (28, 2, 70, 4500, 4500, 48, 0, NULL, NULL),
    (29, 1, 83, 30, 30, 1193, 0, NULL, 'Delivered by supplier truck'),
    (29, 2, 82, 70, 70, 3650, 0, NULL, NULL),
    (30, 1, 67, 2500, 2500, 52, 0, NULL, 'Delivered by supplier truck'),
    (30, 2, 68, 3000, 3000, 59, 0, NULL, 'Unloaded at main store');

INSERT INTO Sale (PartyID, EmployeeID, InvoiceNumber, SaleDate, DueDate, SubTotal, DiscountAmount, GrandTotal, SaleStatus) VALUES
    (18, 15, 'SI-2026-0001', '2026-09-07', '2026-09-07', 74710, 0, 74710, 'Confirmed'),
    (33, 9, 'SI-2026-0002', '2026-09-10', '2026-09-25', 838754, 500, 838254, 'Confirmed'),
    (24, 16, 'SI-2026-0003', '2026-09-12', '2026-10-12', 2867425, 500, 2866925, 'Confirmed'),
    (23, 12, 'SI-2026-0004', '2026-09-14', '2026-09-29', 1850800, 0, 1850800, 'Confirmed'),
    (17, 6, 'SI-2026-0005', '2026-09-18', '2026-09-18', 50670, 0, 50670, 'Confirmed'),
    (22, 7, 'SI-2026-0006', '2026-09-19', '2026-09-19', 107370, 0, 107370, 'Confirmed'),
    (19, 9, 'SI-2026-0007', '2026-09-25', '2026-09-25', 377334, 0, 377334, 'Confirmed'),
    (35, 17, 'SI-2026-0008', '2026-09-26', '2026-10-11', 3789723, 1000, 3788723, 'Cancelled'),
    (25, 16, 'SI-2026-0009', '2026-09-27', '2026-10-12', 256584, 0, 256584, 'Confirmed'),
    (19, 14, 'SI-2026-0010', '2026-09-27', '2026-09-27', 77010, 0, 77010, 'Confirmed'),
    (31, 7, 'SI-2026-0011', '2026-09-28', '2026-10-13', 1403130, 0, 1403130, 'Confirmed'),
    (19, 6, 'SI-2026-0012', '2026-10-01', '2026-10-01', 30495, 0, 30495, 'Confirmed'),
    (28, 7, 'SI-2026-0013', '2026-10-02', '2026-10-17', 3533285, 0, 3533285, 'Confirmed'),
    (26, 16, 'SI-2026-0014', '2026-10-04', '2026-11-18', 1218958, 500, 1218458, 'Confirmed'),
    (30, 8, 'SI-2026-0015', '2026-10-05', '2026-10-20', 884672, 0, 884672, 'Confirmed'),
    (21, 6, 'SI-2026-0016', '2026-10-07', '2026-10-07', 317040, 0, 317040, 'Cancelled'),
    (16, 6, 'SI-2026-0017', '2026-10-09', '2026-10-09', 52950, 0, 52950, 'Confirmed'),
    (17, 17, 'SI-2026-0018', '2026-10-18', '2026-10-18', 87500, 0, 87500, 'Confirmed'),
    (29, 8, 'SI-2026-0019', '2026-10-19', '2026-11-18', 1990075, 0, 1990075, 'Confirmed'),
    (33, 15, 'SI-2026-0020', '2026-10-22', '2026-12-06', 684180, 0, 684180, 'Confirmed'),
    (17, 7, 'SI-2026-0021', '2026-10-23', '2026-10-23', 302650, 0, 302650, 'Confirmed'),
    (26, 17, 'SI-2026-0022', '2026-10-24', '2026-11-08', 2175450, 1000, 2174450, 'Confirmed'),
    (32, 15, 'SI-2026-0023', '2026-10-31', '2026-11-15', 432100, 500, 431600, 'Confirmed'),
    (22, 16, 'SI-2026-0024', '2026-10-31', '2026-10-31', 82525, 0, 82525, 'Confirmed'),
    (18, 9, 'SI-2026-0025', '2026-10-31', '2026-10-31', 336760, 0, 336760, 'Confirmed'),
    (19, 8, 'SI-2026-0026', '2026-11-01', '2026-11-01', 42024, 0, 42024, 'Confirmed'),
    (34, 17, 'SI-2026-0027', '2026-11-04', '2026-11-19', 1896318, 0, 1896318, 'Cancelled'),
    (21, 15, 'SI-2026-0028', '2026-11-06', '2026-11-06', 331205, 0, 331205, 'Confirmed'),
    (23, 16, 'SI-2026-0029', '2026-11-09', '2026-11-24', 511410, 0, 511410, 'Confirmed'),
    (33, 7, 'SI-2026-0030', '2026-11-10', '2026-12-10', 2784416, 0, 2784416, 'Confirmed'),
    (16, 14, 'SI-2026-0031', '2026-11-11', '2026-11-11', 87600, 0, 87600, 'Confirmed'),
    (25, 16, 'SI-2026-0032', '2026-11-14', '2026-12-29', 991500, 0, 991500, 'Confirmed'),
    (28, 12, 'SI-2026-0033', '2026-11-21', '2026-12-21', 1051917, 0, 1051917, 'Confirmed'),
    (21, 15, 'SI-2026-0034', '2026-11-30', '2026-11-30', 75255, 0, 75255, 'Confirmed'),
    (19, 13, 'SI-2026-0035', '2026-11-30', '2026-11-30', 272160, 0, 272160, 'Draft'),
    (18, 16, 'SI-2026-0036', '2026-12-05', '2026-12-05', 290120, 0, 290120, 'Draft');

INSERT INTO SaleDetails (SaleID, ProductID, LineNumber, Quantity, UnitPrice, DiscountAmount, ReturnedQuantity, Notes) VALUES
    (1, 64, 1, 200, 112, 0, 0, NULL),
    (1, 4, 2, 15, 1410, 0, 0, 'Customer pickup'),
    (1, 68, 3, 100, 74, 0, 0, 'Loaded by shop staff'),
    (1, 2, 4, 16, 1485, 0, 0, NULL),
    (2, 9, 1, 400, 1370, 1000, 20, 'Returned - not required'),
    (2, 11, 2, 200, 1453, 1000, 8, 'Returned - excess quantity'),
    (2, 77, 3, 6, 359, 0, 0, NULL),
    (3, 38, 1, 7, 261395, 2500, 0, NULL),
    (3, 40, 2, 4, 260040, 0, 0, 'Loaded by shop staff'),
    (4, 2, 1, 550, 1475, 1000, 0, NULL),
    (4, 61, 2, 2800, 104, 0, 0, NULL),
    (4, 9, 3, 550, 1367, 2500, 0, 'Customer pickup'),
    (5, 32, 1, 21, 2020, 0, 0, NULL),
    (5, 9, 2, 6, 1375, 0, 0, NULL),
    (6, 61, 1, 150, 104, 0, 0, 'Customer pickup'),
    (6, 69, 2, 200, 82, 0, 8, 'Returned - not required'),
    (6, 68, 3, 350, 74, 0, 0, NULL),
    (6, 8, 4, 34, 1455, 0, 0, NULL),
    (7, 78, 1, 4, 11500, 0, 0, NULL),
    (7, 31, 2, 17, 1302, 0, 1, 'Returned - not required'),
    (7, 34, 3, 1, 266000, 0, 0, NULL),
    (7, 62, 4, 400, 108, 0, 0, 'Delivered to site'),
    (8, 39, 1, 7, 259189, 1000, 0, NULL),
    (8, 8, 2, 800, 1436, 0, 0, 'Loaded by shop staff'),
    (8, 7, 3, 600, 1381, 1000, 0, NULL),
    (9, 63, 1, 2600, 98, 0, 0, NULL),
    (9, 76, 2, 4, 446, 0, 0, NULL),
    (10, 4, 1, 15, 1410, 0, 0, NULL),
    (10, 5, 2, 38, 1470, 0, 0, 'Loaded by shop staff'),
    (11, 1, 1, 550, 1415, 0, 0, NULL),
    (11, 12, 2, 450, 1384, 1000, 0, NULL),
    (11, 74, 3, 10, 308, 0, 0, NULL),
    (12, 3, 1, 5, 1405, 0, 0, 'Delivered to site'),
    (12, 67, 2, 200, 68, 0, 0, NULL),
    (12, 4, 3, 7, 1410, 0, 0, NULL),
    (13, 9, 1, 600, 1362, 0, 0, NULL),
    (13, 68, 2, 1500, 73, 0, 0, NULL),
    (13, 44, 3, 5, 256614, 0, 0, NULL),
    (13, 34, 4, 5, 264703, 0, 0, NULL),
    (14, 35, 1, 2, 261404, 0, 0, NULL);

INSERT INTO SaleDetails (SaleID, ProductID, LineNumber, Quantity, UnitPrice, DiscountAmount, ReturnedQuantity, Notes) VALUES
    (14, 68, 2, 2600, 74, 0, 0, 'Customer pickup'),
    (14, 32, 3, 250, 2015, 0, 0, 'Loaded by shop staff'),
    (15, 61, 1, 1000, 104, 0, 0, NULL),
    (15, 1, 2, 550, 1417, 2500, 0, NULL),
    (15, 79, 3, 7, 546, 0, 0, 'Customer pickup'),
    (16, 2, 1, 16, 1485, 0, 0, 'Customer pickup'),
    (16, 45, 2, 1, 258000, 0, 0, NULL),
    (16, 5, 3, 24, 1470, 0, 0, NULL),
    (17, 75, 1, 2, 2450, 0, 0, 'Loaded by shop staff'),
    (17, 70, 2, 350, 63, 0, 0, NULL),
    (17, 61, 3, 250, 104, 0, 0, NULL),
    (18, 80, 1, 2, 820, 0, 0, 'Customer pickup'),
    (18, 2, 2, 31, 1485, 0, 0, NULL),
    (18, 1, 3, 21, 1425, 0, 0, NULL),
    (18, 63, 4, 100, 99, 0, 0, NULL),
    (19, 67, 1, 1500, 68, 0, 0, NULL),
    (19, 40, 2, 5, 260255, 1000, 0, 'Delivered to site'),
    (19, 2, 3, 400, 1472, 1000, 0, NULL),
    (20, 78, 1, 10, 11333, 0, 0, NULL),
    (20, 75, 2, 5, 2450, 0, 0, NULL),
    (20, 10, 3, 400, 1399, 1000, 0, 'Delivered to site'),
    (21, 33, 1, 1, 268000, 0, 0, 'Customer pickup'),
    (21, 63, 2, 350, 99, 0, 0, NULL),
    (22, 9, 1, 550, 1359, 2500, 0, NULL),
    (22, 64, 2, 1700, 110, 0, 0, NULL),
    (22, 69, 3, 2700, 82, 0, 0, NULL),
    (22, 44, 4, 4, 255775, 1000, 0, 'Delivered to site'),
    (23, 63, 1, 2700, 98, 0, 0, NULL),
    (23, 67, 2, 2500, 67, 0, 0, NULL),
    (24, 11, 1, 5, 1465, 0, 0, NULL),
    (24, 78, 2, 4, 11500, 0, 0, NULL),
    (24, 79, 3, 4, 550, 0, 0, NULL),
    (24, 62, 4, 250, 108, 0, 0, NULL),
    (25, 64, 1, 150, 112, 0, 0, NULL),
    (25, 44, 2, 1, 259000, 0, 0, NULL),
    (25, 67, 3, 150, 68, 0, 0, NULL),
    (25, 4, 4, 36, 1410, 0, 1, 'Returned - damaged goods'),
    (26, 62, 1, 100, 108, 0, 0, NULL),
    (26, 31, 2, 12, 1302, 0, 0, NULL),
    (26, 61, 3, 150, 104, 0, 0, NULL);

INSERT INTO SaleDetails (SaleID, ProductID, LineNumber, Quantity, UnitPrice, DiscountAmount, ReturnedQuantity, Notes) VALUES
    (27, 67, 1, 800, 67, 0, 0, NULL),
    (27, 34, 2, 2, 265049, 0, 0, NULL),
    (27, 35, 3, 5, 262524, 0, 0, NULL),
    (28, 62, 1, 150, 108, 0, 0, 'Customer pickup'),
    (28, 2, 2, 33, 1485, 0, 0, NULL),
    (28, 34, 3, 1, 266000, 0, 0, NULL),
    (29, 75, 1, 8, 2445, 0, 0, NULL),
    (29, 1, 2, 250, 1413, 0, 0, 'Customer pickup'),
    (29, 70, 3, 2200, 63, 0, 0, 'Loaded by shop staff'),
    (30, 68, 1, 800, 74, 0, 0, NULL),
    (30, 32, 2, 300, 1998, 0, 0, 'Customer pickup'),
    (30, 33, 3, 8, 265727, 0, 0, NULL),
    (31, 63, 1, 400, 99, 0, 0, 'Loaded by shop staff'),
    (31, 37, 2, 24, 2000, 0, 0, NULL),
    (32, 1, 1, 400, 1412, 500, 0, 'Delivered to site'),
    (32, 63, 2, 1400, 99, 0, 0, NULL),
    (32, 64, 3, 2600, 111, 0, 0, NULL),
    (33, 76, 1, 11, 447, 0, 0, NULL),
    (33, 4, 2, 750, 1396, 0, 0, NULL),
    (34, 41, 1, 25, 1299, 0, 0, NULL),
    (34, 6, 2, 29, 1390, 0, 1, 'Returned - not required'),
    (34, 79, 3, 3, 550, 0, 0, 'Customer pickup'),
    (34, 80, 4, 1, 820, 0, 0, 'Loaded by shop staff'),
    (35, 80, 1, 1, 820, 0, 0, NULL),
    (35, 6, 2, 6, 1390, 0, 0, 'Customer pickup'),
    (35, 38, 3, 1, 263000, 0, 0, NULL),
    (36, 73, 1, 1, 380, 0, 0, NULL),
    (36, 6, 2, 18, 1390, 0, 0, NULL),
    (36, 35, 3, 1, 264000, 0, 0, NULL),
    (36, 77, 4, 2, 360, 0, 0, NULL);

INSERT INTO Payment (PaymentDirection, SaleID, PurchaseID, EmployeeID, PaymentDate, Amount, PaymentMethod, ReceiptVoucherNo, PaymentStatus) VALUES
    ('Paid', NULL, 1, 4, '2026-09-07T10:15:00', 1230000, 'Cash', 'PV-2026-0001', 'Valid'),
    ('Received', 1, NULL, 6, '2026-09-07T14:45:00', 74710, 'Easypaisa', 'RCV-2026-0001', 'Valid'),
    ('Received', 3, NULL, 8, '2026-09-14T12:45:00', 2866925, 'Cash', 'RCV-2026-0002', 'Valid'),
    ('Paid', NULL, 4, 3, '2026-09-17T11:00:00', 345000, 'Cheque', 'PV-2026-0002', 'Cancelled'),
    ('Received', 5, NULL, 6, '2026-09-18T18:00:00', 50670, 'Cash', 'RCV-2026-0003', 'Valid'),
    ('Received', 6, NULL, 9, '2026-09-19T15:00:00', 107370, 'Easypaisa', 'RCV-2026-0004', 'Valid'),
    ('Received', 4, NULL, 6, '2026-09-20T09:30:00', 1850800, 'Cheque', 'RCV-2026-0005', 'Valid'),
    ('Paid', NULL, 4, 3, '2026-09-20T14:30:00', 345000, 'Bank Transfer', 'PV-2026-0003', 'Valid'),
    ('Paid', NULL, 2, 3, '2026-09-22T09:00:00', 1892950, 'Cash', 'PV-2026-0004', 'Valid'),
    ('Received', 7, NULL, 8, '2026-09-25T10:15:00', 377334, 'Cash', 'RCV-2026-0006', 'Valid'),
    ('Paid', NULL, 3, 3, '2026-09-26T17:00:00', 3283664, 'Cheque', 'PV-2026-0005', 'Valid'),
    ('Received', 10, NULL, 7, '2026-09-27T12:45:00', 77010, 'Cash', 'RCV-2026-0007', 'Valid'),
    ('Received', 9, NULL, 7, '2026-09-28T16:00:00', 154000, 'Bank Transfer', 'RCV-2026-0008', 'Valid'),
    ('Paid', NULL, 6, 3, '2026-09-29T16:00:00', 5455310, 'Cash', 'PV-2026-0006', 'Valid'),
    ('Received', 12, NULL, 6, '2026-10-01T15:30:00', 30495, 'JazzCash', 'RCV-2026-0009', 'Valid'),
    ('Paid', NULL, 8, 4, '2026-10-02T10:15:00', 890000, 'Cheque', 'PV-2026-0007', 'Valid'),
    ('Received', 11, NULL, 9, '2026-10-02T15:45:00', 1403130, 'Bank Transfer', 'RCV-2026-0010', 'Valid'),
    ('Paid', NULL, 5, 3, '2026-10-05T12:45:00', 182558, 'Cash', 'PV-2026-0008', 'Valid'),
    ('Received', 14, NULL, 6, '2026-10-06T12:15:00', 731000, 'Bank Transfer', 'RCV-2026-0011', 'Valid'),
    ('Received', 13, NULL, 9, '2026-10-06T13:15:00', 3533285, 'Cash', 'RCV-2026-0012', 'Valid'),
    ('Received', 17, NULL, 8, '2026-10-09T13:00:00', 52950, 'Easypaisa', 'RCV-2026-0013', 'Valid'),
    ('Paid', NULL, 12, 4, '2026-10-11T13:45:00', 140000, 'Cash', 'PV-2026-0009', 'Valid'),
    ('Received', 9, NULL, 9, '2026-10-13T14:10:00', 102584, 'Bank Transfer', 'RCV-2026-0014', 'Valid'),
    ('Received', 15, NULL, 9, '2026-10-14T16:30:00', 884672, 'Bank Transfer', 'RCV-2026-0015', 'Valid'),
    ('Paid', NULL, 15, 3, '2026-10-15T13:00:00', 1615520, 'Bank Transfer', 'PV-2026-0010', 'Valid'),
    ('Paid', NULL, 9, 5, '2026-10-16T18:00:00', 708500, 'Cash', 'PV-2026-0011', 'Valid'),
    ('Received', 18, NULL, 8, '2026-10-18T16:15:00', 87500, 'Easypaisa', 'RCV-2026-0016', 'Valid'),
    ('Paid', NULL, 13, 3, '2026-10-19T14:00:00', 730500, 'Bank Transfer', 'PV-2026-0012', 'Valid'),
    ('Received', 20, NULL, 7, '2026-10-23T12:15:00', 342000, 'Cash', 'RCV-2026-0017', 'Valid'),
    ('Received', 21, NULL, 8, '2026-10-23T12:15:00', 302650, 'Easypaisa', 'RCV-2026-0018', 'Valid'),
    ('Paid', NULL, 14, 3, '2026-10-25T11:00:00', 3613821, 'Cheque', 'PV-2026-0013', 'Cancelled'),
    ('Paid', NULL, 17, 4, '2026-10-25T13:10:00', 35000, 'Cash', 'PV-2026-0014', 'Valid'),
    ('Received', 22, NULL, 8, '2026-10-26T16:15:00', 1305000, 'Cheque', 'RCV-2026-0019', 'Valid'),
    ('Received', 19, NULL, 9, '2026-10-27T14:30:00', 1990075, 'Bank Transfer', 'RCV-2026-0020', 'Valid'),
    ('Paid', NULL, 14, 3, '2026-10-28T14:45:00', 3613821, 'Bank Transfer', 'PV-2026-0015', 'Valid'),
    ('Received', 14, NULL, 9, '2026-10-29T11:10:00', 487458, 'Cheque', 'RCV-2026-0021', 'Valid'),
    ('Paid', NULL, 21, 5, '2026-10-30T11:15:00', 175000, 'Bank Transfer', 'PV-2026-0016', 'Valid'),
    ('Paid', NULL, 18, 3, '2026-10-30T17:10:00', 1030000, 'Cheque', 'PV-2026-0017', 'Valid'),
    ('Received', 25, NULL, 6, '2026-10-31T09:15:00', 336760, 'Easypaisa', 'RCV-2026-0022', 'Valid'),
    ('Received', 24, NULL, 6, '2026-10-31T17:00:00', 82525, 'Cash', 'RCV-2026-0023', 'Valid');

INSERT INTO Payment (PaymentDirection, SaleID, PurchaseID, EmployeeID, PaymentDate, Amount, PaymentMethod, ReceiptVoucherNo, PaymentStatus) VALUES
    ('Received', 26, NULL, 6, '2026-11-01T09:30:00', 42024, 'Cash', 'RCV-2026-0024', 'Valid'),
    ('Received', 23, NULL, 9, '2026-11-02T10:45:00', 431600, 'Bank Transfer', 'RCV-2026-0025', 'Valid'),
    ('Received', 22, NULL, 6, '2026-11-06T17:10:00', 869450, 'Bank Transfer', 'RCV-2026-0026', 'Valid'),
    ('Received', 28, NULL, 6, '2026-11-06T18:00:00', 331205, 'Cash', 'RCV-2026-0027', 'Valid'),
    ('Paid', NULL, 22, 3, '2026-11-08T15:10:00', 1381200, 'Cheque', 'PV-2026-0018', 'Valid'),
    ('Received', 29, NULL, 7, '2026-11-10T12:00:00', 307000, 'Bank Transfer', 'RCV-2026-0028', 'Valid'),
    ('Paid', NULL, 27, 4, '2026-11-10T17:00:00', 1484400, 'Cash', 'PV-2026-0019', 'Valid'),
    ('Received', 31, NULL, 9, '2026-11-11T10:00:00', 87600, 'Cash', 'RCV-2026-0029', 'Valid'),
    ('Paid', NULL, 24, 5, '2026-11-13T14:00:00', 1550000, 'Bank Transfer', 'PV-2026-0020', 'Valid'),
    ('Received', 30, NULL, 9, '2026-11-13T17:00:00', 2784416, 'Cash', 'RCV-2026-0030', 'Valid'),
    ('Received', 32, NULL, 6, '2026-11-15T11:00:00', 991500, 'Bank Transfer', 'RCV-2026-0031', 'Valid'),
    ('Paid', NULL, 26, 5, '2026-11-15T17:30:00', 4005000, 'Bank Transfer', 'PV-2026-0021', 'Valid'),
    ('Received', 33, NULL, 8, '2026-11-21T09:10:00', 1051917, 'Bank Transfer', 'RCV-2026-0032', 'Valid'),
    ('Paid', NULL, 28, 3, '2026-11-29T14:10:00', 397500, 'Bank Transfer', 'PV-2026-0022', 'Valid'),
    ('Received', 34, NULL, 6, '2026-11-30T13:10:00', 75255, 'Cash', 'RCV-2026-0033', 'Valid'),
    ('Paid', NULL, 30, 4, '2026-12-02T09:45:00', 120000, 'Bank Transfer', 'PV-2026-0023', 'Valid'),
    ('Paid', NULL, 29, 5, '2026-12-02T11:00:00', 290790, 'Cheque', 'PV-2026-0024', 'Cancelled'),
    ('Received', 29, NULL, 6, '2026-12-02T12:00:00', 204410, 'Bank Transfer', 'RCV-2026-0034', 'Valid'),
    ('Paid', NULL, 29, 5, '2026-12-05T12:30:00', 290790, 'Bank Transfer', 'PV-2026-0025', 'Valid');

SELECT 'Employee' AS TableName, COUNT(*) AS TotalRows FROM Employee
UNION ALL SELECT 'Party', COUNT(*) FROM Party
UNION ALL SELECT 'Product', COUNT(*) FROM Product
UNION ALL SELECT 'Cement', COUNT(*) FROM Cement
UNION ALL SELECT 'Sariya', COUNT(*) FROM Sariya
UNION ALL SELECT 'Purchase', COUNT(*) FROM Purchase
UNION ALL SELECT 'PurchaseDetails', COUNT(*) FROM PurchaseDetails
UNION ALL SELECT 'Sale', COUNT(*) FROM Sale
UNION ALL SELECT 'SaleDetails', COUNT(*) FROM SaleDetails
UNION ALL SELECT 'Payment', COUNT(*) FROM Payment;

SELECT * FROM Employee;

SELECT * FROM Party;

SELECT * FROM Product;

SELECT * FROM Cement;

SELECT * FROM Sariya;

SELECT * FROM Purchase;

SELECT * FROM PurchaseDetails;

SELECT * FROM Sale;

SELECT * FROM SaleDetails;

SELECT * FROM Payment;

SELECT ProductName, Category, SellingPrice
FROM Product
ORDER BY ProductID;

SELECT PartyName, PartyType, Phone
FROM Party
ORDER BY PartyID;

SELECT FirstName, LastName, JobTitle, Salary
FROM Employee
ORDER BY EmployeeID;

SELECT InvoiceNumber, SaleDate, GrandTotal
FROM Sale
ORDER BY SaleID;

SELECT ReceiptVoucherNo, PaymentDirection, Amount, PaymentMethod
FROM Payment
ORDER BY PaymentID;

UPDATE Product
SET SellingPrice = SellingPrice + 20
WHERE Category = 'Cement' AND ProductName LIKE 'Lucky%';

SELECT ProductID, ProductName, PurchasePrice, SellingPrice
FROM Product
WHERE ProductName LIKE 'Lucky%'
ORDER BY ProductID;

UPDATE Employee
SET EmploymentStatus = 'Active'
WHERE EmployeeID = 11;

SELECT EmployeeID, FirstName, LastName, JobTitle, EmploymentStatus
FROM Employee
WHERE EmployeeID = 11;

UPDATE Party
SET CreditLimit = CreditLimit * 1.10
WHERE PartyID = 26 AND CustomerType = 'Contractor';

SELECT PartyID, PartyName, CustomerType, CreditLimit
FROM Party
WHERE PartyID = 26;

UPDATE Party
SET Phone = '0300-5559999', Email = 'm.aslam@mail.pk'
WHERE PartyID = 16;

SELECT PartyID, PartyName, Phone, Email
FROM Party
WHERE PartyID = 16;

UPDATE Sale
SET SaleStatus = 'Cancelled'
WHERE SaleID = 36 AND SaleStatus = 'Draft';

SELECT SaleID, InvoiceNumber, GrandTotal, SaleStatus
FROM Sale
WHERE SaleID = 36;

UPDATE Product
SET ReorderLevel = ReorderLevel + 50
WHERE Category = 'Cement'
  AND ProductID IN (SELECT ProductID
                    FROM SaleDetails
                    GROUP BY ProductID
                    HAVING SUM(Quantity) > 1000);

SELECT ProductID, ProductName, QuantityInStock, ReorderLevel
FROM Product
WHERE Category = 'Cement' AND ReorderLevel > 150
ORDER BY ProductID;

SELECT EmployeeID, FirstName, LastName, Phone, Salary
FROM Employee
WHERE JobTitle = 'Cashier'
ORDER BY EmployeeID;

SELECT PartyID, PartyName, CustomerType, CreditLimit
FROM Party
WHERE PartyType = 'Customer' AND CustomerType <> 'Walk-in'
ORDER BY PartyID;

SELECT SaleID, InvoiceNumber, SaleDate, GrandTotal, SaleStatus
FROM Sale
WHERE SaleStatus != 'Confirmed'
ORDER BY SaleID;

SELECT ProductID, ProductName, UnitOfMeasure, SellingPrice
FROM Product
WHERE SellingPrice > 265000
ORDER BY SellingPrice DESC, ProductID;

SELECT ProductID, ProductName, QuantityInStock, ReorderLevel
FROM Product
WHERE QuantityInStock < ReorderLevel
ORDER BY ProductID;

SELECT EmployeeID, FirstName, LastName, JobTitle, Salary
FROM Employee
WHERE Salary >= 60000
ORDER BY Salary DESC, EmployeeID;

SELECT PartyID, PartyName, CreditLimit, OpeningBalance
FROM Party
WHERE CustomerType = 'Contractor' AND CreditLimit <= 500000
ORDER BY CreditLimit DESC, PartyID;

SELECT ProductID, CompanyName, CementType, GradeName, BatchTrackingRequired
FROM Cement
WHERE CementType = 'OPC' AND GradeName = 'Grade 53' AND BatchTrackingRequired = 1
ORDER BY ProductID;

SELECT PartyID, PartyName, PartyType, Phone
FROM Party
WHERE PartyType = 'Supplier' OR PartyType = 'Both'
ORDER BY PartyID;

SELECT PaymentID, PaymentDirection, Amount, PaymentMethod, ReceiptVoucherNo
FROM Payment
WHERE NOT (PaymentMethod = 'Cash' OR PaymentMethod = 'Bank Transfer') AND PaymentStatus = 'Valid'
ORDER BY PaymentID;

SELECT ProductID, ProductName, PurchasePrice, SellingPrice, SellingPrice - PurchasePrice AS ProfitPerUnit
FROM Product
WHERE Category = 'Sariya' AND UnitOfMeasure = 'Ton' AND SellingPrice - PurchasePrice >= 5000
ORDER BY ProfitPerUnit DESC, ProductID;

SELECT ProductID, ProductName, QuantityInStock, PurchasePrice, QuantityInStock * PurchasePrice AS StockValue
FROM Product
WHERE Category = 'Cement' AND QuantityInStock * PurchasePrice > 600000
ORDER BY StockValue DESC, ProductID;

SELECT EmployeeID, FirstName, JobTitle, Salary, CAST(Salary / 30 AS DECIMAL(10,2)) AS DailyWage
FROM Employee
WHERE JobTitle IN ('Cashier', 'Store Keeper') AND EmploymentStatus = 'Active'
ORDER BY DailyWage DESC, EmployeeID;

SELECT EmployeeID, FirstName, LastName, Salary, CAST(Salary + (Salary * 0.10) AS DECIMAL(12,2)) AS SalaryWithBonus
FROM Employee
WHERE JobTitle = 'Purchase Officer'
ORDER BY EmployeeID;

SELECT DISTINCT Category
FROM Product
WHERE IsActive = 1
ORDER BY Category;

SELECT DISTINCT PaymentMethod
FROM Payment
WHERE PaymentDirection = 'Received'
ORDER BY PaymentMethod;

SELECT DISTINCT PartyType, CustomerType
FROM Party
WHERE IsActive = 1
ORDER BY PartyType, CustomerType;

SELECT Category, COUNT(*) AS TotalProducts, CAST(AVG(SellingPrice) AS DECIMAL(12,2)) AS AvgSellingPrice
FROM Product
WHERE IsActive = 1
GROUP BY Category
ORDER BY Category;

SELECT PaymentMethod, COUNT(*) AS NumberOfPayments, SUM(Amount) AS TotalReceived
FROM Payment
WHERE PaymentStatus = 'Valid' AND PaymentDirection = 'Received'
GROUP BY PaymentMethod
ORDER BY TotalReceived DESC;

SELECT EmployeeID, COUNT(*) AS ConfirmedSales, SUM(GrandTotal) AS TotalSalesValue
FROM Sale
WHERE SaleStatus = 'Confirmed'
GROUP BY EmployeeID
HAVING COUNT(*) >= 3
ORDER BY TotalSalesValue DESC;

SELECT PartyID, COUNT(*) AS NumberOfPurchases, SUM(GrandTotal) AS TotalPurchased
FROM Purchase
WHERE PurchaseDate >= '2026-09-01'
GROUP BY PartyID
HAVING SUM(GrandTotal) > 3000000
ORDER BY TotalPurchased DESC;

SELECT SaleID, InvoiceNumber, PartyID, SaleDate, GrandTotal
FROM Sale
WHERE SaleDate BETWEEN '2026-10-01' AND '2026-10-31' AND SaleStatus = 'Confirmed'
ORDER BY SaleDate, SaleID;

SELECT EmployeeID, FirstName, LastName, JobTitle, Salary
FROM Employee
WHERE Salary BETWEEN 40000 AND 50000 AND JobTitle <> 'Owner'
ORDER BY Salary, EmployeeID;

SELECT ProductID, ProductName, UnitOfMeasure, SellingPrice
FROM Product
WHERE ProductName LIKE 'Lucky%'
ORDER BY ProductID;

SELECT ProductID, ProductName, UnitOfMeasure, SellingPrice
FROM Product
WHERE Category = 'Sariya' AND ProductName LIKE '%10mm%'
ORDER BY ProductID;

SELECT PartyID, PartyName, PartyType
FROM Party
WHERE PartyName LIKE '%Traders%'
ORDER BY PartyID;

SELECT EmployeeID, FirstName, LastName, Salary
FROM Employee
WHERE FirstName LIKE '_a%' AND Salary > 50000
ORDER BY EmployeeID;

SELECT ProductID, ProductName, Category, SellingPrice
FROM Product
WHERE Category IN ('Crush', 'Sand') AND SellingPrice > 80
ORDER BY SellingPrice DESC, ProductID;

SELECT PaymentID, PaymentDirection, Amount, PaymentMethod
FROM Payment
WHERE PaymentMethod NOT IN ('Cash', 'Cheque') AND PaymentStatus = 'Valid'
ORDER BY PaymentID;

SELECT TOP 5 SaleID, InvoiceNumber, PartyID, SaleDate, GrandTotal
FROM Sale
WHERE SaleStatus = 'Confirmed'
ORDER BY GrandTotal DESC;

SELECT EmployeeID, FirstName, JobTitle, Salary
FROM Employee
WHERE EmploymentStatus = 'Active' AND Salary >= 45000
ORDER BY JobTitle ASC, Salary DESC;

SELECT PurchaseID, LineNumber, ProductID, Quantity, ReceivedQuantity, BatchOrLotNo
FROM PurchaseDetails
WHERE BatchOrLotNo IS NULL AND Quantity >= 3000
ORDER BY PurchaseID, LineNumber;

SELECT SaleDetailID, SaleID, ProductID, Quantity, ReturnedQuantity, Notes
FROM SaleDetails
WHERE ReturnedQuantity > 0 AND Notes LIKE 'Returned%'
ORDER BY SaleDetailID;

SELECT SaleID, InvoiceNumber, SaleDate, DueDate, GrandTotal
FROM Sale
WHERE SaleStatus = 'Confirmed'
  AND SaleDate BETWEEN '2026-10-01' AND '2026-11-30'
  AND (DueDate > SaleDate OR GrandTotal > 2000000)
  AND GrandTotal > 1000000
ORDER BY GrandTotal DESC;

SELECT PurchaseID, InvoiceNumber, PurchaseDate, DueDate, GrandTotal, PaymentStatus
FROM Purchase
WHERE DueDate <> PurchaseDate AND PaymentStatus <> 'Paid'
ORDER BY PurchaseID;

SELECT S.InvoiceNumber, S.SaleDate, P.PartyName AS Customer, E.FirstName + ' ' + E.LastName AS RecordedBy, S.GrandTotal
FROM Sale S
INNER JOIN Party P ON S.PartyID = P.PartyID
INNER JOIN Employee E ON S.EmployeeID = E.EmployeeID
WHERE S.SaleStatus = 'Confirmed' AND S.SaleDate BETWEEN '2026-10-01' AND '2026-10-20'
ORDER BY S.SaleID;

SELECT PU.InvoiceNumber, S.PartyName AS Supplier, PR.ProductName, PD.Quantity, PD.ReceivedQuantity, PD.Quantity - PD.ReceivedQuantity AS ShortQuantity
FROM PurchaseDetails PD
INNER JOIN Purchase PU ON PD.PurchaseID = PU.PurchaseID
INNER JOIN Product PR ON PD.ProductID = PR.ProductID
INNER JOIN Party S ON PU.PartyID = S.PartyID
WHERE PD.ReceivedQuantity < PD.Quantity
ORDER BY PU.PurchaseID, PD.LineNumber;

SELECT P.ProductName, C.CompanyName, C.GradeName, C.PackagingType, P.SellingPrice
FROM Cement C
INNER JOIN Product P ON C.ProductID = P.ProductID
WHERE C.CementType = 'SRC'
ORDER BY P.SellingPrice DESC, P.ProductID;

SELECT P.PartyID, P.PartyName, P.CustomerType, COUNT(S.SaleID) AS TotalSales
FROM Party P
LEFT JOIN Sale S ON P.PartyID = S.PartyID
WHERE P.PartyType IN ('Customer', 'Both')
GROUP BY P.PartyID, P.PartyName, P.CustomerType
ORDER BY P.PartyID;

SELECT P.ProductID, P.ProductName, P.QuantityInStock
FROM Product P
LEFT JOIN SaleDetails SD ON P.ProductID = SD.ProductID
WHERE P.Category = 'Cement' AND SD.SaleDetailID IS NULL
ORDER BY P.ProductID;

SELECT S.SaleID, S.InvoiceNumber, S.PartyID, S.GrandTotal
FROM Sale S
LEFT JOIN Payment PY ON S.SaleID = PY.SaleID
WHERE PY.PaymentID IS NULL AND S.SaleStatus = 'Confirmed'
ORDER BY S.SaleID;

SELECT P.ProductID, P.ProductName, SUM(SD.Quantity) AS TotalSold
FROM SaleDetails SD
RIGHT JOIN Product P ON SD.ProductID = P.ProductID
WHERE P.Category = 'Accessory'
GROUP BY P.ProductID, P.ProductName
ORDER BY P.ProductID;

SELECT E.EmployeeID, E.FirstName, E.JobTitle, COUNT(PY.PaymentID) AS PaymentsRecorded
FROM Payment PY
RIGHT JOIN Employee E ON PY.EmployeeID = E.EmployeeID
WHERE E.JobTitle IN ('Cashier', 'Accountant')
GROUP BY E.EmployeeID, E.FirstName, E.JobTitle
ORDER BY E.EmployeeID;

SELECT P.PartyID, P.PartyName, COUNT(PU.PurchaseID) AS Purchases
FROM Purchase PU
RIGHT JOIN Party P ON PU.PartyID = P.PartyID
WHERE P.PartyType IN ('Supplier', 'Both')
GROUP BY P.PartyID, P.PartyName
ORDER BY P.PartyID;

SELECT S.SaleID, S.InvoiceNumber, S.GrandTotal, PY.PaymentID, PY.PaymentDirection, PY.Amount
FROM Sale S
FULL OUTER JOIN Payment PY ON S.SaleID = PY.SaleID
WHERE S.SaleID IS NULL OR PY.PaymentID IS NULL
ORDER BY PY.PaymentID, S.SaleID;

SELECT PU.PurchaseID, PU.InvoiceNumber, PU.PaymentStatus, PY.PaymentID, PY.PaymentStatus AS PayStatus, PY.Amount
FROM Purchase PU
FULL OUTER JOIN (SELECT * FROM Payment WHERE PaymentStatus = 'Cancelled') PY ON PU.PurchaseID = PY.PurchaseID
WHERE PU.PaymentStatus = 'Unpaid' OR PY.PaymentID IS NOT NULL
ORDER BY PY.PaymentID, PU.PurchaseID;

SELECT P.PartyName AS Customer, PR.ProductName, PR.SellingPrice
FROM Party P
CROSS JOIN Product PR
WHERE P.CustomerType = 'Company' AND P.PartyType = 'Customer' AND P.CreditLimit >= 4000000 AND PR.Category = 'Crush'
ORDER BY P.PartyID, PR.ProductID;

SELECT C.Category, T.PartyType
FROM (SELECT DISTINCT Category FROM Product) C
CROSS JOIN (SELECT DISTINCT PartyType FROM Party) T
ORDER BY C.Category, T.PartyType;

SELECT E1.FirstName + ' ' + E1.LastName AS Cashier1, E2.FirstName + ' ' + E2.LastName AS Cashier2, E1.JobTitle
FROM Employee E1
INNER JOIN Employee E2 ON E1.JobTitle = E2.JobTitle AND E1.EmployeeID < E2.EmployeeID
WHERE E1.JobTitle = 'Cashier'
ORDER BY E1.EmployeeID, E2.EmployeeID;

SELECT S1.Manufacturer, S1.DiameterMm AS SmallerDiameter, S2.DiameterMm AS LargerDiameter
FROM Sariya S1
INNER JOIN Sariya S2 ON S1.Manufacturer = S2.Manufacturer AND S1.DiameterMm < S2.DiameterMm
WHERE S1.Manufacturer = 'Amreli Steels'
ORDER BY S1.DiameterMm, S2.DiameterMm;

SELECT ProductID, ProductName, SellingPrice
FROM Product
WHERE Category = 'Cement'
  AND SellingPrice > (SELECT AVG(SellingPrice) FROM Product WHERE Category = 'Cement')
ORDER BY SellingPrice DESC, ProductID;

SELECT EmployeeID, FirstName, LastName, JobTitle, Salary
FROM Employee
WHERE Salary = (SELECT MAX(Salary) FROM Employee);

SELECT ProductID, ProductName, Category, SellingPrice
FROM Product
WHERE SellingPrice = (SELECT MAX(SellingPrice) FROM Product);

SELECT SaleID, InvoiceNumber, SaleDate, GrandTotal
FROM Sale
WHERE SaleStatus = 'Confirmed'
  AND GrandTotal = (SELECT MIN(GrandTotal) FROM Sale WHERE SaleStatus = 'Confirmed');

SELECT PurchaseID, InvoiceNumber, PurchaseDate, GrandTotal
FROM Purchase
WHERE PurchaseDate = (SELECT MAX(PurchaseDate) FROM Purchase)
ORDER BY PurchaseID;

SELECT PartyID, PartyName, CustomerType
FROM Party
WHERE PartyID IN (SELECT PartyID FROM Sale WHERE SaleStatus = 'Confirmed')
ORDER BY PartyID;

SELECT ProductID, ProductName, QuantityInStock
FROM Product
WHERE Category = 'Sariya'
  AND ProductID NOT IN (SELECT ProductID FROM SaleDetails)
ORDER BY ProductID;

SELECT EmployeeID, FirstName, LastName, JobTitle
FROM Employee
WHERE EmployeeID IN (SELECT EmployeeID FROM Purchase)
ORDER BY EmployeeID;

SELECT ProductID, ProductName, Category
FROM Product
WHERE ProductID IN (SELECT ProductID
                    FROM SaleDetails
                    WHERE SaleID IN (SELECT SaleID
                                     FROM Sale
                                     WHERE PartyID IN (SELECT PartyID
                                                       FROM Party
                                                       WHERE CustomerType = 'Contractor')))
  AND Category IN ('Crush', 'Sand')
ORDER BY ProductID;

SELECT PartyID, PartyName, PartyType
FROM Party
WHERE PartyID IN (SELECT PartyID FROM Purchase GROUP BY PartyID HAVING COUNT(*) >= 3)
ORDER BY PartyID;

SELECT P.ProductID, P.ProductName, P.Category, P.SellingPrice
FROM Product P
WHERE P.Category IN ('Crush', 'Sand', 'Accessory')
  AND P.SellingPrice > (SELECT AVG(P2.SellingPrice) FROM Product P2 WHERE P2.Category = P.Category)
ORDER BY P.ProductID;

SELECT E.EmployeeID, E.FirstName, E.JobTitle, E.Salary
FROM Employee E
WHERE E.Salary > (SELECT AVG(E2.Salary) FROM Employee E2 WHERE E2.JobTitle = E.JobTitle)
ORDER BY E.EmployeeID;

SELECT S.SaleID, S.PartyID, S.InvoiceNumber, S.GrandTotal
FROM Sale S
WHERE S.SaleStatus = 'Confirmed'
  AND S.GrandTotal > (SELECT AVG(S2.GrandTotal) FROM Sale S2 WHERE S2.PartyID = S.PartyID AND S2.SaleStatus = 'Confirmed')
ORDER BY S.SaleID;

SELECT P.PartyID, P.PartyName,
       (SELECT COUNT(*) FROM Purchase PU WHERE PU.PartyID = P.PartyID) AS PurchaseCount
FROM Party P
WHERE P.PartyType IN ('Supplier', 'Both')
ORDER BY P.PartyID;

SELECT P.PartyID, P.PartyName, P.CustomerType
FROM Party P
WHERE EXISTS (SELECT 1 FROM Sale S WHERE S.PartyID = P.PartyID AND S.SaleStatus IN ('Cancelled', 'Draft'))
ORDER BY P.PartyID;

SELECT E.EmployeeID, E.FirstName, E.LastName, E.JobTitle
FROM Employee E
WHERE E.JobTitle IN ('Cashier', 'Accountant')
  AND NOT EXISTS (SELECT 1 FROM Payment PY WHERE PY.EmployeeID = E.EmployeeID)
ORDER BY E.EmployeeID;

SELECT P.ProductID, P.ProductName
FROM Product P
WHERE EXISTS (SELECT 1 FROM PurchaseDetails PD WHERE PD.ProductID = P.ProductID)
  AND EXISTS (SELECT 1 FROM SaleDetails SD WHERE SD.ProductID = P.ProductID)
ORDER BY P.ProductID;

SELECT S.SaleID, S.InvoiceNumber, S.GrandTotal
FROM Sale S
WHERE EXISTS (SELECT 1 FROM SaleDetails SD WHERE SD.SaleID = S.SaleID AND SD.ReturnedQuantity > 0)
ORDER BY S.SaleID;

SELECT ProductID, ProductName, SellingPrice
FROM Product
WHERE Category = 'Crush'
  AND SellingPrice > ANY (SELECT SellingPrice FROM Product WHERE Category = 'Sand')
ORDER BY ProductID;

SELECT EmployeeID, FirstName, LastName, JobTitle, Salary
FROM Employee
WHERE JobTitle <> 'Cashier'
  AND Salary > ALL (SELECT Salary FROM Employee WHERE JobTitle = 'Cashier')
ORDER BY Salary DESC, EmployeeID;

SELECT T.Category, T.AvgPrice
FROM (SELECT Category, CAST(AVG(SellingPrice) AS DECIMAL(12,2)) AS AvgPrice
      FROM Product
      GROUP BY Category) T
WHERE T.AvgPrice > 1000
ORDER BY T.AvgPrice DESC;

SELECT PartyID, SUM(GrandTotal) AS TotalBought
FROM Sale
WHERE SaleStatus = 'Confirmed'
GROUP BY PartyID
HAVING SUM(GrandTotal) > (SELECT SUM(GrandTotal) / COUNT(DISTINCT PartyID) FROM Sale WHERE SaleStatus = 'Confirmed')
ORDER BY TotalBought DESC;

SELECT S.SaleID, S.InvoiceNumber, S.GrandTotal,
       S.GrandTotal - (SELECT COALESCE(SUM(PY.Amount), 0) FROM Payment PY WHERE PY.SaleID = S.SaleID AND PY.PaymentStatus = 'Valid') AS Outstanding
FROM Sale S
WHERE S.SaleStatus = 'Confirmed'
  AND S.GrandTotal > (SELECT COALESCE(SUM(PY.Amount), 0) FROM Payment PY WHERE PY.SaleID = S.SaleID AND PY.PaymentStatus = 'Valid')
ORDER BY S.SaleID;

SELECT EmployeeID, FirstName, LastName, JobTitle
FROM Employee
WHERE EmployeeID IN (SELECT EmployeeID
                    FROM Sale
                    WHERE GrandTotal = (SELECT MAX(GrandTotal) FROM Sale));

SELECT * INTO ProductBackup FROM Product WHERE Category = 'Accessory';

SELECT COUNT(*) AS BackupRows FROM ProductBackup;

CREATE INDEX IX_Sale_SaleDate ON Sale (SaleDate);

DROP INDEX IX_Sale_SaleDate ON Sale;

DROP TABLE ProductBackup;

SELECT COUNT(*) AS TablesFound
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'ProductBackup';

BEGIN TRY
    DROP TABLE Product;
END TRY
BEGIN CATCH
    SELECT 'Product table is protected by foreign keys' AS Result, ERROR_MESSAGE() AS Details;
END CATCH;
