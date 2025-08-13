Project Title
University Class Scheduling System (MySQL)

Description
A normalized relational database for managing colleges, departments, programs, courses, terms, instructors, rooms, time slots, section offerings, enrollments, and grades. Includes RBAC users/roles and room feature mapping. Demonstrates 1-1, 1-M, and M-M relationships with strict constraints.

How to Run / Import SQL

bash
Copy
Edit
# 1) Create and populate the database
mysql -u <USER> -p < university_class_scheduling.sql

# 2) Connect and verify
mysql -u <USER> -p
mysql> USE university_class_scheduling;
mysql> SHOW TABLES;
ERD (suggested)

Generate an ERD from the imported schema using tools like MySQL Workbench (Database → Reverse Engineer) and add a screenshot to this section.

Highlights

1-1: students ↔ student_profiles, enrollments ↔ grades

1-M: colleges → departments → programs → students; terms → sections; courses → sections

M-M: users ↔ roles, rooms ↔ features, instructors ↔ departments, students ↔ sections (via enrollments), courses ↔ course_prerequisites (self), sections ↔ instructors (co-teaching)

MySQL Version

Target: MySQL 8.0+ (uses enforced CHECK, ENUM, STRICT mode)
