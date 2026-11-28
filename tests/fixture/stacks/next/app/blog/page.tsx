export const dynamic = 'force-dynamic'

export default async function BlogPage() {
  const posts = await fetch('https://cms.example.com/posts', { next: { revalidate: 300 } }).then((r) => r.json())
  return <ul>{posts.map((p) => <li key={p.id}>{p.title}</li>)}</ul>
}
