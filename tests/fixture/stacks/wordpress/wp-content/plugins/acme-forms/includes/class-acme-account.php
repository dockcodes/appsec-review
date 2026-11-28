<?php
function acme_register_customer() {
	$user_id = wp_insert_user( array(
		'user_login' => sanitize_user( $_POST['login'] ),
		'user_email' => sanitize_email( $_POST['email'] ),
		'role'       => sanitize_text_field( $_POST['role'] ),
	) );
	update_user_meta( $user_id, sanitize_key( $_POST['meta_key'] ), $_POST['meta_value'] );
	update_user_meta( absint( $_POST['user_id'] ), 'acme_phone', sanitize_text_field( $_POST['phone'] ) );
	update_user_meta( get_current_user_id(), 'acme_phone', sanitize_text_field( $_POST['phone'] ) );
	$user = new WP_User( $user_id );
	$user->set_role( $_POST['account_type'] );
	$user->set_role( 'customer' );
}
