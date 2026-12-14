<?php
/**
 * Container configuration. Values come from environment variables so that no
 * secret is ever stored in the image or in Git.
 */
use Cake\Database\Connection;
use Cake\Database\Driver\Sqlite;

return [
    'debug' => filter_var(env('DEBUG', 'false'), FILTER_VALIDATE_BOOLEAN),

    'Security' => [
        'salt' => env('SECURITY_SALT'),
    ],

    'Datasources' => [
        'default' => [
            'className' => Connection::class,
            'driver' => Sqlite::class,
            'database' => env('DB_PATH', '/var/www/data/student_management.sqlite'),
        ],
    ],
];
