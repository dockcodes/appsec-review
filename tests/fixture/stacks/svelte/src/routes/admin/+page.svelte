<script lang="ts">
  let { data } = $props();
  let note = $state({ html: '' });
</script>

{#if data.user.role === 'admin'}
  <form method="POST" action="?/delete">
    <input type="hidden" name="id" value={data.target.id} />
    <button>Delete</button>
  </form>
{/if}
{#if data.users.length > 0}
  <p>{data.users.length} users</p>
{/if}

<form method="POST" action="?/upgrade">
  <input type="hidden" name="price" value={data.plan.price} />
  <input type="hidden" name="redirectTo" value={data.returnPath} />
  <input bind:value={data.form.tenantId} readonly />
  <select bind:value={data.form.role}>
    <option value="member">Member</option>
    <option value="owner">Owner</option>
  </select>
</form>

<a href={data.user.website}>Website</a>
<a href={`/users/${data.user.id}`}>Profile</a>
<div contenteditable="true" bind:innerHTML={note.html}></div>
<article>{@html data.page.content}</article>
