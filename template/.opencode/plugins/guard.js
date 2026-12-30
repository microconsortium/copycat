// Managed by the template: change it there. Asks the guard before each tool
// call. OpenCode has plugins in place of hooks.
import { spawnSync } from "node:child_process";
import { existsSync } from "node:fs";
import { fileURLToPath } from "node:url";

const root = new URL("../../", import.meta.url);
const script = fileURLToPath(new URL(".config/agents/guard.sh", root));

const plugin = {
  id: "guard",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", ({ input, tool }) => {
      // An older branch may have no guard.
      if (!existsSync(script)) {
        return;
      }
      const cwd = ctx.location.directory;
      const { error, status, stderr } = spawnSync("sh", [script, "opencode"], {
        encoding: "utf8",
        input: JSON.stringify({ cwd, input, tool }),
        timeout: 10_000,
      });
      if (status !== 0) {
        throw error ?? new Error(stderr);
      }
    });
  },
};

export default plugin;
