import { getCurrentUser, publicUser } from '../../utils/auth'

export default defineEventHandler((event) => {
  const user = getCurrentUser(event)
  return { user: user ? publicUser(user) : null }
})
