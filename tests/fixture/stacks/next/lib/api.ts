'use server'

export async function graphqlRequest(query: string, variables: Record<string, unknown>, headers: HeadersInit = {}) {
  return fetch(process.env.GRAPHQL_URL!, { method: 'POST', headers: { ...headers, authorization: `Bearer ${process.env.GRAPHQL_TOKEN}` }, body: JSON.stringify({ query, variables }) })
}
