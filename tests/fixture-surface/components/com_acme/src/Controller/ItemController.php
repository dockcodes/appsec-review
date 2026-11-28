<?php

namespace Acme\Component\Acme\Site\Controller;

use Joomla\CMS\MVC\Controller\FormController;

class ItemController extends FormController
{
    public function save($key = null, $urlVar = null)
    {
        $this->checkToken();
        return parent::save($key, $urlVar);
    }

    public function getModel($name = 'Item', $prefix = 'Site', $config = [])
    {
        return parent::getModel($name, $prefix, $config);
    }
}
