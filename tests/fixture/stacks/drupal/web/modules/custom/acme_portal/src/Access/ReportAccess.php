<?php

namespace Drupal\acme_portal\Access;

use Drupal\Core\Access\AccessResult;
use Drupal\Core\Session\AccountInterface;

class ReportAccess {

  public function access(AccountInterface $account) {
    return AccessResult::allowedIfHasPermission($account, 'view acme reports')
      ->orIf(AccessResult::allowedIf($account->id() == 1)->cachePerUser());
  }

  public function accessDashboard(AccountInterface $account) {
    return AccessResult::allowed();
  }

}
