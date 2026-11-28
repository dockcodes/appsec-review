<?php

namespace app\models;

use yii\db\ActiveRecord;

class User extends ActiveRecord
{
    public function rules()
    {
        return [
            [['username', 'email'], 'required'],
            [['username', 'email', 'role'], 'safe'],
            [['bio', 'website'], 'safe'],
            ['role_id', 'exist', 'targetClass' => Role::class, 'targetAttribute' => 'id'],
            ['country_id', 'exist', 'targetClass' => Country::class, 'targetAttribute' => 'id'],
            [['tenant_id', 'balance'], 'integer'],
            ['role', 'in', 'range' => ['user', 'admin'], 'on' => 'admin'],
            [['!tenant_id'], 'integer'],
            ['bio', 'string', 'max' => 500],
        ];
    }
}
