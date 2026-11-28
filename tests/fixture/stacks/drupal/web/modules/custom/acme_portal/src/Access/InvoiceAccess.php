<?php

namespace Drupal\acme_portal\Access;

use Drupal\Core\Access\AccessResult;
use Drupal\Core\Session\AccountInterface;
use Drupal\node\NodeInterface;

class InvoiceAccess {

  public function access(NodeInterface $node, AccountInterface $account) {
    return AccessResult::allowedIf($node->getOwnerId() == $account->id());
  }

}
