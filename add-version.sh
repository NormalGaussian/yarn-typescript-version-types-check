#!/usr/bin/env bash
# Adds a new workspace for a given TypeScript version.
# Usage: ./add-version.sh <version>      e.g. ./add-version.sh 6.0.0
set -eu

cd "$(dirname "$0")"

version="${1:-}"
if [ -z "$version" ]; then
  echo "Usage: $0 <typescript-version>   e.g. $0 6.0.0" >&2
  exit 1
fi

slug="${version//./-}"
name="pkg-${slug}"
dir="packages/${name}"

if [ -e "$dir" ]; then
  echo "Workspace $dir already exists" >&2
  exit 1
fi

# Verify the requested TypeScript version actually exists on npm before scaffolding.
if ! npm view "typescript@${version}" version >/dev/null 2>&1 \
   || [ -z "$(npm view "typescript@${version}" version 2>/dev/null)" ]; then
  echo "typescript@${version} not found on npm" >&2
  exit 1
fi

mkdir -p "${dir}/src"

cat >"${dir}/package.json" <<EOF
{
  "name": "${name}",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "build": "tsc --project ./tsconfig.json"
  },
  "devDependencies": {
    "@types/node": "*",
    "typescript": "${version}"
  }
}
EOF

cat >"${dir}/tsconfig.json" <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "strict": true,
    "rootDir": "./src",
    "outDir": "./dist"
  },
  "include": ["src"]
}
EOF

cat >"${dir}/src/index.ts" <<'EOF'
import { join } from "node:path";

export function example(): string {
  return join(process.cwd(), "example");
}
EOF

echo "Created workspace ${name} (typescript ${version})"
echo "Running yarn install..."
if ! yarn install; then
  echo "yarn install failed; rolling back ${dir}" >&2
  rm -rf "$dir"
  yarn install >/dev/null 2>&1 || true
  exit 1
fi

echo "Done. Run ./test.sh to compile all packages."
