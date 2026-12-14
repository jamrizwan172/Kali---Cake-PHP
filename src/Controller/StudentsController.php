<?php
declare(strict_types=1);
namespace App\Controller;

class StudentsController extends AppController
{
    public function index()
    {
        $students = $this->Students->find()->all();
        $this->set(compact('students'));
    }

    public function view($id = null)
    {
        $student = $this->Students->get($id);
        $this->set(compact('student'));
    }

    public function add()
    {
        $student = $this->Students->newEmptyEntity();
        if ($this->request->is('post')) {
            $student = $this->Students->patchEntity($student, $this->request->getData());
            if ($this->Students->save($student)) {
                $this->Flash->success('Student has been saved.');
                return $this->redirect(['action' => 'index']);
            }
            $this->Flash->error('Could not save student. Please try again.');
        }
        $this->set(compact('student'));
    }

    public function edit($id = null)
    {
        $student = $this->Students->get($id);
        if ($this->request->is(['patch', 'post', 'put'])) {
            $student = $this->Students->patchEntity($student, $this->request->getData());
            if ($this->Students->save($student)) {
                $this->Flash->success('Student has been updated.');
                return $this->redirect(['action' => 'index']);
            }
            $this->Flash->error('Could not update student. Please try again.');
        }
        $this->set(compact('student'));
    }

    public function delete($id = null)
    {
        $this->request->allowMethod(['post', 'delete']);
        $student = $this->Students->get($id);
        if ($this->Students->delete($student)) {
            $this->Flash->success('Student has been deleted.');
        } else {
            $this->Flash->error('Could not delete student.');
        }
        return $this->redirect(['action' => 'index']);
    }
}
