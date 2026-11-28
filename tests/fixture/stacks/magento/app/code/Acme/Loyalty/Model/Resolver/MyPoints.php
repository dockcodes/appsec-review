<?php
namespace Acme\Loyalty\Model\Resolver;

use Magento\Framework\GraphQl\Query\ResolverInterface;

class MyPoints implements ResolverInterface
{
    public function resolve($field, $context, $info, array $value = null, array $args = null)
    {
        if (!$context->getExtensionAttributes()->getIsCustomer()) {
            throw new \Magento\Framework\GraphQl\Exception\GraphQlAuthorizationException(__('Customer only'));
        }
        return $this->pointsRepository->getByCustomerId((int) $context->getUserId());
    }
}
