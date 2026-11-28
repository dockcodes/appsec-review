<?php

namespace Drupal\acme_portal\Form;

use Drupal\Core\Form\FormBase;
use Drupal\Core\Form\FormStateInterface;
use Drupal\user\Entity\User;

class ProfileForm extends FormBase {

  public function getFormId() {
    return 'acme_portal_profile';
  }

  public function buildForm(array $form, FormStateInterface $form_state) {
    $form['#token'] = FALSE;
    $form['avatar'] = [
      '#type' => 'managed_file',
      '#upload_location' => 'public://avatars',
      '#upload_validators' => ['file_validate_extensions' => ['']],
    ];
    $form['contract'] = [
      '#type' => 'managed_file',
      '#upload_location' => 'private://contracts',
      '#upload_validators' => ['FileExtension' => ['extensions' => 'pdf']],
    ];
    return $form;
  }

  public function submitForm(array &$form, FormStateInterface $form_state) {
    $input = $form_state->getUserInput();
    $account = User::load($this->currentUser()->id());
    $account->addRole($form_state->getValue('account_type'));
    $account->addRole('portal_customer');
    $account->set('status', $form_state->getValue('active'));
    $account->set('field_phone', $form_state->getValue('phone'));
    $account->save();
  }

}
