
-
/* ---------- SAFETY: DROP & CREATE DATABASE ---------- */

CREATE DATABASE university_class_scheduling
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE university_class_scheduling;

/* ---------- GLOBAL SQL MODES (optional but helpful) ---------- */
-- Ensure strict mode for better constraint enforcement
SET sql_mode = 'STRICT_ALL_TABLES,ONLY_FULL_GROUP_BY,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

/* =============================================================
   REFERENCE TABLES (ENUM-LIKE & RBAC)
   ============================================================= */

-- Roles for RBAC (Many-to-Many with users via user_roles)
CREATE TABLE roles (
  role_id       BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  role_name     VARCHAR(64) NOT NULL UNIQUE
) ENGINE=InnoDB COMMENT='RBAC Roles';

-- Users table for system logins (NOT necessarily students or instructors)
CREATE TABLE users (
  user_id       BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  email         VARCHAR(255) NOT NULL UNIQUE,
  password_hash CHAR(60) NOT NULL, -- e.g., bcrypt
  full_name     VARCHAR(150) NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Application users';

-- M-M bridge between users and roles
CREATE TABLE user_roles (
  user_id BIGINT UNSIGNED NOT NULL,
  role_id BIGINT UNSIGNED NOT NULL,
  assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_user_roles_user
    FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_user_roles_role
    FOREIGN KEY (role_id) REFERENCES roles(role_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Users to Roles mapping (M-M)';

-- Days of week reference (optional, for readability)
CREATE TABLE days_of_week (
  day_id  TINYINT UNSIGNED PRIMARY KEY,
  day_code CHAR(3) NOT NULL UNIQUE, -- MON, TUE, ...
  day_name VARCHAR(10) NOT NULL UNIQUE  -- Monday, ...
) ENGINE=InnoDB COMMENT='Reference for weekdays';

/* =============================================================
   INSTITUTIONAL STRUCTURE (College -> Department -> Program)
   ============================================================= */

CREATE TABLE colleges (
  college_id   BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  code         VARCHAR(16) NOT NULL UNIQUE,
  name         VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB COMMENT='Colleges/Faculties';

CREATE TABLE departments (
  department_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  college_id    BIGINT UNSIGNED NOT NULL,
  code          VARCHAR(16) NOT NULL,
  name          VARCHAR(150) NOT NULL,
  UNIQUE KEY uq_department_code_per_college (college_id, code),
  UNIQUE KEY uq_department_name_per_college (college_id, name),
  CONSTRAINT fk_departments_college
    FOREIGN KEY (college_id) REFERENCES colleges(college_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Departments within colleges';

CREATE TABLE programs (
  program_id    BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  department_id BIGINT UNSIGNED NOT NULL,
  code          VARCHAR(16) NOT NULL,
  name          VARCHAR(150) NOT NULL,
  level         ENUM('Undergraduate','Postgraduate','Doctoral') NOT NULL,
  UNIQUE KEY uq_program_code_per_dept (department_id, code),
  UNIQUE KEY uq_program_name_per_dept (department_id, name),
  CONSTRAINT fk_programs_department
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Academic programs under departments';

/* =============================================================
   PHYSICAL RESOURCES (Buildings, Rooms, Features)
   ============================================================= */

CREATE TABLE buildings (
  building_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  code        VARCHAR(16) NOT NULL UNIQUE,
  name        VARCHAR(150) NOT NULL UNIQUE
) ENGINE=InnoDB COMMENT='Campus buildings';

CREATE TABLE rooms (
  room_id     BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  building_id BIGINT UNSIGNED NOT NULL,
  room_code   VARCHAR(32) NOT NULL, -- e.g., B-101
  capacity    INT UNSIGNED NOT NULL,
  UNIQUE KEY uq_room_per_building (building_id, room_code),
  CONSTRAINT chk_room_capacity CHECK (capacity > 0),
  CONSTRAINT fk_rooms_building
    FOREIGN KEY (building_id) REFERENCES buildings(building_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Rooms within buildings';

CREATE TABLE features (
  feature_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  name       VARCHAR(100) NOT NULL UNIQUE -- e.g., Projector, Lab, Accessibility
) ENGINE=InnoDB COMMENT='Room features';

-- M-M room to feature
CREATE TABLE room_features (
  room_id    BIGINT UNSIGNED NOT NULL,
  feature_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (room_id, feature_id),
  CONSTRAINT fk_room_features_room
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_room_features_feature
    FOREIGN KEY (feature_id) REFERENCES features(feature_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Mapping rooms to features (M-M)';

/* =============================================================
   PEOPLE (Instructors, Students) & 1-1 Profiles
   ============================================================= */

CREATE TABLE instructors (
  instructor_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  department_id BIGINT UNSIGNED NOT NULL,
  employee_no   VARCHAR(32) NOT NULL UNIQUE,
  full_name     VARCHAR(150) NOT NULL,
  email         VARCHAR(255) NOT NULL UNIQUE,
  hire_date     DATE NOT NULL,
  rank          ENUM('Assistant','Associate','Full','Lecturer','Adjunct') NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT fk_instructors_department
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Instructors / Lecturers';

-- Allow cross-department affiliations (M-M)
CREATE TABLE instructor_departments (
  instructor_id BIGINT UNSIGNED NOT NULL,
  department_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (instructor_id, department_id),
  CONSTRAINT fk_instr_dept_instr
    FOREIGN KEY (instructor_id) REFERENCES instructors(instructor_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_instr_dept_dept
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Instructors affiliated with multiple departments';

CREATE TABLE students (
  student_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  program_id BIGINT UNSIGNED NOT NULL,
  student_no VARCHAR(32) NOT NULL UNIQUE,
  full_name  VARCHAR(150) NOT NULL,
  email      VARCHAR(255) NOT NULL UNIQUE,
  enrollment_year YEAR NOT NULL,
  status     ENUM('Active','Leave','Graduated','Dismissed') NOT NULL DEFAULT 'Active',
  CONSTRAINT fk_students_program
    FOREIGN KEY (program_id) REFERENCES programs(program_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Students';

-- 1-1 optional profile details for students
CREATE TABLE student_profiles (
  student_id BIGINT UNSIGNED PRIMARY KEY, -- 1-1 uses PK=FK
  date_of_birth DATE NULL,
  phone        VARCHAR(32) NULL,
  address      VARCHAR(255) NULL,
  emergency_contact VARCHAR(150) NULL,
  CONSTRAINT fk_student_profiles_student
    FOREIGN KEY (student_id) REFERENCES students(student_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='1-1 extended student profile';

/* =============================================================
   CURRICULUM (Courses, Prereqs) & TERMS / TIMESLOTS
   ============================================================= */

CREATE TABLE terms (
  term_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  code    VARCHAR(16) NOT NULL UNIQUE, -- e.g., 2025-FALL
  name    VARCHAR(64) NOT NULL,
  start_date DATE NOT NULL,
  end_date   DATE NOT NULL,
  CONSTRAINT chk_term_dates CHECK (start_date < end_date)
) ENGINE=InnoDB COMMENT='Academic terms/semesters';

CREATE TABLE courses (
  course_id     BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  department_id BIGINT UNSIGNED NOT NULL,
  code          VARCHAR(16) NOT NULL, -- e.g., CS101
  title         VARCHAR(200) NOT NULL,
  credits       DECIMAL(3,1) NOT NULL,
  level         ENUM('100','200','300','400','500','600') NOT NULL,
  description   TEXT NULL,
  UNIQUE KEY uq_course_code_per_dept (department_id, code),
  CONSTRAINT chk_course_credits CHECK (credits > 0.0 AND credits <= 30.0),
  CONSTRAINT fk_courses_department
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Course catalog';

-- Self-referencing M-M for prerequisites
CREATE TABLE course_prerequisites (
  course_id        BIGINT UNSIGNED NOT NULL,
  prerequisite_id  BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (course_id, prerequisite_id),
  CONSTRAINT fk_prereq_course
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_prereq_required
    FOREIGN KEY (prerequisite_id) REFERENCES courses(course_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_prereq_not_self CHECK (course_id <> prerequisite_id)
) ENGINE=InnoDB COMMENT='Course prerequisites (M-M self reference)';

-- Time slots describe weekly recurring meeting blocks
CREATE TABLE time_slots (
  time_slot_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  day_id       TINYINT UNSIGNED NOT NULL,      -- references days_of_week
  start_time   TIME NOT NULL,
  end_time     TIME NOT NULL,
  UNIQUE KEY uq_day_time (day_id, start_time, end_time),
  CONSTRAINT chk_times CHECK (start_time < end_time),
  CONSTRAINT fk_time_slots_day
    FOREIGN KEY (day_id) REFERENCES days_of_week(day_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Recurring weekly time slots';

/* =============================================================
   SECTIONS / SCHEDULING / ENROLLMENT
   ============================================================= */

-- Section represents an offering of a course in a term
CREATE TABLE sections (
  section_id  BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  course_id   BIGINT UNSIGNED NOT NULL,
  term_id     BIGINT UNSIGNED NOT NULL,
  section_no  VARCHAR(8) NOT NULL, -- e.g., A, B, 01
  capacity    INT UNSIGNED NOT NULL,
  primary_instructor_id BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_course_term_section (course_id, term_id, section_no),
  CONSTRAINT chk_section_capacity CHECK (capacity > 0),
  CONSTRAINT fk_sections_course
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_sections_term
    FOREIGN KEY (term_id) REFERENCES terms(term_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_sections_primary_instructor
    FOREIGN KEY (primary_instructor_id) REFERENCES instructors(instructor_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Course sections per term';

-- Allow multiple instructors (M-M) per section in addition to primary
CREATE TABLE section_instructors (
  section_id    BIGINT UNSIGNED NOT NULL,
  instructor_id BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (section_id, instructor_id),
  CONSTRAINT fk_sec_instr_section
    FOREIGN KEY (section_id) REFERENCES sections(section_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_sec_instr_instructor
    FOREIGN KEY (instructor_id) REFERENCES instructors(instructor_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Additional instructors for a section (M-M)';

-- Meeting patterns for a section (supports multiple days/rooms)
CREATE TABLE section_meetings (
  section_meeting_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  section_id   BIGINT UNSIGNED NOT NULL,
  time_slot_id BIGINT UNSIGNED NOT NULL,
  room_id      BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_section_timeslot (section_id, time_slot_id),
  CONSTRAINT fk_meetings_section
    FOREIGN KEY (section_id) REFERENCES sections(section_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_meetings_time_slot
    FOREIGN KEY (time_slot_id) REFERENCES time_slots(time_slot_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_meetings_room
    FOREIGN KEY (room_id) REFERENCES rooms(room_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Scheduled meetings of a section';

-- Enrollment (M-M between students and sections) with status
CREATE TABLE enrollments (
  enrollment_id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  student_id    BIGINT UNSIGNED NOT NULL,
  section_id    BIGINT UNSIGNED NOT NULL,
  status        ENUM('Enrolled','Waitlisted','Dropped') NOT NULL DEFAULT 'Enrolled',
  enrolled_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_student_section (student_id, section_id),
  CONSTRAINT fk_enroll_student
    FOREIGN KEY (student_id) REFERENCES students(student_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_enroll_section
    FOREIGN KEY (section_id) REFERENCES sections(section_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Student enrollments in sections (M-M)';

-- Simple transcript/grades table
CREATE TABLE grades (
  grade_id    BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  enrollment_id BIGINT UNSIGNED NOT NULL UNIQUE,
  letter_grade ENUM('A','B','C','D','F','I','W') NOT NULL,
  graded_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_grades_enrollment
    FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='Grades attached 1-1 to an enrollment';

/* =============================================================
   INDEXES (Performance helpers)
   ============================================================= */

CREATE INDEX idx_users_active ON users(is_active);
CREATE INDEX idx_students_program ON students(program_id);
CREATE INDEX idx_instructors_dept ON instructors(department_id);
CREATE INDEX idx_courses_dept ON courses(department_id);
CREATE INDEX idx_sections_term ON sections(term_id);
CREATE INDEX idx_enrollments_student ON enrollments(student_id);
CREATE INDEX idx_enrollments_section ON enrollments(section_id);
CREATE INDEX idx_section_meetings_room ON section_meetings(room_id);
CREATE INDEX idx_time_slots_day ON time_slots(day_id);

/* =============================================================
   SEED STATIC DATA (minimal, optional)
   ============================================================= */

INSERT INTO days_of_week (day_id, day_code, day_name) VALUES
 (1,'MON','Monday'), (2,'TUE','Tuesday'), (3,'WED','Wednesday'),
 (4,'THU','Thursday'), (5,'FRI','Friday'), (6,'SAT','Saturday'),
 (7,'SUN','Sunday');

/* =============================================================
   RELATIONSHIP SUMMARY
   - 1-1: students -> student_profiles (PK=FK), enrollments -> grades (unique FK)
   - 1-M: college -> departments -> programs -> students
           department -> courses, instructors
           term -> sections -> enrollments
   - M-M: users <-> roles, rooms <-> features, instructors <-> departments,
          students <-> sections (via enrollments),
          courses <-> prerequisites (self-reference),
          sections <-> instructors (co-teaching)
   ============================================================= */

-- END OF FILE
