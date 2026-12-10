import fs from "node:fs";
import path from "node:path";

export const trackLayout = process.env.TRACK_LAYOUT ?? "wide";
if (trackLayout !== "wide" && trackLayout !== "classic") {
  throw new Error("TRACK_LAYOUT must be wide or classic");
}

export function readTrackData(projectRoot) {
  const src = path.join(projectRoot, "src");
  return fs.readFileSync(path.join(src, "game/data.asm"), "utf8")
    .replace(/^[ \t]+ifdef +CLASSIC_TRACKS\n([\s\S]*?)(?:^[ \t]+else\n([\s\S]*?))?^[ \t]+endc$/gm,
      (_, classic, wide = "") => trackLayout === "classic" ? classic : wide)
    .replace(/^[ \t]+include "(game\/tracks\/(?:classic|wide)\.asm)"$/gm,
      (_, include) => fs.readFileSync(path.join(src, include), "utf8"));
}

// Expand the five MSB-first bytes on each authored track row.
export function decodeTrackRows(block) {
  return [...block.matchAll(/fcb\s+(%[01]{8}(?:,%[01]{8}){4})/g)]
    .map(([, bytes]) => bytes.replace(/[%,]/g, "").replaceAll("0", ".").replaceAll("1", "#"));
}

// Bounds are inclusive and use the car's top-left pixel, like the 6809 probe.
export function playerGateBounds(numbers, circuit, radiusX, radiusY, finishRadiusX) {
  if (trackLayout === "wide") {
    const coordinates = numbers(`Circuit${circuit}WidePlayerGateBounds`, "wide_gate");
    const bounds = [];
    for (let index = 0; index < coordinates.length; index += 4) {
      bounds.push(coordinates.slice(index, index + 4));
    }
    return bounds;
  }
  const gateXs = numbers(`Circuit${circuit}PlayerGateX`, "fdb");
  const gateYs = numbers(`Circuit${circuit}PlayerGateY`, "fcb");
  return gateXs.map((x, gate) => {
    const y = gateYs[gate];
    const horizontal = gate === gateXs.length - 1 ? finishRadiusX : radiusX;
    return [x - horizontal + 1, x + horizontal - 1, y - radiusY + 1, y + radiusY - 1];
  });
}

export function findPlayerGate(bounds, x, y) {
  return bounds.findIndex(([left, right, top, bottom]) => (
    x >= left && x <= right && y >= top && y <= bottom
  ));
}
