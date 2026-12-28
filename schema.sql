-- EDITED: lines marked 'EDIT' differ from the ERDPlus-generated SQL

-- EDIT: added, enables PostGIS so the geometry type exists
CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE BOROUGH
(
  Borough_code CHAR(9) NOT NULL,
  Borough_name VARCHAR(40) NOT NULL,
  PRIMARY KEY (Borough_code)
);

CREATE TABLE LSOA
(
  Lsoa21_code CHAR(9) NOT NULL,
  Lsoa21_name VARCHAR(40) NOT NULL,
  Geom geometry(MultiPolygon, 27700) NOT NULL,  -- EDIT: removed stray '(' after the type
  Imd_decile INT CHECK (Imd_decile BETWEEN 1 AND 10),  -- EDIT: NOT NULL removed (not loaded yet), CHECK added
  Avg_ptal NUMERIC(5,2),  -- EDIT: NOT NULL removed (PTAL not added yet)
  Borough_code CHAR(9) NOT NULL,
  PRIMARY KEY (Lsoa21_code),
  FOREIGN KEY (Borough_code) REFERENCES BOROUGH(Borough_code)
);

CREATE TABLE LSOA_POPULATION
(
  Year INT NOT NULL,
  Population INT NOT NULL CHECK (Population >= 0),  -- EDIT: CHECK added
  Lsoa21_code CHAR(9) NOT NULL,
  PRIMARY KEY (Year, Lsoa21_code),
  FOREIGN KEY (Lsoa21_code) REFERENCES LSOA(Lsoa21_code)
);

CREATE TABLE POSTCODE
(
  Postcode VARCHAR(8) NOT NULL,
  Date_terminated DATE,  -- EDIT: NOT NULL removed (live postcodes have no end date)
  Easting INT NOT NULL,
  Northing INT NOT NULL,
  Geom geometry(Point, 27700) NOT NULL,
  Lsoa21_code CHAR(9) NOT NULL,
  PRIMARY KEY (Postcode),
  FOREIGN KEY (Lsoa21_code) REFERENCES LSOA(Lsoa21_code)
);

CREATE TABLE SALE
(
  Transaction_id UUID NOT NULL,
  Price INT NOT NULL CHECK (Price > 0),  -- EDIT: CHECK added
  Sale_date DATE NOT NULL,
  Property_type CHAR(1) NOT NULL CHECK (Property_type IN ('D','S','T','F')),  -- EDIT: CHECK added
  New_build BOOLEAN NOT NULL,
  Tenure CHAR(1) NOT NULL CHECK (Tenure IN ('F','L')),  -- EDIT: CHECK added
  Postcode VARCHAR(8) NOT NULL,
  PRIMARY KEY (Transaction_id),
  FOREIGN KEY (Postcode) REFERENCES POSTCODE(Postcode)
);

CREATE TABLE RENT
(
  Month DATE NOT NULL,
  Property_type CHAR(1) NOT NULL CHECK (Property_type IN ('D','S','T','F')),  -- EDIT: CHECK added
  Avg_monthly_rent NUMERIC(8,2) NOT NULL CHECK (Avg_monthly_rent > 0),  -- EDIT: CHECK added
  Borough_code CHAR(9) NOT NULL,
  PRIMARY KEY (Month, Property_type, Borough_code),
  FOREIGN KEY (Borough_code) REFERENCES BOROUGH(Borough_code)
);

CREATE TABLE MORTGAGE_RATE
(
  Month DATE NOT NULL,
  Rate_2y_fixed_75ltv NUMERIC(5,2) NOT NULL CHECK (Rate_2y_fixed_75ltv > 0),  -- EDIT: CHECK added
  PRIMARY KEY (Month)
);

CREATE TABLE APP_USER
(
  User_id INT NOT NULL,
  Name VARCHAR(100) NOT NULL,
  Email VARCHAR(255) NOT NULL UNIQUE,  -- EDIT: UNIQUE added
  Date_joined DATE NOT NULL,
  PRIMARY KEY (User_id)
);

CREATE TABLE SAVED_SEARCH
(
  Search_id INT NOT NULL,
  Property_type CHAR(1) CHECK (Property_type IN ('D','S','T','F')),  -- EDIT: NOT NULL removed (NULL = any type), CHECK added
  Max_price INT NOT NULL CHECK (Max_price > 0),  -- EDIT: CHECK added
  Max_station_dist_m INT CHECK (Max_station_dist_m > 0),  -- EDIT: NOT NULL removed (NULL = no requirement), CHECK added
  Max_park_dist_m INT CHECK (Max_park_dist_m > 0),  -- EDIT: NOT NULL removed (NULL = no requirement), CHECK added
  Min_discount_pct NUMERIC(5,2) CHECK (Min_discount_pct BETWEEN 0 AND 100),  -- EDIT: NOT NULL removed (NULL = no requirement), CHECK added
  Is_active BOOLEAN NOT NULL DEFAULT TRUE,  -- EDIT: DEFAULT added
  Created_at DATE NOT NULL,
  User_id INT NOT NULL,
  Borough_code CHAR(9) NOT NULL,
  PRIMARY KEY (Search_id),
  FOREIGN KEY (User_id) REFERENCES APP_USER(User_id) ON DELETE CASCADE,  -- EDIT: ON DELETE CASCADE added
  FOREIGN KEY (Borough_code) REFERENCES BOROUGH(Borough_code)
);

CREATE TABLE EMAIL_TEMPLATE
(
  Template_id INT NOT NULL,
  Template_name VARCHAR(50) NOT NULL,
  Subject VARCHAR(200) NOT NULL,
  Body TEXT NOT NULL,
  PRIMARY KEY (Template_id)
);

CREATE TABLE NOTIFICATION
(
  Status VARCHAR(10) NOT NULL DEFAULT 'pending' CHECK (Status IN ('pending','sent','cancelled')),  -- EDIT: DEFAULT and CHECK added
  Message TEXT NOT NULL,
  Created_at TIMESTAMP NOT NULL DEFAULT now(),  -- EDIT: DEFAULT added
  Sent_at TIMESTAMP,  -- EDIT: NOT NULL removed (empty until sent)
  Search_id INT NOT NULL,
  Transaction_id UUID NOT NULL,
  Template_id INT NOT NULL,
  PRIMARY KEY (Search_id, Transaction_id),
  FOREIGN KEY (Search_id) REFERENCES SAVED_SEARCH(Search_id) ON DELETE CASCADE,  -- EDIT: ON DELETE CASCADE added
  FOREIGN KEY (Transaction_id) REFERENCES SALE(Transaction_id) ON DELETE CASCADE,  -- EDIT: ON DELETE CASCADE added (lets a D record delete a sale)
  FOREIGN KEY (Template_id) REFERENCES EMAIL_TEMPLATE(Template_id)
);

CREATE TABLE AUDIT_LOG
(
  Audit_id SERIAL NOT NULL,
  Table_name VARCHAR(50) NOT NULL,
  Operation CHAR(1) NOT NULL CHECK (Operation IN ('I','U','D')),  -- EDIT: CHECK added
  Record_id VARCHAR(50) NOT NULL,
  Old_values JSONB,  -- EDIT: NOT NULL removed (empty for inserts)
  New_values JSONB,  -- EDIT: NOT NULL removed (empty for deletes)
  Changed_at TIMESTAMP NOT NULL DEFAULT now(),  -- EDIT: DEFAULT added
  PRIMARY KEY (Audit_id)
);

CREATE TABLE CRIME_TYPE
(
  Crime_type_id INT NOT NULL,
  Name VARCHAR(40) NOT NULL,
  PRIMARY KEY (Crime_type_id)
);

CREATE TABLE CRIME
(
  Crime_id INT NOT NULL,
  Police_crime_id CHAR(64),  -- EDIT: NOT NULL removed (anti-social behaviour has no police ID)
  Month DATE NOT NULL,
  Force VARCHAR(3) NOT NULL,
  Geom geometry(Point, 27700) NOT NULL,
  Lsoa21_code CHAR(9) NOT NULL,
  Crime_type_id INT NOT NULL,
  PRIMARY KEY (Crime_id),
  FOREIGN KEY (Lsoa21_code) REFERENCES LSOA(Lsoa21_code),
  FOREIGN KEY (Crime_type_id) REFERENCES CRIME_TYPE(Crime_type_id)
);

CREATE TABLE STATION
(
  Station_id VARCHAR(12) NOT NULL,
  Name VARCHAR(50) NOT NULL,
  Fare_zones VARCHAR(30),  -- EDIT: NOT NULL removed (127 National Rail stations have none)
  Source VARCHAR(6) NOT NULL,
  Geom geometry(Point, 27700) NOT NULL,
  PRIMARY KEY (Station_id)
);

CREATE TABLE ELIZABETH_LINE_STATION
(
  Is_new_station BOOLEAN NOT NULL,
  Opened_date DATE NOT NULL,
  Station_id VARCHAR(12) NOT NULL,
  PRIMARY KEY (Station_id),
  FOREIGN KEY (Station_id) REFERENCES STATION(Station_id)
);

CREATE TABLE LINE
(
  Line_id VARCHAR(20) NOT NULL,
  Mode VARCHAR(20) NOT NULL,
  PRIMARY KEY (Line_id)
);

CREATE TABLE STATION_ENTRANCE
(
  Atco_code VARCHAR(12) NOT NULL,
  Stop_type CHAR(3) NOT NULL,
  Name VARCHAR(60) NOT NULL,
  Link_method VARCHAR(20) NOT NULL,
  Geom geometry(Point, 27700) NOT NULL,
  Station_id VARCHAR(12) NOT NULL,
  PRIMARY KEY (Atco_code),
  FOREIGN KEY (Station_id) REFERENCES STATION(Station_id)
);

CREATE TABLE GREEN_SPACE_FUNCTION
(
  Function_id INT NOT NULL,
  Name VARCHAR(50) NOT NULL,
  Counts_as_park BOOLEAN NOT NULL,
  PRIMARY KEY (Function_id)
);

CREATE TABLE GREEN_SPACE_SITE
(
  Site_id UUID NOT NULL,
  Name VARCHAR(100),  -- EDIT: NOT NULL removed (many sites unnamed)
  Alt_name VARCHAR(100),  -- EDIT: NOT NULL removed (mostly empty)
  Geom geometry(MultiPolygon, 27700) NOT NULL,
  Area_m2 NUMERIC(12,2) GENERATED ALWAYS AS (ST_Area(Geom)) STORED,  -- EDIT: now calculated from Geom
  Function_id INT NOT NULL,
  PRIMARY KEY (Site_id),
  FOREIGN KEY (Function_id) REFERENCES GREEN_SPACE_FUNCTION(Function_id)
);

CREATE TABLE ACCESS_POINT
(
  Access_id UUID NOT NULL,
  Access_type VARCHAR(30) NOT NULL,
  Geom geometry(Point, 27700) NOT NULL,
  Site_id UUID NOT NULL,
  PRIMARY KEY (Access_id),
  FOREIGN KEY (Site_id) REFERENCES GREEN_SPACE_SITE(Site_id)
);

CREATE TABLE SCHOOL
(
  Urn INT NOT NULL,
  Name VARCHAR(120) NOT NULL,
  Phase VARCHAR(20) NOT NULL,
  Type_group VARCHAR(40) NOT NULL,
  Type VARCHAR(50) NOT NULL,
  Is_state_mainstream BOOLEAN NOT NULL,
  -- EDIT: NOT NULL removed from the next 8 columns (gaps in the school data, 8 schools have no location)
  Low_age INT,
  High_age INT,
  Gender VARCHAR(15),
  Religious_character VARCHAR(40),
  Admissions_policy VARCHAR(20),
  Pupils INT,
  Postcode VARCHAR(8),
  Geom geometry(Point, 27700),
  Lsoa21_code CHAR(9) NOT NULL,
  PRIMARY KEY (Urn),
  FOREIGN KEY (Lsoa21_code) REFERENCES LSOA(Lsoa21_code)
);

CREATE TABLE KS2_RESULT
(
  Results_urn INT NOT NULL,
  Academic_year CHAR(7) NOT NULL,
  Pupils INT,  -- EDIT: NOT NULL removed
  Status VARCHAR(10) NOT NULL CHECK (Status IN ('published','SUPP','NE')),  -- EDIT: CHECK added
  -- EDIT: NOT NULL removed from the next 4 columns (suppressed results)
  Pct_rwm_expected NUMERIC(4,1),
  Pct_rwm_high NUMERIC(4,1),
  Read_avg_score NUMERIC(4,1),
  Maths_avg_score NUMERIC(4,1),
  Urn INT NOT NULL,
  PRIMARY KEY (Academic_year, Urn),
  FOREIGN KEY (Urn) REFERENCES SCHOOL(Urn)
);

CREATE TABLE KS4_RESULT
(
  Academic_year CHAR(7) NOT NULL,
  Results_urn INT NOT NULL,
  Pupils INT,  -- EDIT: NOT NULL removed
  Status VARCHAR(10) NOT NULL CHECK (Status IN ('published','SUPP','NE')),  -- EDIT: CHECK added
  -- EDIT: NOT NULL removed from the next 3 columns (suppressed results)
  Attainment8 NUMERIC(4,1),  -- EDIT: renamed from Attainments8 to match the file
  Pct_eng_maths_grade5plus NUMERIC(4,1),
  Ebacc_aps NUMERIC(4,2),
  Urn INT NOT NULL,
  PRIMARY KEY (Academic_year, Urn),
  FOREIGN KEY (Urn) REFERENCES SCHOOL(Urn)
);

CREATE TABLE SERVES
(
  Station_id VARCHAR(12) NOT NULL,
  Line_id VARCHAR(20) NOT NULL,
  PRIMARY KEY (Station_id, Line_id),
  FOREIGN KEY (Station_id) REFERENCES STATION(Station_id),
  FOREIGN KEY (Line_id) REFERENCES LINE(Line_id)
);
