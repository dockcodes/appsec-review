import { Server } from 'socket.io'

export function attach(httpServer) {
  const io = new Server(httpServer, { cors: { origin: process.env.APP_URL } })
  io.on('connection', (socket) => {
    socket.on('join', (data) => socket.join(data.room))
    socket.join(`user:${socket.data.userId}`)
    socket.join(socket.data.tenantId)
  })
}
