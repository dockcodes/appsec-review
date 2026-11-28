<?php
class AdminAcmeLoyaltyController extends ModuleAdminController
{
    public function postProcess()
    {
        $order = new Order((int) Tools::getValue('id_order'));
        $price = (float) Tools::getValue('price');
        return parent::postProcess();
    }
}
