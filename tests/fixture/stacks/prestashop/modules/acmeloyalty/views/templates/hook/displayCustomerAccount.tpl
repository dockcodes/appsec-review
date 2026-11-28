<a class="acme-loyalty" href="{$link->getModuleLink('acmeloyalty', 'history')|escape:'html':'UTF-8'}">
  <span>{$points}</span>
  <span>{$points|escape:'html':'UTF-8'}</span>
  <div class="note">{$loyalty_note nofilter}</div>
  <div class="note">{$loyalty_note|escape:'html':'UTF-8'}</div>
  <input type="hidden" name="back" value="{$smarty.get.back}">
  <input type="hidden" name="back" value="{$smarty.get.back|escape:'html':'UTF-8'}">
</a>
