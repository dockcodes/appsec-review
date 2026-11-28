<?php
class Acme_Settings {
	public function __construct() {
		add_action( 'admin_init', array( $this, 'register' ) );
		add_action( 'wp_ajax_acme_toggle', array( $this, 'toggle' ) );
	}

	public function register() {
		if ( ! current_user_can( 'manage_options' ) ) {
			return;
		}
		register_setting( 'acme', 'acme_forms' );
	}

	public function toggle() {
		check_ajax_referer( 'acme_toggle', 'nonce' );
		if ( ! current_user_can( 'edit_post', absint( $_POST['post_id'] ) ) ) {
			wp_send_json_error( null, 403 );
		}
		update_post_meta( absint( $_POST['post_id'] ), '_acme_enabled', 1 );
	}
}
new Acme_Settings();
