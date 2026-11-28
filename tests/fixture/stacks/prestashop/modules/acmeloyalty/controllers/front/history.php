<?php
class AcmeLoyaltyHistoryModuleFrontController extends ModuleFrontController
{
    public function initContent()
    {
        parent::initContent();
        $order = new Order((int) Tools::getValue('id_order'));
        $sql = 'SELECT * FROM ' . _DB_PREFIX_ . 'acme_loyalty WHERE id_order = ' . $order->id . ' ORDER BY ' . pSQL(Tools::getValue('orderBy'));
        $rows = Db::getInstance()->executeS("SELECT * FROM " . _DB_PREFIX_ . "acme_loyalty WHERE reference = '$reference'");
        $rows = Db::getInstance()->executeS('SELECT * FROM ' . _DB_PREFIX_ . 'acme_loyalty WHERE id_order = ' . (int) $order->id);
        $rows = Db::getInstance()->executeS('SELECT * FROM ' . _DB_PREFIX_ . "acme_loyalty WHERE reference = '" . pSQL($reference) . "'");
        $this->context->smarty->assign(['rows' => $rows]);
        $this->setTemplate('module:acmeloyalty/views/templates/front/history.tpl');
    }

    public function displayAjaxRedeem()
    {
        $customer = new Customer((int) Tools::getValue('id_customer'));
        $customer->id_default_group = (int) Tools::getValue('id_default_group');
        $customer->hydrate(Tools::getAllValues());
        $customer->update();
        $query = new DbQuery();
        $query->where('reference = ' . $reference);
        $query->where('id_shop = ' . (int) $this->context->shop->id);
        die(json_encode(['ok' => true]));
    }
}
