<?php
session_start();
extract($_POST);
extract(['title' => 'Home']);
parse_str($_SERVER['QUERY_STRING']);
parse_str($_SERVER['QUERY_STRING'], $query);
$field = $_GET['field'];
$$field = $_GET['value'];
$values[$field] = $_GET['value'];
$html = preg_replace('/\{(\w+)\}/e', '$vars["$1"]', $template);
$slug = preg_replace('/[^a-z0-9]+/i', '-', $title);
$handler = call_user_func($_GET['action'], $_POST);
$result = call_user_func([$controller, 'index']);
$resetLink = 'https://' . $_SERVER['HTTP_HOST'] . '/reset?token=' . $token;
