export default {
  productionBrowserSourceMaps: false,
  images: {
    remotePatterns: [{ protocol: 'https', hostname: 'assets.example.com' }],
    dangerouslyAllowSVG: true,
    contentDispositionType: 'attachment',
    contentSecurityPolicy: "default-src 'self'; script-src 'none'; sandbox;",
  },
  experimental: { serverActions: { allowedOrigins: ['admin.example.com'] } },
  async rewrites() {
    return [{ source: '/docs/:path*', destination: 'https://docs.example.com/:path*' }]
  },
}
