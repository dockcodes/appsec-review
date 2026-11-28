import type { NextConfig } from 'next'

const config: NextConfig = {
  productionBrowserSourceMaps: true,
  images: {
    remotePatterns: [
      { protocol: 'https', hostname: '**' },
      { protocol: 'https', hostname: 'cdn.example.com' },
    ],
    dangerouslyAllowSVG: true,
  },
  experimental: { serverActions: { allowedOrigins: ['*.example.com'], bodySizeLimit: '20mb' } },
  async rewrites() {
    return [{ source: '/proxy/:host/:path*', destination: 'https://:host/:path*' }]
  },
}

export default config
