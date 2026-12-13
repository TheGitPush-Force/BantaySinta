<?php
// Connection to PostgreSQL. Other pages do:  require_once 'db_connect.php';  then  db()->query(...)

function db()
{
    // change these to match your local PostgreSQL settings
    $host = 'localhost';
    $port = '5432';
    $name = 'BantaySintaDB';
    $user = 'postgres';
    $pass = 'REGULATORdriver999';

    return new PDO("pgsql:host=$host;port=$port;dbname=$name", $user, $pass, [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);
}