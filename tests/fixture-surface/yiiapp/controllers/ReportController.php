<?php

namespace app\controllers;

use yii\filters\AccessControl;
use yii\web\Controller;

class ReportController extends Controller
{
    public function behaviors()
    {
        return ['access' => ['class' => AccessControl::class, 'rules' => [['allow' => true, 'roles' => ['@']]]]];
    }

    public function actionIndex()
    {
        return $this->render('index');
    }

    public function actionDownloadPdf($id)
    {
        return $this->asJson([]);
    }
}
