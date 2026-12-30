// Managed by the template: change it there. Checks the files after a turn.
// OpenCode has no hook for the end of a turn.
import { execFile } from "node:child_process";
import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";

const root = new URL("../../", import.meta.url);
const script = fileURLToPath(new URL(".config/agents/check.sh", root));
const run = promisify(execFile);

const ask = async (event) => {
  const running = run("sh", [script, "opencode"]);
  running.child.stdin.end(JSON.stringify(event));
  const { stdout } = await running;
  return JSON.parse(stdout);
};

const plugin = {
  id: "check",
  setup(ctx) {
    const cwd = ctx.location.directory;
    const controller = new AbortController();
    // The sessions that the last check sent back to work.
    const returned = new Set();

    const check = async (sessionID) => {
      const session = await ctx.session.get({ sessionID });
      if (session.parentID || session.location.directory !== cwd) {
        return;
      }
      const again = returned.delete(sessionID);
      const event = { cwd, session_id: sessionID, stop_hook_active: again };
      const { decision, reason } = await ask(event);
      if (decision === "block") {
        returned.add(sessionID);
        await ctx.session.prompt({ sessionID, text: reason });
      }
    };

    const endTurn = async (sessionID) => {
      try {
        await check(sessionID);
      } catch {
        // The turn ends without a check, as after an error of a hook.
      }
    };

    const listen = async () => {
      const types = ["session.execution.succeeded"];
      const { signal } = controller;
      for await (const { data } of ctx.event.subscribe({ signal, types })) {
        // An older branch may have no check.
        if (existsSync(script)) {
          await endTurn(data.sessionID);
        }
      }
    };

    void listen();
    return () => {
      controller.abort();
    };
  },
};

export default plugin;
