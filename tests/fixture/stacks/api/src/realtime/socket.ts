import { Server } from 'socket.io';
import type { Server as HttpServer } from 'http';

export function attachRealtime(httpServer: HttpServer) {
  const io = new Server(httpServer, { cors: { origin: '*' } });
  io.use(authenticateSocket);
  io.on('connection', (socket) => {
    socket.join(`user:${socket.data.userId}`);
    socket.on('join', (room: string) => {
      socket.join(room);
    });
    socket.on('subscribe', async (data: { roomId: string }) => {
      if (await canJoin(socket.data.userId, data.roomId)) socket.join(`room:${data.roomId}`);
    });
  });
}
