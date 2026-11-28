<?php
return [
    'backend' => ['frontName' => 'admin'],
    'crypt' => ['key' => getenv('MAGENTO_CRYPT_KEY')],
    'MAGE_MODE' => 'developer',
];
