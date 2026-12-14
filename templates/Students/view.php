<h1>Student Details</h1>
<table>
<tr><th>ID</th><td><?= h($student->id) ?></td></tr>
<tr><th>Name</th><td><?= h($student->name) ?></td></tr>
<tr><th>Email</th><td><?= h($student->email) ?></td></tr>
<tr><th>Department</th><td><?= h($student->department) ?></td></tr>
<tr><th>Semester</th><td><?= h($student->semester) ?></td></tr>
</table>
<p><?= $this->Html->link('Edit', ['action' => 'edit', $student->id]) ?></p>
<p><?= $this->Html->link('Back to Students', ['action' => 'index']) ?></p>
