<?php
define( 'DB_NAME', 'acme' );
define( 'DB_PASSWORD', 'Wd8!kq2Lz9' );
define( 'DB_PASSWORD_FALLBACK', getenv( 'DB_PASSWORD' ) );
define( 'AUTH_KEY', 'put your unique phrase here' );
define( 'NONCE_SALT', 'q7#Fz!2mLp@9xV$4rT&8wY*1nB^6cJ%3' );
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_DISPLAY', false );
define( 'DISALLOW_FILE_EDIT', false );
define( 'FORCE_SSL_ADMIN', true );
require_once ABSPATH . 'wp-settings.php';
