# MVC in this project

- **Model:** Handles student data and database operations. Files: `StudentsTable.php` and `Student.php`.
- **View:** The pages displayed in the browser. Files are inside `templates/Students/`.
- **Controller:** Receives requests, calls the model, and chooses the response. File: `StudentsController.php`.

## Example: adding a student
1. User opens the Add Student page.
2. Controller displays the form.
3. User fills the form and submits it.
4. Controller receives the data and asks the model to save it.
5. The database stores the student.
6. User is redirected to the student list.
