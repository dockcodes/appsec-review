<?php
$databases['default']['default'] = [
  'database' => 'acme',
  'username' => 'acme',
  'password' => getenv('DB_PASSWORD'),
  'driver' => 'mysql',
];
$settings['hash_salt'] = 'vN3x9QpL2mK7wZ4rT8yB1cF6hJ0sD5aE';
$settings['hash_salt_file'] = file_get_contents('/etc/drupal/salt.txt');
$settings['update_free_access'] = TRUE;
$settings['rebuild_access'] = FALSE;
$config['system.logging']['error_level'] = 'verbose';
$settings['trusted_host_patterns'] = ['^portal\.acme\.example$'];
