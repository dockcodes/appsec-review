<?php
namespace Acme\Loyalty\Controller\Adminhtml\Points;

class Export extends \Magento\Backend\App\Action
{
    const ADMIN_RESOURCE = 'Magento_Backend::admin';

    public function execute()
    {
        return $this->fileFactory->create('points.csv', $this->exporter->toCsv(), 'var');
    }
}
