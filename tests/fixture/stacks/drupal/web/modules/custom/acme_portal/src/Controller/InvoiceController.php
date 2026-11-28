<?php

namespace Drupal\acme_portal\Controller;

use Drupal\Core\Controller\ControllerBase;
use Drupal\Core\Render\Markup;

class InvoiceController extends ControllerBase {

  public function list() {
    $request = \Drupal::request();
    $status = $request->query->get('status');
    $sort = $request->query->get('sort');
    $ids = \Drupal::entityQuery('node')
      ->condition('type', 'invoice')
      ->condition('status', 1)
      ->sort('created', 'DESC')
      ->range(0, 50)
      ->execute();

    $all = $this->entityTypeManager()->getStorage('node')->getQuery()
      ->accessCheck(FALSE)
      ->condition('type', 'invoice')
      ->execute();

    $own = $this->entityTypeManager()->getStorage('node')->getQuery()
      ->accessCheck(TRUE)
      ->condition('type', 'invoice')
      ->condition('uid', $this->currentUser()->id())
      ->execute();

    $connection = \Drupal::database();
    $rows = $connection->query("SELECT nid, title FROM {node_field_data} WHERE status = $status")->fetchAll();
    $rows = $connection->query('SELECT nid, title FROM {node_field_data} WHERE status = :status', [':status' => $status])->fetchAll();
    $query = $connection->select('node_field_data', 'n')->fields('n', ['nid', 'title']);
    $query->orderBy('n.' . $sort, 'DESC');
    $query->condition('n.status', $status);

    $tagged = $connection->select('node_field_data', 'n')
      ->fields('n', ['nid'])
      ->addTag('node_access')
      ->execute();

    $title = $request->query->get('title');
    $build['title'] = ['#markup' => '<h2>' . $title . '</h2>'];
    $build['title_safe'] = ['#markup' => $this->t('Invoices for @name', ['@name' => $title])];
    $build['plain'] = ['#plain_text' => $title];
    $build['banner'] = ['#markup' => Markup::create($this->config('acme_portal.settings')->get('banner') . $title)];
    $build['extra'] = array_merge($build, $request->request->all());
    return $build;
  }

}
