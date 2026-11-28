<?php

namespace app\models;

use yii\base\Model;

class SignupForm extends Model
{
    public $username;

    public function signup()
    {
        $user = new User();
        $user->setAttributes($this->attributes, false);
        $user->setAttributes(['username' => $this->username]);
        return $user->save();
    }
}
