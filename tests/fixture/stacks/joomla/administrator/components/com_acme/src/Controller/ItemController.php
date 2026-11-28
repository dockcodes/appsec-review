<?php
namespace Acme\Component\Acme\Administrator\Controller;

\defined('_JEXEC') or die;

use Joomla\CMS\MVC\Controller\BaseController;

class ItemController extends BaseController
{
	public function publish()
	{
		$this->checkToken();
		$id = $this->input->getInt('id');
		if (!$this->app->getIdentity()->authorise('core.edit.state', 'com_acme.item.' . $id)) {
			throw new \Exception('Not allowed', 403);
		}
		$this->getModel('Item')->publish($id);
	}
}
