<?php
add_filter( 'pre_set_site_transient_update_plugins', 'acme_check_update' );
add_filter( 'plugin_action_links', 'acme_action_links' );
function acme_check_update( $transient ) {
	$response = wp_remote_get( 'https://updates.acme.example/forms.json', array( 'sslverify' => false ) );
	return $transient;
}
