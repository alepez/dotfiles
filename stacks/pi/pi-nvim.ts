import net from "node:net";
import fs from "node:fs";
import path from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

export default function (pi: ExtensionAPI) {
  const socketPath = path.join(process.env.HOME!, ".local", "share", "pi-nvim.sock");
  let server: net.Server | undefined;

  pi.on("session_start", async () => {
    fs.mkdirSync(path.dirname(socketPath), { recursive: true, mode: 0o700 });
    try {
      fs.unlinkSync(socketPath);
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
    }

    server = net.createServer((connection) => {
      connection.setEncoding("utf8");
      let input = "";
      connection.on("data", (chunk) => {
        input += chunk;
        if (input.length > 16_384) {
          connection.end("ERR message too long\n");
          return;
        }
        const newline = input.indexOf("\n");
        if (newline < 0) return;
        const message = input.slice(0, newline).trim();
        if (!message) {
          connection.end("ERR empty message\n");
          return;
        }
        pi.sendUserMessage(message, { deliverAs: "followUp" });
        connection.end("OK\n");
      });
    });
    server.listen(socketPath, () => fs.chmodSync(socketPath, 0o600));
  });

  const cleanup = () => {
    server?.close();
    try {
      fs.unlinkSync(socketPath);
    } catch {
      // Already removed.
    }
  };
  pi.on("session_shutdown", cleanup);
  process.once("exit", cleanup);
}
