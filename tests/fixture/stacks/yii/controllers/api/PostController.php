<?php

namespace app\controllers\api;

use yii\rest\ActiveController;
use yii\web\ForbiddenHttpException;

class PostController extends ActiveController
{
    public $modelClass = 'app\models\Post';

    public function checkAccess($action, $model = null, $params = [])
    {
        if ($model !== null && $model->user_id !== \Yii::$app->user->id) {
            throw new ForbiddenHttpException();
        }
    }
}
