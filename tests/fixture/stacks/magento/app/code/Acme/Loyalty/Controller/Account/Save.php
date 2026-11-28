<?php
namespace Acme\Loyalty\Controller\Account;

use Magento\Framework\App\Action\HttpPostActionInterface;

class Save implements HttpPostActionInterface
{
    public function execute()
    {
        $customer = $this->customerRepository->getById($this->session->getCustomerId());
        $customer->setGroupId($this->request->getParam('group_id'));
        $customer->setGroupId($this->groupManagement->getDefaultGroup()->getId());
        $model = $this->pointsFactory->create();
        $model->addData($this->request->getPostValue());
        $model->addData(['customer_id' => $this->session->getCustomerId(), 'note' => (string) $this->request->getParam('note')]);
        $item = $this->quote->getItemById((int) $this->request->getParam('item_id'));
        $item->setCustomPrice($this->request->getParam('price'));
        return $this->resultRedirectFactory->create()->setPath('loyalty/account');
    }
}
