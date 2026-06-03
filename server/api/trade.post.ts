import { z } from 'zod'
import { requireUser } from '../utils/auth'
import { executeTrade } from '../utils/trade'

const bodySchema = z.object({
  ticker: z.string().min(1).max(8),
  side: z.enum(['buy', 'sell']),
  quantity: z.number().int().positive(),
})

export default defineEventHandler(async (event) => {
  const user = requireUser(event)
  const { ticker, side, quantity } = await readValidatedBody(event, bodySchema.parse)
  return executeTrade(user.id, ticker, side, quantity)
})
