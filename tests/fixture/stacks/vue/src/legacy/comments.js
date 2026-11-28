import Vue from 'vue/dist/vue.esm.js';
import { compile } from 'vue';

export function mountComments(el, commentTemplate) {
  return new Vue({ el, template: commentTemplate });
}

export const CommentItem = {
  props: ['comment'],
  template: `<li class="comment">${window.currentComment.body}</li>`,
};

export const Hello = { template: '<p>{{ msg }}</p>', props: ['msg'] };
