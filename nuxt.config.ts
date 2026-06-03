// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2025-01-01',
  devtools: { enabled: true },

  // Opt into the Nuxt 4 directory structure (app/ for the client, server/ for Nitro).
  future: {
    compatibilityVersion: 4,
  },

  modules: ['@nuxt/eslint'],

  runtimeConfig: {
    // Server-only secrets (override with NUXT_* env vars in production).
    authSecret: 'dev-only-insecure-secret-change-me',
    databaseUrl: '.data/game.db',
    public: {
      appName: 'Ticker — Stock Market Game',
    },
  },

  nitro: {
    // Enable experimental WebSocket support for realtime price ticks.
    experimental: {
      websocket: true,
    },
  },

  app: {
    head: {
      title: 'Ticker — Stock Market Game',
      htmlAttrs: { lang: 'en' },
      meta: [
        { charset: 'utf-8' },
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },
        {
          name: 'description',
          content: 'A modern paper-trading stock market game with realtime charts.',
        },
      ],
      link: [{ rel: 'icon', type: 'image/svg+xml', href: '/favicon.svg' }],
    },
  },
})
