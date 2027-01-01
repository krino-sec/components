// Checks a scan's artefact against the contract Krino reads, and that no finding was dropped.
//
// Usage: node check.mjs <directory> <the image's name> <os|java>
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const [directory, image, kind] = process.argv.slice(2);
const read = (name) => JSON.parse(readFileSync(join(directory, name), "utf8"));

assert.deepEqual(readdirSync(directory).sort(), ["sbom.cdx.json", "trivy.json"]);

const report = read("trivy.json");
assert.equal(report.ArtifactName, image);
assert.match(report.Metadata.ImageID, /^sha256:[0-9a-f]{64}$/);

const packages = report.Results.flatMap((r) => r.Packages ?? []);
const findings = report.Results.flatMap((r) => r.Vulnerabilities ?? []);
if (kind === "os") {
  // One with no findings is still listed, and each says which source package it came from.
  assert.deepEqual(
    packages.map((p) => [p.Name, p.SrcName]).sort(),
    [["kw-example", "kw-example"], ["libssl3", "openssl"], ["tar", "tar"]],
  );
  // The job asks Trivy for critical findings with a fix alone, in every way a repository can.
  assert.ok(findings.some((f) => f.Severity === "LOW"), "low findings are kept");
  assert.ok(findings.some((f) => !f.FixedVersion), "findings with no fix are kept");
} else {
  assert.ok(findings.some((f) => f.PkgName === "org.apache.logging.log4j:log4j-core"));
}

const sbom = read("sbom.cdx.json");
assert.equal(sbom.bomFormat, "CycloneDX");
assert.equal(sbom.metadata.component.name, image);
const purls = sbom.components.map((c) => c.purl).filter(Boolean);
for (const p of packages) assert.ok(purls.includes(p.Identifier.PURL), `${p.Name} is in the SBOM`);

console.log(`${image} has its report, with ${findings.length} findings, and its SBOM`);
