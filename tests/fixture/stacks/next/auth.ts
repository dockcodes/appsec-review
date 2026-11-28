import NextAuth from 'next-auth'
import GitHub from 'next-auth/providers/github'
import Google from 'next-auth/providers/google'

export const { handlers, auth, signIn, signOut } = NextAuth({
  providers: [GitHub({ allowDangerousEmailAccountLinking: true }), Google],
  session: { strategy: 'jwt' },
  callbacks: {
    async jwt({ token, user, trigger, session, profile }) {
      if (user) token.role = user.role
      if (trigger === 'update') {
        token.plan = session.plan
      }
      if (profile) token.tenantId = profile.org_id
      return token
    },
  },
})
