<?php
require_once dirname(__FILE__) . '/../../config/config.inc.php';

if (!hash_equals(Tools::hash('acmeloyalty/cron'), (string) Tools::getValue('token'))) {
    die('Invalid token');
}
Db::getInstance()->execute('DELETE FROM `' . _DB_PREFIX_ . 'acme_loyalty_log` WHERE date_add < NOW() - INTERVAL 90 DAY');
