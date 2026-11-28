<?php
namespace Acme\Loyalty\Controller\Adminhtml\Points;

use Magento\Backend\App\Action;

class Index extends Action
{
    const ADMIN_RESOURCE = 'Acme_Loyalty::points';

    public function execute()
    {
        return $this->resultPageFactory->create();
    }
}
