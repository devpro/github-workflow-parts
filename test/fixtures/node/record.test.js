const assert = require("node:assert");
const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const test = require("node:test");

test("the script names are recorded in order", (t) => {
  // runs the script in another directory, because the custom tests of the workflow read the log of this one
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "record-"));
  t.after(() => fs.rmSync(directory, { recursive: true }));
  for (const name of ["lint", "build"]) {
    execFileSync(process.execPath, [path.join(__dirname, "record.js"), name], { cwd: directory });
  }
  assert.strictEqual(fs.readFileSync(path.join(directory, "report", "scripts.log"), "utf8"), "lint\nbuild\n");
});
