<?php

use Slim\Factory\AppFactory;

require __DIR__ . '/../vendor/autoload.php';

$app = AppFactory::create();
$app->addErrorMiddleware(true, true, true);
$app->addErrorMiddleware(getenv('APP_DEBUG') === '1', true, true);
$app->run();
