<?php
class Acme_Export {
	public function __construct() {
		add_action( 'admin_post_acme_export', array( $this, 'export' ) );
	}

	public function export() {
		if ( ! current_user_can( 'manage_options' ) ) {
			wp_die( '', 403 );
		}
		echo add_query_arg( 'acme_done', 1 );
		echo esc_url( add_query_arg( 'acme_done', 1 ) );
	}
}
new Acme_Export();
