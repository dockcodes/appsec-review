'use server';

import { db } from '@/lib/db';

export async function updatePlan(formData: FormData) {
  await db.account.update({ where: { id: String(formData.get('id')) }, data: { plan: String(formData.get('plan')) } });
}

export const cancelSubscription = async (id: string) => {
  await db.subscription.delete({ where: { id } });
};
