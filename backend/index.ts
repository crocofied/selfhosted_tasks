import { registerListRoutes } from "./src/routes/lists";
import { registerTaskRoutes } from "./src/routes/tasks";

const PORT = parseInt(process.env.PORT ?? "3000");
const CORS_ORIGIN = process.env.CORS_ORIGIN ?? "*";

// Minimal router
type Handler = (req: Request, params: Record<string, string>) => Response | Promise<Response>;

interface Route {
  method: string;
  pattern: URLPattern;
  handler: Handler;
}

const routes: Route[] = [];

function addRoute(method: string, path: string, handler: Handler) {
  const pattern = new URLPattern({ pathname: path });
  routes.push({ method, pattern, handler });
}

const app = {
  get: (path: string, handler: Handler) => addRoute("GET", path, handler),
  post: (path: string, handler: Handler) => addRoute("POST", path, handler),
  put: (path: string, handler: Handler) => addRoute("PUT", path, handler),
  delete: (path: string, handler: Handler) => addRoute("DELETE", path, handler),
};

registerListRoutes(app);
registerTaskRoutes(app);

function corsHeaders() {
  return {
    "Access-Control-Allow-Origin": CORS_ORIGIN,
    "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
  };
}

Bun.serve({
  port: PORT,
  async fetch(req) {
    const url = new URL(req.url);

    // CORS preflight
    if (req.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders() });
    }

    for (const route of routes) {
      if (route.method !== req.method) continue;
      const match = route.pattern.exec({ pathname: url.pathname });
      if (!match) continue;

      const params = match.pathname.groups as Record<string, string>;
      try {
        const res = await route.handler(req, params);
        const headers = new Headers(res.headers);
        for (const [k, v] of Object.entries(corsHeaders())) {
          headers.set(k, v);
        }
        return new Response(res.body, { status: res.status, headers });
      } catch (err) {
        console.error(err);
        return Response.json(
          { error: "internal server error" },
          { status: 500, headers: corsHeaders() }
        );
      }
    }

    return Response.json({ error: "not found" }, { status: 404, headers: corsHeaders() });
  },
});

console.log(`Task API running on http://localhost:${PORT}`);
