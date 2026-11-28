import { z } from 'zod';
import { createTRPCRouter, publicProcedure, protectedProcedure, adminProcedure } from '../trpc';

export const adminRouter = createTRPCRouter({
  deleteUser: publicProcedure
    .input(z.object({ id: z.string() }))
    .mutation(({ ctx, input }) => ctx.db.user.delete({ where: { id: input.id } })),
  stats: publicProcedure.query(({ ctx }) => ctx.db.order.count()),
  signup: publicProcedure.input(signupSchema).mutation(({ ctx, input }) => createAccount(ctx, input)),
  banUser: adminProcedure.input(z.object({ id: z.string() })).mutation(({ ctx, input }) => ban(ctx, input.id)),
  updateProfile: protectedProcedure.input(profileSchema).mutation(({ ctx, input }) => saveProfile(ctx.session.user.id, input)),
  resetSettings: publicProcedure.input(z.object({ tenantId: z.string() })).mutation(({ input }) => resetSettings(input.tenantId)),
});
