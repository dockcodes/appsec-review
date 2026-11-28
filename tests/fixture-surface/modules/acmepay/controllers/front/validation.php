<?php

class AcmepayValidationModuleFrontController extends ModuleFrontController
{
    public function postProcess()
    {
        $cart = $this->context->cart;
    }

    public function displayAjaxRefund()
    {
        die(json_encode(['ok' => true]));
    }
}
