<?php
add_shortcode( 'acme_box', function ( $atts ) {
	$atts = shortcode_atts( array( 'class' => 'box', 'title' => '' ), $atts );
	$out  = '<div class="' . $atts['class'] . '">';
	$out .= '<h3>' . esc_html( $atts['title'] ) . '</h3>';
	return $out . '<span class="' . esc_attr( $atts['class'] ) . '"></span></div>';
} );
