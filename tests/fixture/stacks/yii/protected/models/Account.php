<?php

class Account extends CActiveRecord
{
    public function rules()
    {
        return array(
            array('username, role', 'safe'),
            array('username, email', 'safe'),
        );
    }

    public function search($status)
    {
        $criteria = new CDbCriteria;
        $criteria->condition = "status = '$status'";
        return new CActiveDataProvider($this, array('criteria' => $criteria));
    }
}
