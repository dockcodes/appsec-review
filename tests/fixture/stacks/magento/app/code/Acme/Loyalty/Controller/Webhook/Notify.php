<?php
namespace Acme\Loyalty\Controller\Webhook;

use Magento\Framework\App\CsrfAwareActionInterface;
use Magento\Framework\App\Action\HttpPostActionInterface;

class Notify implements HttpPostActionInterface, CsrfAwareActionInterface
{
    public function execute()
    {
        return $this->resultJsonFactory->create()->setData(['ok' => true]);
    }
}
