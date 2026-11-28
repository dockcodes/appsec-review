<div class="acme-list">
	<h2><?php echo get_option( 'acme_list_title' ); ?></h2>
	<h2><?php echo esc_html( get_option( 'acme_list_title' ) ); ?></h2>
	<p><?php echo get_post_meta( get_the_ID(), 'acme_note', true ); ?></p>
	<p><?php echo wp_kses_post( get_post_meta( get_the_ID(), 'acme_note', true ) ); ?></p>
</div>
