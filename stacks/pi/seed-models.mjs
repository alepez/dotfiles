import { mkdirSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";

const [path] = process.argv.slice(2);
const base = process.env.OLLAMA_BASE_URL ?? "http://ollama:11434";

const res = await fetch(`${base}/api/tags`, { signal: AbortSignal.timeout(3000) });
if (!res.ok) throw new Error(`${base}/api/tags: HTTP ${res.status}`);
const { models } = await res.json();

const config = {
  $schema: "https://pi.dev/schemas/models.schema.json",
  providers: {
    ollama: {
      baseUrl: `${base}/v1`,
      api: "openai-completions",
      apiKey: "ollama",
      models: models.map(({ name }) => ({ id: name })),
    },
  },
};

mkdirSync(dirname(path), { recursive: true });
writeFileSync(path, `${JSON.stringify(config, null, 2)}\n`);
console.error(`pi: wrote ${models.length} Ollama models to ${path}`);
