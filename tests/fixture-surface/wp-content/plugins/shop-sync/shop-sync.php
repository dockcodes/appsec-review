<?php
/**
 * Plugin Name: Shop Sync
 */

add_action( 'rest_api_init', function () {
	register_rest_route( 'shop-sync/v1', '/orders/(?P<id>\d+)', array(
		'methods'             => WP_REST_Server::READABLE,
		'callback'            => 'shop_sync_get_order',
		'permission_callback' => '__return_true',
	) );
	register_rest_route( 'shop-sync/v1', '/settings', array(
		'methods'             => 'POST',
		'callback'            => 'shop_sync_save_settings',
		'permission_callback' => function () { return current_user_can( 'manage_options' ); },
	) );
} );

add_action( 'wp_ajax_shop_sync_export', 'shop_sync_export' );
add_action( 'wp_ajax_nopriv_shop_sync_track', 'shop_sync_track' );
add_action( 'admin_post_shop_sync_reset', 'shop_sync_reset' );
