<?php
add_action( 'rest_api_init', function () {
	register_rest_route( 'acme/v1', '/entries/(?P<id>\d+)', array(
		'methods'  => 'DELETE',
		'callback' => 'acme_rest_delete_entry',
	) );

	register_rest_route( 'acme/v1', '/stats', array(
		'methods'             => 'GET',
		'callback'            => 'acme_rest_stats',
		'permission_callback' => '__return_true',
	) );

	register_rest_route( 'acme/v1', '/export', array(
		'methods'             => 'GET',
		'callback'            => 'acme_rest_export',
		'permission_callback' => function () { return true; },
	) );

	register_rest_route( 'acme/v1', '/entries', array(
		'methods'             => 'POST',
		'callback'            => 'acme_rest_create_entry',
		'permission_callback' => function () { return current_user_can( 'edit_posts' ); },
	) );
} );
