import { createYoga } from 'graphql-yoga';
import { schema } from './schema';

export const yoga = createYoga({
  schema,
  graphiql: true,
  maskedErrors: false,
  batching: true,
});

export const prodYoga = createYoga({
  schema,
  graphiql: process.env.NODE_ENV !== 'production',
  maskedErrors: true,
  batching: { limit: 5 },
});
