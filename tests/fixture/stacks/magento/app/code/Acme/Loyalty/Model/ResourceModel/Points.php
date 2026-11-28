<?php
namespace Acme\Loyalty\Model\ResourceModel;

use Magento\Framework\Model\ResourceModel\Db\AbstractDb;
use Magento\Framework\Serialize\Serializer\Serialize;

class Points extends AbstractDb
{
    public function __construct(\Magento\Framework\Serialize\Serializer\Json $json, Serialize $serializer)
    {
        $this->serializer = $serializer;
    }

    public function findByReference(string $reference, string $sortField, int $customerId)
    {
        $connection = $this->getConnection();
        $rows = $connection->fetchAll("SELECT * FROM acme_loyalty_points WHERE reference = '$reference'");
        $select = $connection->select()->from('acme_loyalty_points')->where('customer_id = ?', $customerId);
        $select->where('reference = ' . $reference);
        $select->where($connection->quoteInto('reference = ?', $reference));
        $select->order('created_at ' . $sortField);
        return $connection->fetchAll($select);
    }

    public function filtered($collection, $request)
    {
        $collection->addFieldToFilter($request->getParam('field'), $request->getParam('value'));
        $collection->addFieldToFilter('customer_id', (int) $request->getParam('customer_id'));
        $uploader = $this->uploaderFactory->create(['fileId' => 'proof']);
        $uploader->setAllowedExtensions(['jpg', 'png', 'svg', 'php']);
        $uploader->setAllowedExtensions(['jpg', 'jpeg', 'png']);
        $media = $this->filesystem->getDirectoryWrite(DirectoryList::MEDIA);
        return $collection;
    }
}
