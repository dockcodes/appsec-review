<?php
declare(strict_types=1);

namespace App\Controller;

class UsersController extends AppController
{
    public function edit($id = null)
    {
        $user = $this->Users->get($id);
        $this->Authorization->authorize($user);
        $user = $this->Users->patchEntity($user, $this->request->getData(), ['accessibleFields' => ['role' => true]]);
        $user = $this->Users->patchEntity($user, $this->request->getData(), ['fields' => ['name', 'email']]);
        $users = $this->Users->find()->where("username LIKE '%" . $this->request->getQuery('q') . "%'");
        $named = $this->Users->find()->where(['username LIKE' => '%' . $this->request->getQuery('q') . '%']);
        $this->set(compact('user', 'users', 'named'));
    }
}
