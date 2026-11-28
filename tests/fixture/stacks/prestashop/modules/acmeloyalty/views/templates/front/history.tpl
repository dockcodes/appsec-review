{extends file='customer/page.tpl'}
{block name='page_content'}
  {foreach from=$rows item=row}
    <tr><td>{$row.reference}</td><td>{$row.points|intval}</td></tr>
  {/foreach}
{/block}
