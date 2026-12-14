# Student Management System - CakePHP MVC

> **Docker / CI / CD ready.** Quick start: `cp .env.example .env`, set `SECURITY_SALT`
> (`openssl rand -hex 32`), then
> `docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build -d`
> and open http://127.0.0.1:8080/students.
> Full guide (GitHub secrets, self-hosted runner, Kali deployment): **[docs/DEPLOYMENT_GUIDE.md](docs/DEPLOYMENT_GUIDE.md)**.

---

## Manual (non-Docker) setup

A simple CakePHP 5 MVC starter with student CRUD (Create, Read, Update, Delete).

## Requirements
- PHP 8.1+
- Composer
- SQLite PHP extension

## Run it
This ZIP contains the MVC application files, not the CakePHP framework itself.

1. In a terminal, create a fresh CakePHP app:
   `composer create-project --prefer-dist cakephp/app StudentManagement`
2. Copy the `src`, `templates`, and `config/routes.php` from this ZIP into the new `StudentManagement` folder.
3. In `StudentManagement/config/app_local.php`, set the `default` database connection to SQLite:

   ```php
   'default' => [
       'className' => \Cake\Database\Connection::class,
       'driver' => \Cake\Database\Driver\Sqlite::class,
       'database' => ROOT . DS . 'student_management.sqlite',
       'url' => env('DATABASE_URL', null),
   ],
   ```

   Keep the other settings already in that file.
4. Create the `students` table in the SQLite database using `database/schema.sql` (for example, with DB Browser for SQLite).
5. Run the server from inside the CakePHP app folder: `bin/cake server`
6. Open `http://localhost:8765/students`

## MVC
- Model: `src/Model/Table/StudentsTable.php` and `src/Model/Entity/Student.php`
- View: `templates/Students/`
- Controller: `src/Controller/StudentsController.php`

Features: list, view, add, edit and delete students. Fields: name, email, department and semester.
