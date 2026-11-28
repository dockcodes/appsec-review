<?php
class Acme_Ajax {
	public function __construct() {
		add_action( 'wp_ajax_acme_save_entry', array( $this, 'save_entry' ) );
		add_action( 'wp_ajax_nopriv_acme_lookup', array( $this, 'lookup' ) );
		add_action( 'wp_ajax_acme_lookup', array( $this, 'lookup' ) );
	}

	public function save_entry() {
		check_ajax_referer( 'acme_save', 'nonce' );
		wp_verify_nonce( $_POST['nonce'], 'acme_save' );
		check_ajax_referer( 'acme_save', 'nonce', false );
		if ( ! wp_verify_nonce( $_POST['nonce'], 'acme_save' ) ) {
			wp_die( -1, 403 );
		}
		if ( is_admin() && isset( $_POST['acme_reset'] ) ) {
			delete_option( 'acme_entries_cache' );
		}
		update_option( sanitize_key( $_POST['option'] ), $_POST['value'] );
		update_option( 'acme_last_form', sanitize_text_field( wp_unslash( $_POST['form'] ) ) );
		update_option( 'acme_last_saved', time() );
		$order = wc_get_order( absint( $_GET['order_id'] ) );
		$order = wc_get_order( $order_id );
		$post  = get_post( (int) $_POST['post_id'] );
		$prefs = maybe_unserialize( wp_unslash( $_COOKIE['acme_prefs'] ) );
		$prefs = json_decode( wp_unslash( $_COOKIE['acme_prefs'] ), true );
		do_action( sanitize_key( $_POST['acme_hook'] ), $post );
		do_action( 'acme_entry_saved', $post );
		wp_send_json_success();
	}

	public function lookup() {
		global $wpdb;
		$email = $_POST['email'];
		$rows  = $wpdb->get_results( "SELECT * FROM {$wpdb->prefix}acme_entries WHERE email = '$email'" );
		$wpdb->query( "DELETE FROM {$wpdb->prefix}acme_entries WHERE id = " . $_POST['id'] );
		$count = $wpdb->get_var( $wpdb->prepare( "SELECT COUNT(*) FROM {$wpdb->prefix}acme_entries WHERE name LIKE '%$email%'", array() ) );
		$list  = $wpdb->get_results( "SELECT * FROM {$wpdb->prefix}acme_entries ORDER BY $orderby" );
		$sql   = "SELECT * FROM {$wpdb->prefix}acme_entries WHERE id = " . esc_sql( $_GET['id'] );
		$sql   = "SELECT * FROM {$wpdb->prefix}acme_entries WHERE slug = '" . esc_sql( $slug ) . "'";
		$row   = $wpdb->get_row( $wpdb->prepare( "SELECT * FROM {$wpdb->prefix}acme_entries WHERE id = %d", $id ) );
		$like  = $wpdb->get_results( $wpdb->prepare( "SELECT * FROM {$wpdb->prefix}acme_entries WHERE name LIKE %s", '%' . $wpdb->esc_like( $email ) . '%' ) );
		$open  = $wpdb->get_results( "SELECT id FROM {$wpdb->prefix}acme_entries WHERE status = 'open'" );
		$total = $wpdb->get_var( "SELECT COUNT(*) FROM $table_name" );
		wp_send_json( $rows );
	}
}
new Acme_Ajax();
