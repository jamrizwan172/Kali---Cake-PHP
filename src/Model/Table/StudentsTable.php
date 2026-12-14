<?php
declare(strict_types=1);
namespace App\Model\Table;

use Cake\ORM\Table;
use Cake\Validation\Validator;

class StudentsTable extends Table
{
    public function initialize(array $config): void
    {
        parent::initialize($config);
        $this->setTable('students');
        $this->setDisplayField('name');
        $this->setPrimaryKey('id');
    }

    public function validationDefault(Validator $validator): Validator
    {
        $validator->scalar('name')->maxLength('name', 100)->requirePresence('name', 'create')->notEmptyString('name');
        $validator->email('email')->requirePresence('email', 'create')->notEmptyString('email');
        $validator->scalar('department')->maxLength('department', 100)->requirePresence('department', 'create')->notEmptyString('department');
        $validator->integer('semester')->range('semester', [1, 12])->requirePresence('semester', 'create')->notEmptyString('semester');
        return $validator;
    }
}
