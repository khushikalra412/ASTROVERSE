CREATE DATABASE IF NOT EXISTS AstroVerse;
USE AstroVerse;

DROP PROCEDURE IF EXISTS sp_register_user_for_event;
DROP PROCEDURE IF EXISTS sp_add_observation;
DROP PROCEDURE IF EXISTS sp_cursor_observation_summary;
DROP PROCEDURE IF EXISTS sp_cursor_event_capacity_report;
DROP FUNCTION IF EXISTS fn_event_available_seats;
DROP FUNCTION IF EXISTS fn_researcher_observation_count;
DROP TRIGGER IF EXISTS trg_event_registration_before_insert;
DROP TRIGGER IF EXISTS trg_event_capacity_before_update;

CREATE TABLE IF NOT EXISTS Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    user_role ENUM('Student','Researcher','Admin','Visitor') NOT NULL DEFAULT 'Visitor',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    account_status ENUM('Active','Inactive','Blocked') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Researchers (
    researcher_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    institution VARCHAR(150),
    qualification VARCHAR(100),
    specialization VARCHAR(150),
    biography TEXT,
    CONSTRAINT fk_researcher_user
        FOREIGN KEY (user_id) REFERENCES Users(user_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ResearchAreas (
    area_id INT AUTO_INCREMENT PRIMARY KEY,
    area_name VARCHAR(100) NOT NULL UNIQUE,
    area_description TEXT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ResearcherResearchAreas (
    researcher_id INT NOT NULL,
    area_id INT NOT NULL,
    experience_years TINYINT UNSIGNED DEFAULT 0,
    PRIMARY KEY (researcher_id, area_id),
    CONSTRAINT fk_rra_researcher
        FOREIGN KEY (researcher_id) REFERENCES Researchers(researcher_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_rra_area
        FOREIGN KEY (area_id) REFERENCES ResearchAreas(area_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS CelestialObjectTypes (
    type_id INT AUTO_INCREMENT PRIMARY KEY,
    type_name VARCHAR(60) NOT NULL UNIQUE,
    description TEXT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS CelestialObjects (
    object_id INT AUTO_INCREMENT PRIMARY KEY,
    type_id INT NOT NULL,
    object_name VARCHAR(120) NOT NULL,
    alternative_name VARCHAR(120),
    distance_light_years DECIMAL(18,4),
    discovery_year SMALLINT,
    description TEXT,
    CONSTRAINT uq_object_name UNIQUE (object_name),
    CONSTRAINT chk_object_distance CHECK (distance_light_years IS NULL OR distance_light_years >= 0),
    CONSTRAINT fk_object_type
        FOREIGN KEY (type_id) REFERENCES CelestialObjectTypes(type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Observatories (
    observatory_id INT AUTO_INCREMENT PRIMARY KEY,
    observatory_name VARCHAR(120) NOT NULL UNIQUE,
    location VARCHAR(180) NOT NULL,
    country VARCHAR(80),
    elevation_m DECIMAL(8,2),
    website VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Instruments (
    instrument_id INT AUTO_INCREMENT PRIMARY KEY,
    instrument_name VARCHAR(120) NOT NULL UNIQUE,
    instrument_type VARCHAR(80),
    manufacturer VARCHAR(100),
    details TEXT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS Observations (
    observation_id INT AUTO_INCREMENT PRIMARY KEY,
    researcher_id INT NOT NULL,
    object_id INT NOT NULL,
    observatory_id INT,
    observation_date DATETIME NOT NULL,
    duration_minutes INT UNSIGNED,
    findings TEXT,
    data_reference VARCHAR(255),
    CONSTRAINT fk_observation_researcher
        FOREIGN KEY (researcher_id) REFERENCES Researchers(researcher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_observation_object
        FOREIGN KEY (object_id) REFERENCES CelestialObjects(object_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_observation_observatory
        FOREIGN KEY (observatory_id) REFERENCES Observatories(observatory_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ObservationInstruments (
    observation_id INT NOT NULL,
    instrument_id INT NOT NULL,
    usage_notes VARCHAR(255),
    PRIMARY KEY (observation_id, instrument_id),
    CONSTRAINT fk_oi_observation
        FOREIGN KEY (observation_id) REFERENCES Observations(observation_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_oi_instrument
        FOREIGN KEY (instrument_id) REFERENCES Instruments(instrument_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS AstronomyEvents (
    event_id INT AUTO_INCREMENT PRIMARY KEY,
    event_title VARCHAR(150) NOT NULL,
    event_type ENUM('Webinar','Workshop','Conference','Skywatch','Other') NOT NULL DEFAULT 'Other',
    event_description TEXT,
    event_date DATETIME NOT NULL,
    end_date DATETIME,
    venue VARCHAR(180),
    capacity INT UNSIGNED NOT NULL,
    created_by INT,
    CONSTRAINT chk_event_dates CHECK (end_date IS NULL OR end_date >= event_date),
    CONSTRAINT fk_event_creator
        FOREIGN KEY (created_by) REFERENCES Users(user_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS EventRegistrations (
    registration_id INT AUTO_INCREMENT PRIMARY KEY,
    event_id INT NOT NULL,
    user_id INT NOT NULL,
    registration_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    attendance_status ENUM('Registered','Attended','Cancelled') NOT NULL DEFAULT 'Registered',
    CONSTRAINT uq_event_user UNIQUE (event_id, user_id),
    CONSTRAINT fk_registration_event
        FOREIGN KEY (event_id) REFERENCES AstronomyEvents(event_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_registration_user
        FOREIGN KEY (user_id) REFERENCES Users(user_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ResearchPapers (
    paper_id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(220) NOT NULL,
    abstract TEXT,
    publication_date DATE,
    journal_name VARCHAR(150),
    doi VARCHAR(120) UNIQUE,
    paper_url VARCHAR(255),
    uploaded_by INT,
    CONSTRAINT fk_paper_uploader
        FOREIGN KEY (uploaded_by) REFERENCES Users(user_id)
        ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS PaperAuthor (
    paper_id INT NOT NULL,
    researcher_id INT NOT NULL,
    author_order TINYINT UNSIGNED,
    PRIMARY KEY (paper_id, researcher_id),
    CONSTRAINT uq_paper_author_order UNIQUE (paper_id, author_order),
    CONSTRAINT fk_pa_paper
        FOREIGN KEY (paper_id) REFERENCES ResearchPapers(paper_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_pa_researcher
        FOREIGN KEY (researcher_id) REFERENCES Researchers(researcher_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE INDEX idx_observation_date ON Observations(observation_date);
CREATE INDEX idx_observation_object ON Observations(object_id);
CREATE INDEX idx_event_date ON AstronomyEvents(event_date);
CREATE INDEX idx_paper_date ON ResearchPapers(publication_date);

INSERT INTO Users (full_name, email, password_hash, phone, user_role)
VALUES
('Aarav Sharma','aarav@example.com','demo_hash_aarav','9000000001','Researcher'),
('Meera Verma','meera@example.com','demo_hash_meera','9000000002','Student'),
('Admin User','admin@astroverse.example','demo_hash_admin',NULL,'Admin')
ON DUPLICATE KEY UPDATE full_name = VALUES(full_name);

INSERT INTO Researchers (user_id, institution, qualification, specialization, biography)
SELECT user_id, 'AstroVerse Research Centre', 'M.Sc. Astronomy', 'Planetary Science',
       'Researcher profile for demonstration.'
FROM Users WHERE email = 'aarav@example.com'
ON DUPLICATE KEY UPDATE institution = VALUES(institution);

INSERT INTO ResearchAreas (area_name, area_description)
VALUES
('Planetary Science','Study of planets and planetary systems.'),
('Astrophysics','Physical properties and behaviour of celestial objects.'),
('Cosmology','Study of the origin and evolution of the universe.')
ON DUPLICATE KEY UPDATE area_description = VALUES(area_description);

INSERT INTO ResearcherResearchAreas (researcher_id, area_id, experience_years)
SELECT r.researcher_id, a.area_id, 3
FROM Researchers r
JOIN Users u ON u.user_id = r.user_id
JOIN ResearchAreas a ON a.area_name = 'Planetary Science'
WHERE u.email = 'aarav@example.com'
ON DUPLICATE KEY UPDATE experience_years = VALUES(experience_years);

INSERT INTO CelestialObjectTypes (type_name, description)
VALUES
('Planet','A celestial body orbiting a star.'),
('Star','A luminous sphere of plasma.'),
('Galaxy','A system of stars, gas, dust and dark matter.'),
('Moon','A natural satellite.')
ON DUPLICATE KEY UPDATE description = VALUES(description);

INSERT INTO CelestialObjects (type_id, object_name, alternative_name, distance_light_years, discovery_year, description)
SELECT type_id, 'Mars', 'The Red Planet', NULL, NULL, 'The fourth planet from the Sun.'
FROM CelestialObjectTypes WHERE type_name = 'Planet'
ON DUPLICATE KEY UPDATE description = VALUES(description);

INSERT INTO Observatories (observatory_name, location, country, elevation_m)
VALUES ('Demo Observatory','Ladakh','India',4500.00)
ON DUPLICATE KEY UPDATE location = VALUES(location);

INSERT INTO Instruments (instrument_name, instrument_type, manufacturer, details)
VALUES ('Demo Optical Telescope','Optical Telescope','Demo Manufacturer','Sample instrument for database testing.')
ON DUPLICATE KEY UPDATE instrument_type = VALUES(instrument_type);

INSERT INTO AstronomyEvents (event_title, event_type, event_description, event_date, end_date, venue, capacity, created_by)
SELECT 'Introduction to Planetary Science','Webinar','A sample AstroVerse event.',
       DATE_ADD(NOW(), INTERVAL 30 DAY), DATE_ADD(NOW(), INTERVAL 30 DAY) + INTERVAL 2 HOUR,
       'Online',100,user_id
FROM Users WHERE email = 'admin@astroverse.example'
AND NOT EXISTS (SELECT 1 FROM AstronomyEvents WHERE event_title = 'Introduction to Planetary Science');

INSERT INTO ResearchPapers (title, abstract, publication_date, journal_name, doi, paper_url, uploaded_by)
SELECT 'A Beginner Study of Mars','A sample research paper record.',
       CURDATE(),'AstroVerse Journal','10.0000/astroverse.demo.mars',
       'https://example.com/demo-paper',user_id
FROM Users WHERE email = 'aarav@example.com'
AND NOT EXISTS (SELECT 1 FROM ResearchPapers WHERE doi = '10.0000/astroverse.demo.mars');

DELIMITER $$

CREATE FUNCTION fn_event_available_seats(p_event_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_capacity INT DEFAULT 0;
    DECLARE v_registered INT DEFAULT 0;

    SELECT capacity INTO v_capacity
    FROM AstronomyEvents WHERE event_id = p_event_id;

    SELECT COUNT(*) INTO v_registered
    FROM EventRegistrations
    WHERE event_id = p_event_id AND attendance_status <> 'Cancelled';

    RETURN GREATEST(v_capacity - v_registered, 0);
END$$

CREATE FUNCTION fn_researcher_observation_count(p_researcher_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_count
    FROM Observations
    WHERE researcher_id = p_researcher_id;

    RETURN v_count;
END$$

CREATE TRIGGER trg_event_registration_before_insert
BEFORE INSERT ON EventRegistrations
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT DEFAULT 0;
    DECLARE v_registered INT DEFAULT 0;

    SELECT capacity INTO v_capacity
    FROM AstronomyEvents
    WHERE event_id = NEW.event_id;

    SELECT COUNT(*) INTO v_registered
    FROM EventRegistrations
    WHERE event_id = NEW.event_id
      AND attendance_status <> 'Cancelled';

    IF v_registered >= v_capacity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Event registration failed: event capacity is full.';
    END IF;
END$$

CREATE TRIGGER trg_event_capacity_before_update
BEFORE UPDATE ON AstronomyEvents
FOR EACH ROW
BEGIN
    DECLARE v_registered INT DEFAULT 0;

    SELECT COUNT(*) INTO v_registered
    FROM EventRegistrations
    WHERE event_id = OLD.event_id
      AND attendance_status <> 'Cancelled';

    IF NEW.capacity < v_registered THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Capacity cannot be lower than the current registrations.';
    END IF;
END$$

CREATE PROCEDURE sp_register_user_for_event(
    IN p_user_id INT,
    IN p_event_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    INSERT INTO EventRegistrations (event_id, user_id, attendance_status)
    VALUES (p_event_id, p_user_id, 'Registered');

    COMMIT;

    SELECT 'Registration successful.' AS message,
           fn_event_available_seats(p_event_id) AS seats_remaining;
END$$

CREATE PROCEDURE sp_add_observation(
    IN p_researcher_id INT,
    IN p_object_id INT,
    IN p_observatory_id INT,
    IN p_observation_date DATETIME,
    IN p_duration_minutes INT,
    IN p_findings TEXT
)
BEGIN
    INSERT INTO Observations
        (researcher_id, object_id, observatory_id, observation_date, duration_minutes, findings)
    VALUES
        (p_researcher_id, p_object_id, p_observatory_id,
         p_observation_date, p_duration_minutes, p_findings);

    SELECT LAST_INSERT_ID() AS new_observation_id,
           'Observation added successfully.' AS message;
END$$

CREATE PROCEDURE sp_cursor_observation_summary()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_observation_id INT;
    DECLARE v_researcher_name VARCHAR(100);
    DECLARE v_object_name VARCHAR(120);
    DECLARE v_observation_date DATETIME;

    DECLARE observation_cursor CURSOR FOR
        SELECT o.observation_id, u.full_name, c.object_name, o.observation_date
        FROM Observations o
        JOIN Researchers r ON r.researcher_id = o.researcher_id
        JOIN Users u ON u.user_id = r.user_id
        JOIN CelestialObjects c ON c.object_id = o.object_id
        ORDER BY o.observation_date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_observation_summary;
    CREATE TEMPORARY TABLE tmp_observation_summary (
        observation_id INT,
        researcher_name VARCHAR(100),
        celestial_object VARCHAR(120),
        observation_date DATETIME
    );

    OPEN observation_cursor;

    observation_loop: LOOP
        FETCH observation_cursor
        INTO v_observation_id, v_researcher_name, v_object_name, v_observation_date;

        IF v_done = 1 THEN
            LEAVE observation_loop;
        END IF;

        INSERT INTO tmp_observation_summary
        VALUES (v_observation_id, v_researcher_name, v_object_name, v_observation_date);
    END LOOP;

    CLOSE observation_cursor;

    SELECT * FROM tmp_observation_summary;
END$$

CREATE PROCEDURE sp_cursor_event_capacity_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_event_id INT;
    DECLARE v_event_title VARCHAR(150);
    DECLARE v_capacity INT;
    DECLARE v_registered INT;

    DECLARE event_cursor CURSOR FOR
        SELECT e.event_id, e.event_title, e.capacity,
               COUNT(er.registration_id)
        FROM AstronomyEvents e
        LEFT JOIN EventRegistrations er
          ON er.event_id = e.event_id
         AND er.attendance_status <> 'Cancelled'
        GROUP BY e.event_id, e.event_title, e.capacity
        ORDER BY e.event_date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    DROP TEMPORARY TABLE IF EXISTS tmp_event_capacity_report;
    CREATE TEMPORARY TABLE tmp_event_capacity_report (
        event_id INT,
        event_title VARCHAR(150),
        capacity INT,
        registered INT,
        available_seats INT
    );

    OPEN event_cursor;

    event_loop: LOOP
        FETCH event_cursor
        INTO v_event_id, v_event_title, v_capacity, v_registered;

        IF v_done = 1 THEN
            LEAVE event_loop;
        END IF;

        INSERT INTO tmp_event_capacity_report
        VALUES (v_event_id, v_event_title, v_capacity, v_registered,
                GREATEST(v_capacity - v_registered, 0));
    END LOOP;

    CLOSE event_cursor;

    SELECT * FROM tmp_event_capacity_report;
END$$

DELIMITER ;

SELECT * FROM Users;

SELECT r.researcher_id, u.full_name, u.email, r.institution, r.specialization
FROM Researchers r
JOIN Users u ON u.user_id = r.user_id;

SELECT c.object_name, t.type_name, c.distance_light_years
FROM CelestialObjects c
JOIN CelestialObjectTypes t ON t.type_id = c.type_id;

SELECT o.observation_id, u.full_name AS researcher,
       c.object_name, o.observation_date, o.findings
FROM Observations o
JOIN Researchers r ON r.researcher_id = o.researcher_id
JOIN Users u ON u.user_id = r.user_id
JOIN CelestialObjects c ON c.object_id = o.object_id;

SELECT event_id, event_title, capacity,
       fn_event_available_seats(event_id) AS available_seats
FROM AstronomyEvents;

SELECT r.researcher_id, u.full_name,
       fn_researcher_observation_count(r.researcher_id) AS observation_count
FROM Researchers r
JOIN Users u ON u.user_id = r.user_id;

SELECT p.title, u.full_name AS author, pa.author_order
FROM PaperAuthor pa
JOIN ResearchPapers p ON p.paper_id = pa.paper_id
JOIN Researchers r ON r.researcher_id = pa.researcher_id
JOIN Users u ON u.user_id = r.user_id
ORDER BY p.paper_id, pa.author_order;

CALL sp_cursor_observation_summary();
CALL sp_cursor_event_capacity_report();