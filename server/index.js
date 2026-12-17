import http from "node:http";
import { randomUUID } from "node:crypto";
import { WebSocketServer, WebSocket } from "ws";

const PORT = Number(process.env.PORT || 10000);
const MAX_PLAYERS_PER_ROOM = 8;
const clients = new Map();

const server = http.createServer((req, res) => {
  if (req.url === "/health") {
    res.writeHead(200, { "content-type": "application/json" });
    res.end(JSON.stringify({ ok: true, game: "NEON RUSH", players: clients.size }));
    return;
  }
  res.writeHead(200, { "content-type": "text/plain" });
  res.end("NEON RUSH multiplayer server");
});

const wss = new WebSocketServer({ server, path: "/race" });

function roomForNewPlayer() {
  const counts = new Map();
  for (const player of clients.values()) counts.set(player.room, (counts.get(player.room) || 0) + 1);
  for (const [room, count] of counts) if (count < MAX_PLAYERS_PER_ROOM) return room;
  return `NR-${Math.floor(Date.now() / 1000).toString(36).toUpperCase()}`;
}

function send(ws, payload) {
  if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(payload));
}

function snapshot(room) {
  return [...clients.values()]
    .filter((player) => player.room === room)
    .map(({ id, name, x, z, yaw, speed }) => ({ id, name, x, z, yaw, speed }));
}

function broadcastRoom(room) {
  const payload = JSON.stringify({ type: "snapshot", players: snapshot(room) });
  for (const player of clients.values()) {
    if (player.room === room && player.ws.readyState === WebSocket.OPEN) player.ws.send(payload);
  }
}

wss.on("connection", (ws) => {
  let playerId = null;
  ws.on("message", (raw) => {
    let message;
    try { message = JSON.parse(raw.toString()); }
    catch { send(ws, { type: "error", message: "Invalid message format" }); return; }

    if (message.type === "join" && !playerId) {
      if (clients.size >= 500) {
        send(ws, { type: "error", message: "Server is full" });
        ws.close(1013, "Server full");
        return;
      }
      playerId = randomUUID().slice(0, 8);
      const room = roomForNewPlayer();
      clients.set(playerId, {
        id: playerId,
        name: String(message.name || "Racer").slice(0, 18),
        room, ws, x: 34, z: 0, yaw: Math.PI, speed: 0
      });
      send(ws, { type: "welcome", id: playerId, room });
      broadcastRoom(room);
      return;
    }

    if (message.type === "state" && playerId && clients.has(playerId)) {
      const player = clients.get(playerId);
      const x = Number(message.x), z = Number(message.z);
      const yaw = Number(message.yaw), speed = Number(message.speed);
      if ([x, z, yaw, speed].every(Number.isFinite)) {
        player.x = Math.max(-150, Math.min(150, x));
        player.z = Math.max(-150, Math.min(150, z));
        player.yaw = Math.max(-Math.PI * 8, Math.min(Math.PI * 8, yaw));
        player.speed = Math.max(-20, Math.min(80, speed));
      }
    }
  });

  ws.on("close", () => {
    if (!playerId || !clients.has(playerId)) return;
    const room = clients.get(playerId).room;
    clients.delete(playerId);
    broadcastRoom(room);
  });
  ws.on("error", () => {
    if (playerId && clients.has(playerId)) clients.delete(playerId);
  });
});

const heartbeat = setInterval(() => {
  for (const room of new Set([...clients.values()].map((player) => player.room))) broadcastRoom(room);
}, 50);

server.listen(PORT, "0.0.0.0", () => process.stdout.write(`NEON RUSH server listening on ${PORT}\n`));
process.on("SIGTERM", () => {
  clearInterval(heartbeat);
  for (const player of clients.values()) player.ws.close(1001, "Server shutting down");
  server.close(() => process.exit(0));
});
