<?php
function acme_handle_attachment() {
	$target = wp_upload_dir()['basedir'] . '/acme/' . basename( $_FILES['file']['name'] );
	move_uploaded_file( $_FILES['file']['tmp_name'], $target );
	$result = wp_handle_upload( $_FILES['file'], array( 'test_form' => false, 'test_type' => false ) );
	$result = wp_handle_upload( $_FILES['file'], array( 'test_form' => false, 'mimes' => array( 'pdf' => 'application/pdf' ) ) );
}
add_filter( 'upload_mimes', function ( $mimes ) {
	$mimes['svg'] = 'image/svg+xml';
	return array_merge( $mimes, array( 'svg' => 'image/svg+xml', 'webp' => 'image/webp' ) );
} );
