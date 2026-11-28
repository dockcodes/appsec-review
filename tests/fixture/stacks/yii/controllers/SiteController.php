<?php

namespace app\controllers;

use app\models\Post;
use app\models\User;
use Yii;
use yii\web\Controller;

class SiteController extends Controller
{
    public $enableCsrfValidation = false;

    public function actionView()
    {
        $post = Post::findOne(Yii::$app->request->get('id'));
        $own = Post::findOne(['id' => (int) Yii::$app->request->get('id'), 'user_id' => Yii::$app->user->id]);
        $rows = Post::find()->where("status = '" . Yii::$app->request->get('status') . "'")->all();
        $sorted = Post::find()->orderBy([Yii::$app->request->get('sort') => SORT_ASC])->all();
        $byStatus = Post::find()->where(['status' => Yii::$app->request->get('status')])->all();
        $author = Yii::$app->user->id;
        $count = Yii::$app->db->createCommand("SELECT COUNT(*) FROM post WHERE author = $author")->queryScalar();
        $safe = Yii::$app->db->createCommand('SELECT COUNT(*) FROM post WHERE author = :a', [':a' => $author])->queryScalar();
        return $this->render(Yii::$app->request->get('view', 'index'), ['post' => $post, 'own' => $own, 'rows' => $rows]);
    }

    public function actionUpdate($id)
    {
        $model = User::findOne((int) $id);
        $model->load(Yii::$app->request->post());
        return $model->save();
    }

    public function actionImpersonate($id)
    {
        Yii::$app->user->switchIdentity(User::findOne((int) $id));
        return $this->render('index', ['sorted' => $sorted ?? null, 'byStatus' => $byStatus ?? null, 'count' => $count ?? 0, 'safe' => $safe ?? 0]);
    }
}
