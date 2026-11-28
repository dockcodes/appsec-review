<?php

return [
    'components' => [
        'request' => [
            'cookieValidationKey' => getenv('COOKIE_VALIDATION_KEY'),
            'trustedHosts' => ['10.0.0.0/8'],
        ],
    ],
];
