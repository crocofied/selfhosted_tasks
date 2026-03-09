import db from "../db";
import { randomUUID } from "crypto";

export function registerListRoutes(app: any) {
  // GET all lists
  app.get("/api/lists", () => {
    const lists = db
      .query(
        `SELECT * FROM task_lists ORDER BY position ASC, created_at ASC`
      )
      .all();
    return Response.json(lists);
  });

  // POST create list
  app.post("/api/lists", async (req: Request) => {
    const body = await req.json();
    if (!body.title?.trim()) {
      return Response.json({ error: "title required" }, { status: 400 });
    }
    const id = randomUUID();
    const maxPos = (
      db.query(`SELECT COALESCE(MAX(position), -1) as m FROM task_lists`).get() as any
    ).m;
    db.query(
      `INSERT INTO task_lists (id, title, position) VALUES ($id, $title, $position)`
    ).run({ $id: id, $title: body.title.trim(), $position: maxPos + 1 });
    const list = db.query(`SELECT * FROM task_lists WHERE id = $id`).get({ $id: id });
    return Response.json(list, { status: 201 });
  });

  // PUT update list
  app.put("/api/lists/:id", async (req: Request, params: { id: string }) => {
    const body = await req.json();
    const existing = db
      .query(`SELECT * FROM task_lists WHERE id = $id`)
      .get({ $id: params.id });
    if (!existing) return Response.json({ error: "not found" }, { status: 404 });

    const title = body.title?.trim() ?? (existing as any).title;
    db.query(
      `UPDATE task_lists SET title = $title, updated_at = datetime('now') WHERE id = $id`
    ).run({ $title: title, $id: params.id });
    return Response.json(
      db.query(`SELECT * FROM task_lists WHERE id = $id`).get({ $id: params.id })
    );
  });

  // DELETE list
  app.delete("/api/lists/:id", (_req: Request, params: { id: string }) => {
    const existing = db
      .query(`SELECT * FROM task_lists WHERE id = $id`)
      .get({ $id: params.id });
    if (!existing) return Response.json({ error: "not found" }, { status: 404 });
    db.query(`DELETE FROM task_lists WHERE id = $id`).run({ $id: params.id });
    return new Response(null, { status: 204 });
  });

  // POST reorder lists
  app.post("/api/lists/reorder", async (req: Request) => {
    const body = await req.json();
    // body: { ids: string[] }
    if (!Array.isArray(body.ids)) {
      return Response.json({ error: "ids array required" }, { status: 400 });
    }
    const stmt = db.prepare(
      `UPDATE task_lists SET position = $pos, updated_at = datetime('now') WHERE id = $id`
    );
    for (let i = 0; i < body.ids.length; i++) {
      stmt.run({ $pos: i, $id: body.ids[i] });
    }
    return Response.json({ ok: true });
  });
}
