/**
 * Permissive CORS for the API so the Flutter app (and web clients) can call it
 * from any origin. Tighten `origin` for production deployments.
 */
export default defineEventHandler((event) => {
  if (!event.path.startsWith('/api')) return

  const handled = handleCors(event, {
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowHeaders: ['Content-Type', 'Authorization'],
    preflight: { statusCode: 204 },
  })

  // handleCors returns true when it has already responded to an OPTIONS preflight.
  if (handled) {
    return
  }
})
