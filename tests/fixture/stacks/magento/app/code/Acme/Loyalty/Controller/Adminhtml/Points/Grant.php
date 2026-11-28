<?php
namespace Acme\Loyalty\Controller\Adminhtml\Points;

use Magento\Backend\App\Action;

class Grant extends Action
{
    public function execute()
    {
        $this->pointsManagement->grant((int) $this->getRequest()->getParam('customer_id'), (int) $this->getRequest()->getParam('points'));
        return $this->resultRedirectFactory->create()->setPath('*/*/');
    }
}
