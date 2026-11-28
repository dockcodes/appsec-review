<?php
namespace Acme\Component\Acme\Site\Controller;

\defined('_JEXEC') or die;

use Joomla\CMS\MVC\Controller\BaseController;

class FeedController extends BaseController
{
	public function purge()
	{
		if (!$this->app->getIdentity()->authorise('core.delete', 'com_acme')) {
			throw new \Exception('Not allowed', 403);
		}
		$this->getModel('Feed')->purge();
	}
}
