<?php
use yii\grid\GridView;
use yii\helpers\Html;
?>
<h1><?= $model->title ?></h1>
<p><?= Html::encode($model->summary) ?></p>
<?= Html::a($model->title, ['post/view', 'id' => $model->id]) ?>
<?= Html::a(Html::encode($model->title), ['post/view', 'id' => $model->id]) ?>
<?= $content ?>
<?= GridView::widget([
    'dataProvider' => $dataProvider,
    'columns' => [
        ['attribute' => 'bio', 'format' => 'raw'],
        ['attribute' => 'name', 'format' => 'text'],
        'created_at:datetime',
        'notes:raw',
    ],
]) ?>
