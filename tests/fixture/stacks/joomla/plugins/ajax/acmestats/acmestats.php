<?php
\defined('_JEXEC') or die;

use Joomla\CMS\Plugin\CMSPlugin;

class PlgAjaxAcmestats extends CMSPlugin
{
	public function onAjaxAcmestats()
	{
		return ['count' => 42];
	}
}
