<template>
  <form @submit.prevent="save">
    <input type="hidden" name="tenant_id" :value="tenantId">
    <input type="hidden" name="page" :value="page">
    <input v-model="form.plan" readonly>
    <input v-model="form.email" type="email">
    <select v-model="form.role">
      <option value="member">Member</option>
      <option value="owner">Owner</option>
    </select>
    <select v-model="form.country">
      <option value="pl">Poland</option>
    </select>
    <a :href="user.website" rel="noopener">Website</a>
    <a :href="docsUrl">Docs</a>
    <div v-html="user.bio"></div>
    <button v-if="user.isAdmin" @click="deleteAccount">Delete account</button>
    <button v-if="dirty" type="submit">Save</button>
  </form>
</template>

<script setup lang="ts">
import { h } from 'vue';
const Signature = (props: { html: string }) => h('div', { innerHTML: props.html });
const Divider = () => h('div', { innerHTML: '<hr>' });
</script>
