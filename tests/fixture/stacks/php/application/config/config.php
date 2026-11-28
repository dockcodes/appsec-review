<?php
defined('BASEPATH') OR exit('No direct script access allowed');

$config['csrf_protection'] = FALSE;
$config['csrf_exclude_uris'] = array('api/.*');
$config['csrf_regenerate'] = TRUE;
$config['global_xss_filtering'] = TRUE;
