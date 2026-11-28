<?php
\defined('_JEXEC') or die;

use Joomla\CMS\Plugin\CMSPlugin;

class PlgWebservicesAcme extends CMSPlugin
{
	public function onBeforeApiRoute(&$router)
	{
		$router->createCRUDRoutes('v1/acme/items', 'items', ['component' => 'com_acme'], true);
		$router->createCRUDRoutes('v1/acme/orders', 'orders', ['component' => 'com_acme']);
	}
}
