<?php
class AcmeLoyaltyAccountModuleFrontController extends ModuleFrontController
{
    public $auth = true;

    public function postProcess()
    {
        $address = new Address((int) Tools::getValue('id_address'));
        if ($address->id_customer != $this->context->customer->id) {
            Tools::redirect('index.php?controller=404');
        }
        $target = _PS_MODULE_DIR_ . 'acmeloyalty/upload/' . $_FILES['proof']['name'];
        move_uploaded_file($_FILES['proof']['tmp_name'], $target);
    }

    public function getTemplateVarPage()
    {
        $page = parent::getTemplateVarPage();
        $page['body_classes']['acme-loyalty'] = true;
        return $page;
    }

    public function processAvatar()
    {
        if (ImageManager::validateUpload($_FILES['avatar'], 2000000)) {
            return false;
        }
        $name = sha1(uniqid('', true)) . '.jpg';
        move_uploaded_file($_FILES['avatar']['tmp_name'], _PS_ROOT_DIR_ . '/var/acme/' . $name);
    }
}
