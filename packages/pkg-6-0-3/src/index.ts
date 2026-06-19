import { join } from "node:path";

export function example(): string {
  return join(process.cwd(), "example");
}
