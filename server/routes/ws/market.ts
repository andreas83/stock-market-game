/**
 * WebSocket endpoint for realtime price ticks: ws://<host>/ws/market
 *
 * On open the client receives a `snapshot` of every current price, then a
 * stream of `ticks` messages as the simulation runs.
 */
export default defineWebSocketHandler({
  open(peer) {
    const market = useMarket()
    market.addPeer(peer)
    peer.send(JSON.stringify({ type: 'snapshot', data: market.snapshot() }))
  },

  message(peer, message) {
    // Lightweight ping/pong so clients can keep the connection warm.
    if (message.text() === 'ping') {
      peer.send(JSON.stringify({ type: 'pong', ts: Date.now() }))
    }
  },

  close(peer) {
    useMarket().removePeer(peer)
  },

  error(peer) {
    useMarket().removePeer(peer)
  },
})
