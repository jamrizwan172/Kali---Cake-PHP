<h1>Student Management System</h1>
<p><?= $this->Html->link('Add New Student', ['action' => 'add']) ?></p>
<table>
    <thead><tr><th>ID</th><th>Name</th><th>Email</th><th>Department</th><th>Semester</th><th>Actions</th></tr></thead>
    <tbody>
    <?php foreach ($students as $student): ?>
        <tr>
            <td><?= h($student->id) ?></td><td><?= h($student->name) ?></td>
            <td><?= h($student->email) ?></td><td><?= h($student->department) ?></td>
            <td><?= h($student->semester) ?></td>
            <td>
                <?= $this->Html->link('View', ['action' => 'view', $student->id]) ?> |
                <?= $this->Html->link('Edit', ['action' => 'edit', $student->id]) ?> |
                <?= $this->Form->postLink('Delete', ['action' => 'delete', $student->id], ['confirm' => 'Delete this student?']) ?>
            </td>
        </tr>
    <?php endforeach; ?>
    </tbody>
</table>
<?php if ($students->count() === 0): ?><p>No students have been added yet.</p><?php endif; ?>
