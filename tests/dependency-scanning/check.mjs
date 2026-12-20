// Checks the SBOMs in a directory against the contract Krino reads, and that the synthetic lockfiles
// beside this file gave every package.
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const here = "tests/dependency-scanning";
const maven = ["lib-a@1.0", "lib-b@1.1", "lib-c@2.0", "native-g@4.0", "opt-h@5.0", "range-l@1.5"];
const expected = {
  [`${here}/web/package-lock.json`]: [
    "pkg:npm/%40kw-scope/trans-b@2.0.0",
    "pkg:npm/kw-dev-c@3.1.0",
    "pkg:npm/kw-prod-a@1.2.3",
  ],
  [`${here}/go/go.mod`]: [
    "pkg:golang/example.invalid/fork/prod-a@v1.2.4",
    "pkg:golang/example.invalid/kw/Mixed/v2@v2.0.1",
    "pkg:golang/example.invalid/kw/trans-b@v0.0.0-20250101000000-aaaaaaaaaaaa",
  ],
  [`${here}/java/maven.graph.json`]: [...maven, "run-i@6.0", "test-d@3.0"].map(
    (name) => `pkg:maven/example.kw/${name}`,
  ),
};

const directory = process.argv[2];
const found = {};
for (const name of readdirSync(directory)) {
  assert.match(name, /^krino-sbom-.+\.cdx\.json$/);
  const sbom = JSON.parse(readFileSync(join(directory, name), "utf8"));
  assert.equal(sbom.bomFormat, "CycloneDX");
  const lockfile = sbom.metadata.properties.find((p) => p.name === "krino:lockfile:path").value;
  found[lockfile] = sbom.components.map((c) => c.purl).sort();
  for (const purl of found[lockfile]) assert.match(purl, /^pkg:[a-z]+\/.+@.+$/);
}
// This repository's own lockfile is scanned too.
assert.ok(found["package-lock.json"].length > 100);
delete found["package-lock.json"];
assert.deepEqual(found, expected);
console.log("Every lockfile has its SBOM, with every package");
