import { Server } from 'socket.io'
import { verifySocketToken } from '../auth/socket-auth'

export function attachAdmin(httpServer) {
  const io = new Server(httpServer, { path: '/admin-ws' })
  io.use(verifySocketToken)
  io.on('connection', (socket) => socket.emit('ready'))
}
