import db from "../db";
import { randomUUID } from "crypto";

export function registerTaskRoutes(app: any) {
  // GET tasks for a list
  app.get("/api/lists/:listId/tasks", (_req: Request, params: { listId: string }) => {
    const list = db
      .query(`SELECT id FROM task_lists WHERE id = $id`)
      .get({ $id: params.listId });
    if (!list) return Response.json({ error: "list not found" }, { status: 404 });

    const tasks = db
      .query(
        `SELECT * FROM tasks WHERE list_id = $listId ORDER BY position ASC, created_at ASC`
      )
      .all({ $listId: params.listId });
    return Response.json(tasks);
  });

  // POST create task
  app.post("/api/lists/:listId/tasks", async (req: Request, params: { listId: string }) => {
    const list = db
      .query(`SELECT id FROM task_lists WHERE id = $id`)
      .get({ $id: params.listId });
    if (!list) return Response.json({ error: "list not found" }, { status: 404 });

    const body = await req.json();
    if (!body.title?.trim()) {
      return Response.json({ error: "title required" }, { status: 400 });
    }
    const id = randomUUID();
    const maxPos = (
      db
        .query(
          `SELECT COALESCE(MAX(position), -1) as m FROM tasks WHERE list_id = $listId`
        )
        .get({ $listId: params.listId }) as any
    ).m;

    db.query(
      `INSERT INTO tasks (id, list_id, title, description, completed, position)
       VALUES ($id, $listId, $title, $description, $completed, $position)`
    ).run({
      $id: id,
      $listId: params.listId,
      $title: body.title.trim(),
      $description: body.description ?? "",
      $completed: body.completed ? 1 : 0,
      $position: maxPos + 1,
    });
    const task = db.query(`SELECT * FROM tasks WHERE id = $id`).get({ $id: id });
    return Response.json(task, { status: 201 });
  });

  // PUT update task
  app.put(
    "/api/lists/:listId/tasks/:id",
    async (req: Request, params: { listId: string; id: string }) => {
      const existing = db
        .query(`SELECT * FROM tasks WHERE id = $id AND list_id = $listId`)
        .get({ $id: params.id, $listId: params.listId });
      if (!existing) return Response.json({ error: "not found" }, { status: 404 });

      const body = await req.json();
      const e = existing as any;
      const title = body.title?.trim() ?? e.title;
      const description = body.description ?? e.description;
      const completed = body.completed !== undefined ? (body.completed ? 1 : 0) : e.completed;

      db.query(
        `UPDATE tasks
         SET title = $title, description = $description, completed = $completed,
             updated_at = datetime('now')
         WHERE id = $id`
      ).run({ $title: title, $description: description, $completed: completed, $id: params.id });

      return Response.json(
        db.query(`SELECT * FROM tasks WHERE id = $id`).get({ $id: params.id })
      );
    }
  );

  // DELETE task
  app.delete(
    "/api/lists/:listId/tasks/:id",
    (_req: Request, params: { listId: string; id: string }) => {
      const existing = db
        .query(`SELECT id FROM tasks WHERE id = $id AND list_id = $listId`)
        .get({ $id: params.id, $listId: params.listId });
      if (!existing) return Response.json({ error: "not found" }, { status: 404 });
      db.query(`DELETE FROM tasks WHERE id = $id`).run({ $id: params.id });
      return new Response(null, { status: 204 });
    }
  );

  // POST reorder tasks in a list
  app.post(
    "/api/lists/:listId/tasks/reorder",
    async (req: Request, params: { listId: string }) => {
      const body = await req.json();
      if (!Array.isArray(body.ids)) {
        return Response.json({ error: "ids array required" }, { status: 400 });
      }
      const stmt = db.prepare(
        `UPDATE tasks SET position = $pos, updated_at = datetime('now') WHERE id = $id AND list_id = $listId`
      );
      for (let i = 0; i < body.ids.length; i++) {
        stmt.run({ $pos: i, $id: body.ids[i], $listId: params.listId });
      }
      return Response.json({ ok: true });
    }
  );

  // GET full sync snapshot
  app.get("/api/sync", () => {
    const lists = db
      .query(`SELECT * FROM task_lists ORDER BY position ASC`)
      .all() as any[];
    const tasks = db
      .query(`SELECT * FROM tasks ORDER BY list_id, position ASC`)
      .all() as any[];
    return Response.json({ lists, tasks });
  });

  // POST bulk sync (from mobile)
  app.post("/api/sync", async (req: Request) => {
    const body = await req.json();
    // body: { lists: [...], tasks: [...] }
    // Upsert all lists and tasks from client

    db.transaction(() => {
      for (const list of body.lists ?? []) {
        const exists = db
          .query(`SELECT id FROM task_lists WHERE id = $id`)
          .get({ $id: list.id });
        if (exists) {
          db.query(
            `UPDATE task_lists SET title = $title, position = $position, updated_at = $updated_at WHERE id = $id`
          ).run({
            $id: list.id,
            $title: list.title,
            $position: list.position ?? 0,
            $updated_at: list.updated_at ?? new Date().toISOString(),
          });
        } else {
          db.query(
            `INSERT INTO task_lists (id, title, position, created_at, updated_at)
             VALUES ($id, $title, $position, $created_at, $updated_at)`
          ).run({
            $id: list.id,
            $title: list.title,
            $position: list.position ?? 0,
            $created_at: list.created_at ?? new Date().toISOString(),
            $updated_at: list.updated_at ?? new Date().toISOString(),
          });
        }
      }

      for (const task of body.tasks ?? []) {
        const exists = db
          .query(`SELECT id FROM tasks WHERE id = $id`)
          .get({ $id: task.id });
        if (exists) {
          db.query(
            `UPDATE tasks SET list_id=$listId, title=$title, description=$description,
             completed=$completed, position=$position, updated_at=$updated_at WHERE id=$id`
          ).run({
            $id: task.id,
            $listId: task.list_id,
            $title: task.title,
            $description: task.description ?? "",
            $completed: task.completed ? 1 : 0,
            $position: task.position ?? 0,
            $updated_at: task.updated_at ?? new Date().toISOString(),
          });
        } else {
          db.query(
            `INSERT INTO tasks (id, list_id, title, description, completed, position, created_at, updated_at)
             VALUES ($id, $listId, $title, $description, $completed, $position, $created_at, $updated_at)`
          ).run({
            $id: task.id,
            $listId: task.list_id,
            $title: task.title,
            $description: task.description ?? "",
            $completed: task.completed ? 1 : 0,
            $position: task.position ?? 0,
            $created_at: task.created_at ?? new Date().toISOString(),
            $updated_at: task.updated_at ?? new Date().toISOString(),
          });
        }
      }
    })();

    // Return current server state
    const lists = db.query(`SELECT * FROM task_lists ORDER BY position ASC`).all();
    const tasks = db.query(`SELECT * FROM tasks ORDER BY list_id, position ASC`).all();
    return Response.json({ lists, tasks });
  });
}
