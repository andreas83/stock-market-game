/**
 * Boot the market simulation engine when the Nitro server starts.
 * Guarded so it only runs in a real server runtime (not during prerender).
 */
export default defineNitroPlugin(() => {
  if (import.meta.prerender) return
  useMarket().start()
})
