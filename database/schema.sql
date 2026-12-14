CREATE TABLE IF NOT EXISTS students (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL,
    department VARCHAR(100) NOT NULL,
    semester INTEGER NOT NULL
);

INSERT INTO students (name, email, department, semester) VALUES
('Ayesha Khan', 'ayesha@example.com', 'Computer Science', 3),
('Ahmed Ali', 'ahmed@example.com', 'Information Technology', 2);
