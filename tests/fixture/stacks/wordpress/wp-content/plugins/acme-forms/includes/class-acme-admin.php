<?php
class Acme_Admin {
	public function __construct() {
		add_action( 'admin_init', array( $this, 'maybe_import' ) );
	}

	public function maybe_import() {
		if ( isset( $_GET['acme_import'] ) ) {
			update_option( 'acme_forms', json_decode( wp_unslash( $_GET['acme_import'] ), true ) );
		}
	}
}
new Acme_Admin();
