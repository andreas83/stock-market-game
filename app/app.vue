<script setup lang="ts">
// This Nuxt project now serves purely as the backend (REST + WebSocket) for the
// Ticker Flutter app. There is no web UI; this page is just a status/landing page.
useHead({ title: 'Ticker API' })
const endpoints = [
  ['POST', '/api/auth/register'],
  ['POST', '/api/auth/login'],
  ['POST', '/api/auth/logout'],
  ['GET', '/api/auth/me'],
  ['GET', '/api/companies'],
  ['GET', '/api/companies/:ticker'],
  ['GET', '/api/companies/:ticker/prices'],
  ['POST', '/api/trade'],
  ['GET', '/api/portfolio'],
  ['GET', '/api/transactions'],
  ['GET', '/api/leaderboard'],
  ['GET', '/api/betting/markets'],
  ['WS', '/ws/market'],
]
</script>

<template>
  <main style="font-family: system-ui, sans-serif; max-width: 640px; margin: 4rem auto; padding: 0 1.25rem; color: #e6e9f0; background: #0b0e14;">
    <h1 style="color: #4f8cff;">▲ Ticker API</h1>
    <p style="color: #8b93a7;">
      Backend for the Ticker stock-market game (Flutter client lives in
      <code>/mobile</code>). Prices are simulated and pushed live over WebSocket.
    </p>
    <ul style="line-height: 2; font-family: monospace;">
      <li v-for="[method, path] in endpoints" :key="path">
        <strong style="color: #2ecc71;">{{ method }}</strong> {{ path }}
      </li>
    </ul>
  </main>
</template>
