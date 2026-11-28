<?php
namespace Acme\Loyalty\Model\Resolver;

use Magento\Framework\GraphQl\Query\ResolverInterface;

class Points implements ResolverInterface
{
    public function resolve($field, $context, $info, array $value = null, array $args = null)
    {
        return $this->pointsRepository->getByCustomerId((int) $args['customer_id']);
    }
}
