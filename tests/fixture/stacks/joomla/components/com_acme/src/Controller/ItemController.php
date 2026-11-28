<?php
namespace Acme\Component\Acme\Site\Controller;

\defined('_JEXEC') or die;

use Joomla\CMS\MVC\Controller\BaseController;
use Joomla\CMS\Session\Session;
use Joomla\CMS\User\UserHelper;

class ItemController extends BaseController
{
	public function vote()
	{
		Session::checkToken();
		$id   = $this->input->getInt('id');
		$note = $this->input->get('note', '', 'raw');
		$text = $this->input->get('text', '', 'string');
		$this->getModel('Item')->vote($id, $note);
	}

	public function register()
	{
		Session::checkToken() or jexit('Invalid token');
		$requestData = $this->input->post->get('jform', [], 'array');
		$model = $this->getModel('Registration');
		$form  = $model->getForm();
		$data  = $model->validate($form, $requestData);
		$return = $model->register($requestData);
		$return = $model->register($data);
		UserHelper::addUserToGroup($return, $requestData['group']);
		UserHelper::addUserToGroup($return, 2);
	}

	public function upload()
	{
		$this->checkToken();
		$file = $this->input->files->get('attachment');
		\Joomla\CMS\Filesystem\File::upload($file['tmp_name'], JPATH_ROOT . '/images/acme/' . $file['name'], false, true);
		\Joomla\CMS\Filesystem\File::upload($file['tmp_name'], JPATH_ROOT . '/images/acme/' . \Joomla\CMS\Filesystem\File::makeSafe($file['name']));
	}
}
