import { ApolloServer } from '@apollo/server';
import { ApolloServerPluginLandingPageLocalDefault } from '@apollo/server/plugin/landingPage/default';
import { ApolloServerPluginLandingPageProductionDefault } from '@apollo/server/plugin/landingPage/default';
import { typeDefs } from './schema';

export const resolvers = {
  Query: {
    me: (_: unknown, __: unknown, ctx: Context) => ctx.user,
    order: (_: unknown, args: { id: string }, ctx: Context) => ctx.db.order.findFirst({ where: { id: args.id, customerId: ctx.user.id } }),
  },
  Order: {
    customer: (order: Order, _: unknown, ctx: Context) => ctx.loaders.customer.load(order.customerId),
  },
};

export const server = new ApolloServer({
  typeDefs,
  resolvers,
  introspection: true,
  csrfPrevention: false,
  allowBatchedHttpRequests: true,
  includeStacktraceInErrorResponses: true,
  plugins: [ApolloServerPluginLandingPageLocalDefault()],
});

export const prodServer = new ApolloServer({
  typeDefs,
  resolvers,
  introspection: process.env.NODE_ENV !== 'production',
  csrfPrevention: true,
  allowBatchedHttpRequests: false,
  includeStacktraceInErrorResponses: false,
  plugins: [process.env.NODE_ENV === 'production' ? ApolloServerPluginLandingPageProductionDefault() : ApolloServerPluginLandingPageLocalDefault()],
});
