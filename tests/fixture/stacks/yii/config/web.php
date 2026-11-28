<?php

$config = [
    'id' => 'basic',
    'components' => [
        'request' => [
            'cookieValidationKey' => 'f3K9xq2LmP7vT1wZ8rYb',
            'trustedHosts' => ['0.0.0.0/0'],
        ],
    ],
];

if (YII_ENV_DEV) {
    $config['modules']['debug'] = [
        'class' => 'yii\debug\Module',
        'allowedIPs' => ['*'],
    ];
    $config['modules']['gii'] = [
        'class' => 'yii\gii\Module',
        'allowedIPs' => ['127.0.0.1', '::1'],
    ];
}

return $config;
