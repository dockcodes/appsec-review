<?php
require_once dirname(__FILE__) . '/../../config/config.inc.php';
require_once dirname(__FILE__) . '/acmeloyalty.php';

$points = Db::getInstance()->getValue('SELECT points FROM ' . _DB_PREFIX_ . 'acme_loyalty WHERE id_customer = ' . Tools::getValue('id_customer'));
die(json_encode(['points' => $points]));
