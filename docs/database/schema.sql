-- Жоғарғы оқу орнының оқу процесін басқарудың автоматтандырылған ақпараттық жүйесі
-- Деректер қорының схемасы (PostgreSQL)
-- Кестелер ERD (docs/database/erd.png) және DFD деректер қоймаларымен (D1–D6) сәйкес:
--   D1 students, D2 teachers, D3 courses, D4 prerequisites, D5 registrations, D6 enrollments

DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS registrations;
DROP TABLE IF EXISTS prerequisites;
DROP TABLE IF EXISTS courses;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS teachers;

-- D2: оқытушылар (эдвайзерлер де осы кестеде, is_advisor = TRUE)
CREATE TABLE teachers (
    teacher_id  SERIAL       PRIMARY KEY,
    full_name   VARCHAR(100) NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE,
    is_advisor  BOOLEAN      NOT NULL DEFAULT FALSE
);

-- D1: студенттер (әр студенттің бір эдвайзері бар: teachers 1:N students)
CREATE TABLE students (
    student_id      SERIAL       PRIMARY KEY,
    full_name       VARCHAR(100) NOT NULL,
    email           VARCHAR(100) NOT NULL UNIQUE,
    enrollment_year INT          NOT NULL,
    max_credits     INT          NOT NULL DEFAULT 30,
    advisor_id      INT          NOT NULL REFERENCES teachers (teacher_id)
);

-- D3: пәндер каталогы (teachers 1:N courses)
CREATE TABLE courses (
    course_id   SERIAL       PRIMARY KEY,
    code        VARCHAR(10)  NOT NULL UNIQUE,
    title       VARCHAR(150) NOT NULL,
    credits     INT          NOT NULL CHECK (credits > 0),
    teacher_id  INT          NOT NULL REFERENCES teachers (teacher_id)
);

-- D4: пререквизиттер (courses M:N courses аралық кестесі)
CREATE TABLE prerequisites (
    course_id       INT NOT NULL REFERENCES courses (course_id),
    prerequisite_id INT NOT NULL REFERENCES courses (course_id),
    PRIMARY KEY (course_id, prerequisite_id),
    CHECK (course_id <> prerequisite_id)
);

-- D5: пәнге тіркелу өтінімдері (students 1:N registrations)
CREATE TABLE registrations (
    registration_id SERIAL       PRIMARY KEY,
    student_id      INT          NOT NULL REFERENCES students (student_id),
    semester        VARCHAR(20)  NOT NULL,
    status          VARCHAR(30)  NOT NULL DEFAULT 'күтуде'
                    CHECK (status IN ('күтуде', 'мақұлданды', 'қабылданбады')),
    submitted_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    advisor_comment VARCHAR(255)
);

-- D6: пәнге жазылулар және бағалар (registrations M:N courses аралық кестесі)
CREATE TABLE enrollments (
    enrollment_id   SERIAL       PRIMARY KEY,
    registration_id INT          NOT NULL REFERENCES registrations (registration_id),
    course_id       INT          NOT NULL REFERENCES courses (course_id),
    grade           NUMERIC(5,2) CHECK (grade BETWEEN 0 AND 100),
    UNIQUE (registration_id, course_id)
);

-- ---------------- Тестілік деректер ----------------
INSERT INTO teachers (full_name, email, is_advisor) VALUES
    ('Ахметов Ерлан Серікұлы',    'e.akhmetov@univ.kz',   TRUE),
    ('Сейітова Айгүл Маратқызы',  'a.seitova@univ.kz',    TRUE),
    ('Нұрланов Дәурен Болатұлы',  'd.nurlanov@univ.kz',   FALSE),
    ('Қасымова Жанар Әділқызы',   'zh.kassymova@univ.kz', FALSE);

INSERT INTO students (full_name, email, enrollment_year, max_credits, advisor_id) VALUES
    ('Әлиев Нұрсұлтан',  'n.aliyev@stud.univ.kz',     2023, 30, 1),
    ('Бекова Аружан',    'a.bekova@stud.univ.kz',     2023, 30, 1),
    ('Серікбаев Тимур',  't.serikbayev@stud.univ.kz', 2024, 30, 2),
    ('Жұмабаева Дана',   'd.zhumabayeva@stud.univ.kz', 2024, 25, 2),
    ('Оспанов Арман',    'a.ospanov@stud.univ.kz',    2025, 30, 1);

INSERT INTO courses (code, title, credits, teacher_id) VALUES
    ('IS101', 'Бағдарламалау негіздері',      5, 3),
    ('IS201', 'Деректер қоры',                5, 1),
    ('IS202', 'Веб-бағдарламалау',            5, 3),
    ('IS301', 'Ақпараттық жүйелерді жобалау', 5, 2),
    ('MA101', 'Дискретті математика',         5, 4);

INSERT INTO prerequisites (course_id, prerequisite_id) VALUES
    (2, 1),   -- Деректер қоры  <- Бағдарламалау негіздері
    (3, 1),   -- Веб-бағдарламалау <- Бағдарламалау негіздері
    (4, 2),   -- АЖ жобалау <- Деректер қоры
    (4, 3);   -- АЖ жобалау <- Веб-бағдарламалау

INSERT INTO registrations (student_id, semester, status, submitted_at, advisor_comment) VALUES
    (1, '2026-Күз', 'мақұлданды',   '2026-08-20 10:15', NULL),
    (2, '2026-Күз', 'мақұлданды',   '2026-08-21 09:40', NULL),
    (3, '2026-Күз', 'күтуде',       '2026-08-22 14:05', NULL),
    (4, '2026-Күз', 'қабылданбады', '2026-08-22 16:30', 'IS201 пререквизиті орындалмаған');

INSERT INTO enrollments (registration_id, course_id, grade) VALUES
    (1, 2, 88.00),
    (1, 3, 92.00),
    (2, 2, 70.50),
    (2, 5, 95.00),
    (3, 4, NULL);

-- ---------------- Сұраныстар ----------------

-- 1-сұраныс (4 кестенің JOIN-ы): студенттердің жазылған пәндері, оқытушысы, өтінім мәртебесі және бағасы
SELECT s.full_name  AS student,
       c.code       AS course_code,
       c.title      AS course_title,
       t.full_name  AS teacher,
       r.status     AS registration_status,
       e.grade
FROM enrollments e
JOIN registrations r ON r.registration_id = e.registration_id
JOIN students      s ON s.student_id      = r.student_id
JOIN courses       c ON c.course_id       = e.course_id
JOIN teachers      t ON t.teacher_id      = c.teacher_id
ORDER BY s.full_name, c.code;

-- 2-сұраныс (GROUP BY): әр пәнге жазылған студенттер саны және орташа баға
SELECT c.code                      AS course_code,
       c.title                     AS course_title,
       COUNT(e.enrollment_id)      AS students_count,
       ROUND(AVG(e.grade), 1)      AS avg_grade
FROM courses c
LEFT JOIN enrollments e ON e.course_id = c.course_id
GROUP BY c.course_id, c.code, c.title
ORDER BY students_count DESC, c.code;
