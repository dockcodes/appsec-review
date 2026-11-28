<?php
\defined('_JEXEC') or die;
?>
<h1><?php echo $this->item->title; ?></h1>
<h1><?php echo $this->escape($this->item->title); ?></h1>
<p class="hits"><?php echo $this->item->hits; ?></p>
<div class="body"><?= $this->item->summary ?></div>
<div class="footer"><?php echo $this->pagination->getListFooter(); ?></div>
