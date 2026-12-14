<h1>Edit Student</h1>
<?= $this->Form->create($student) ?>
<?= $this->Form->control('name', ['label' => 'Student Name']) ?>
<?= $this->Form->control('email') ?>
<?= $this->Form->control('department') ?>
<?= $this->Form->control('semester', ['type' => 'number', 'min' => 1, 'max' => 12]) ?>
<?= $this->Form->button('Update Student') ?>
<?= $this->Form->end() ?>
<p><?= $this->Html->link('Back to Students', ['action' => 'index']) ?></p>
