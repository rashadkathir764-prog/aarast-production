#!/usr/bin/env node
// D191: writes the Dokploy Environment for production from .env.example,
// with a new strong random value for every secret and the database URLs
// built from those passwords. It prints names only, never a value.
//
//   node deploy/dokploy/scripts/generate-env.mjs <output-file>
//
// The output file holds live secrets: write it outside the repository, paste
// its content into Dokploy → the Compose service → Environment, and keep it
// somewhere private. Running it again makes all-new secrets; after the first
// deploy that would lock the backend out of its own database.
import { randomBytes } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, isAbsolute, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const output = process.argv[2];
if (!output) {
  console.error("usage: generate-env.mjs <output-file>");
  process.exit(2);
}
const target = resolve(output);
const repository = resolve(dirname(fileURLToPath(import.meta.url)), "../../..");
const inside = relative(repository, target);
if (inside === "" || (!inside.startsWith("..") && !isAbsolute(inside))) {
  console.error("refused: the file would hold live secrets inside the repository");
  process.exit(2);
}
if (existsSync(target)) {
  console.error("refused: the file exists; new secrets would break a deployed database");
  process.exit(2);
}

const secret = (bytes = 32) => randomBytes(bytes).toString("hex");
const alphanumeric = (length) => {
  const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
  return Array.from(randomBytes(length), (byte) => letters[byte % letters.length]).join("");
};

const generated = {
  POSTGRES_OWNER_PASSWORD: secret(),
  AARAST_DB_MIGRATOR_PASSWORD: secret(),
  AARAST_DB_RUNTIME_PASSWORD: secret(),
  JWT_ACCESS_SECRET: secret(48),
  JWT_REFRESH_SECRET: secret(48),
  AUTH_LOGIN_THROTTLE_PEPPER: secret(),
  CONTRIBUTION_ACTOR_REF_SECRET: secret(),
  METRICS_TOKEN: secret(),
  AARAST_MEDIA_ROOT_USER: `aarast-root-${alphanumeric(8).toLowerCase()}`,
  AARAST_MEDIA_ROOT_PASSWORD: secret(),
  AARAST_MEDIA_ACCESS_KEY_ID: alphanumeric(20),
  // MinIO takes a service-account secret of 8 to 40 characters
  // (deploy/media/init.sh refuses a longer one): 20 bytes, 40 hex.
  AARAST_MEDIA_SECRET_ACCESS_KEY: secret(20),
};

const example = readFileSync(resolve(repository, "deploy/dokploy/.env.example"), "utf8");
const values = new Map();
for (const line of example.split(/\r?\n/)) {
  const match = /^([A-Z0-9_]+)=(.*)$/.exec(line);
  if (match) values.set(match[1], match[2]);
}
for (const [name, value] of Object.entries(generated)) {
  if (!values.has(name)) throw new Error(`${name} is not in .env.example`);
  values.set(name, value);
}
const databaseUrl = (user, password) =>
  `postgresql://${user}:${encodeURIComponent(password)}@postgres:5432/${values.get("POSTGRES_DB")}?schema=public`;
values.set("AARAST_DB_MIGRATOR_DATABASE_URL",
  databaseUrl(values.get("AARAST_DB_MIGRATOR_USER"), values.get("AARAST_DB_MIGRATOR_PASSWORD")));
values.set("AARAST_DB_RUNTIME_DATABASE_URL",
  databaseUrl(values.get("AARAST_DB_RUNTIME_USER"), values.get("AARAST_DB_RUNTIME_PASSWORD")));

// The same limits deploy/media/init.sh enforces before MinIO sees them.
if (values.get("AARAST_MEDIA_ACCESS_KEY_ID").length > 20 ||
    values.get("AARAST_MEDIA_SECRET_ACCESS_KEY").length > 40) {
  throw new Error("media service-account credentials exceed MinIO's limits");
}

const placeholders =[...values].filter(([, value]) => /replace|change-?me/i.test(value));
if (placeholders.length > 0) {
  throw new Error(`placeholders left: ${placeholders.map(([name]) => name).join(", ")}`);
}

writeFileSync(target, [...values].map(([name, value]) => `${name}=${value}`).join("\n") + "\n",
  { encoding: "utf8", flag: "wx", mode: 0o600 });
const empty = [...values].filter(([, value]) => value === "").map(([name]) => name);
console.log(`wrote ${values.size} values; new secrets: ${Object.keys(generated).join(", ")}`);
console.log(`left empty (each feature stays off until it is filled): ${empty.join(", ")}`);
