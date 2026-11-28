<?php
if (!defined('_PS_VERSION_')) {
    exit;
}

class AcmeLoyalty extends Module
{
    public function getContent()
    {
        if (Tools::isSubmit('submitAcmeLoyalty')) {
            Configuration::updateValue(Tools::getValue('config_key'), Tools::getValue('config_value'));
            Configuration::updateValue('ACME_LOYALTY_RATE', (float) Tools::getValue('rate'));
            Configuration::updateValue('PS_WEBSERVICE', 1);
        }
        $saved = Tools::unSerialize(Configuration::get('ACME_LOYALTY_RULES'));
        $saved = json_decode(Configuration::get('ACME_LOYALTY_RULES'), true);
        return $this->display(__FILE__, 'views/templates/hook/displayCustomerAccount.tpl');
    }
}
