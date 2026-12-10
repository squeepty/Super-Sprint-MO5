#!/usr/bin/env node

import { decodeTrackRows, findPlayerGate, playerGateBounds, readTrackData, trackLayout } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const dataSource = readTrackData(projectRoot);
const constantsSource = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");

function labelBlock(label) {
  const match = dataSource.match(
    new RegExp(`^${label}:\\n([\\s\\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)`, "m"),
  );
  if (!match) throw new Error(`Missing assembly label: ${label}`);
  return match[1];
}

function numericToken(token) {
  const value = token.trim();
  const product = value.match(/^(\d+)\*(\d+)$/);
  if (product) return Number(product[1]) * Number(product[2]);
  return Number(value);
}

function numbers(label, directive) {
  return [...labelBlock(label).matchAll(new RegExp(`\\b${directive}\\s+([^\\n]+)`, "g"))]
    .flatMap((match) => match[1].split(",").map(numericToken));
}

function constant(name) {
  const match = constantsSource.match(new RegExp(`^${name}\\s+equ\\s+([^;\\n]+)`, "m"));
  if (!match) throw new Error(`Missing numeric constant: ${name}`);
  return match[1].trim().split("*").reduce((product, factor) => {
    const token = factor.trim();
    return product * (/^\d+$/.test(token) ? Number(token) : constant(token));
  }, 1);
}

function desiredHeading(x, y, targetX, targetY) {
  const deltaX = targetX - x;
  const deltaY = targetY - y;
  const absX = Math.min(255, Math.abs(deltaX));
  const absY = Math.min(255, Math.abs(deltaY));
  const directionX = Math.sign(deltaX);
  const directionY = Math.sign(deltaY);
  if (!directionX) return directionY < 0 ? 12 : 4;
  if (!directionY) return directionX < 0 ? 8 : 0;
  if ((absX >> 2) >= absY) return directionX < 0 ? 8 : 0;
  if ((absX >> 1) >= absY) {
    return directionX < 0
      ? (directionY < 0 ? 9 : 7)
      : (directionY < 0 ? 15 : 1);
  }
  if ((absY >> 2) >= absX) return directionY < 0 ? 12 : 4;
  if ((absY >> 1) >= absX) {
    return directionX < 0
      ? (directionY < 0 ? 11 : 5)
      : (directionY < 0 ? 13 : 3);
  }
  return directionX < 0
    ? (directionY < 0 ? 10 : 6)
    : (directionY < 0 ? 14 : 2);
}

function directionIsValid(heading, expectedHeading) {
  const difference = (heading - expectedHeading) & 15;
  return difference < 4 || difference >= 13;
}

const names = ["MONZA", "MONACO", "SUZUKA", "SPA", "IMOLA", "INTERLAGOS", "SINGAPORE", "ZANDVOORT"];
const circuitCount = 8;
const gateCount = constant("PLAYER_GATE_COUNT");
const radiusX = constant("PLAYER_GATE_RADIUS_X");
const radiusY = constant("PLAYER_GATE_RADIUS_Y");
const finishRadiusX = constant("PLAYER_FINISH_GATE_RADIUS_X");
const trackWidth = constant("TRACK_PIXEL_WIDTH");
const trackHeight = constant("TRACK_PIXEL_HEIGHT");
const carWidth = constant("CAR_SPRITE_WIDTH");
const carHeight = constant("CAR_SPRITE_HEIGHT");
const gridWidth = trackWidth - carWidth + 1;
const gridHeight = trackHeight - carHeight + 1;
const recrossExpected = numbers("CircuitPlayerRecrossExpectedGate", "fcb");
const recrossAllowed = numbers("CircuitPlayerRecrossAllowedGate", "fcb");
// Existing Classic edge bypasses detected by later gates. Wide can close these,
// but its extra road should never add a way around another checkpoint.
const classicEdgeBypasses = [[5, 7], [1, 2, 3, 4], [], [], [4, 5], [7], [7], [6]];
const errors = [];
const reports = [];

function makeRoute(circuit) {
  const waypointX = numbers(`Circuit${circuit}AiWaypointX`, "fdb");
  const waypointY = numbers(`Circuit${circuit}AiWaypointY`, "fcb");
  const startX = numbers(`Circuit${circuit}CarStartX`, "fdb")[0] / 8;
  const startY = numbers(
    circuit === 1 ? "Circuit1CarStartY" : "CircuitShiftedCarStartY",
    "fdb",
  )[0] / 8;
  const points = [
    [startX, startY],
    ...waypointX.map((x, index) => [x, waypointY[index]]),
    ...waypointX.slice(0, 5).map((x, index) => [x, waypointY[index]]),
  ];
  const samples = [];
  for (let segment = 0; segment + 1 < points.length; segment += 1) {
    const [x0, y0] = points[segment];
    const [x1, y1] = points[segment + 1];
    const steps = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0));
    if (!steps) continue;
    const heading = desiredHeading(x0, y0, x1, y1);
    for (let step = 0; step < steps; step += 1) {
      samples.push({
        x: Math.round(x0 + ((x1 - x0) * step) / steps),
        y: Math.round(y0 + ((y1 - y0) * step) / steps),
        heading,
      });
    }
  }
  const [lastX, lastY] = points.at(-1);
  samples.push({ x: lastX, y: lastY, heading: samples.at(-1).heading });
  return samples;
}

function makeTrack(circuit) {
  const rows = decodeTrackRows(labelBlock(`Circuit${circuit}TrackBits`));
  const bounds = playerGateBounds(numbers, circuit, radiusX, radiusY, finishRadiusX);
  const gateHeading = numbers(`Circuit${circuit}PlayerGateHeading`, "fcb");
  const valid = new Uint8Array(gridWidth * gridHeight);
  for (let y = 0; y < gridHeight; y += 1) {
    for (let x = 0; x < gridWidth; x += 1) {
      const onRoad = [[0, 0], [carWidth - 1, 0], [0, carHeight - 1], [carWidth - 1, carHeight - 1]]
        .every(([offsetX, offsetY]) => rows[(y + offsetY) >> 3]?.[(x + offsetX) >> 3] === "#");
      if (onRoad) valid[y * gridWidth + x] = 1;
    }
  }
  const zoneAt = (x, y) => findPlayerGate(bounds, x, y);
  return { gateHeading, valid, zoneAt };
}

const neighborOffsets = [
  [-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1],
];

function shortestPath(track, start, end, blocked) {
  const startIndex = start.y * gridWidth + start.x;
  const endIndex = end.y * gridWidth + end.x;
  if (!track.valid[startIndex] || !track.valid[endIndex]) return -1;
  const distance = new Int32Array(gridWidth * gridHeight);
  distance.fill(-1);
  const queue = new Int32Array(gridWidth * gridHeight);
  let head = 0;
  let tail = 0;
  distance[startIndex] = 0;
  queue[tail++] = startIndex;
  while (head < tail) {
    const index = queue[head++];
    if (index === endIndex) return distance[index];
    const x = index % gridWidth;
    const y = Math.floor(index / gridWidth);
    for (const [offsetX, offsetY] of neighborOffsets) {
      const nextX = x + offsetX;
      const nextY = y + offsetY;
      if (nextX < 0 || nextX >= gridWidth || nextY < 0 || nextY >= gridHeight) continue;
      const nextIndex = nextY * gridWidth + nextX;
      if (distance[nextIndex] >= 0 || !track.valid[nextIndex]) continue;
      if (nextIndex !== endIndex && blocked(nextX, nextY)) continue;
      distance[nextIndex] = distance[index] + 1;
      queue[tail++] = nextIndex;
    }
  }
  return -1;
}

for (let circuit = 1; circuit <= circuitCount; circuit += 1) {
  const track = makeTrack(circuit);
  const route = makeRoute(circuit);
  const accepted = [];
  let expected = 0;
  let currentZone = gateCount - 1;

  for (let index = 0; index < route.length && accepted.length < gateCount + 1; index += 1) {
    const sample = route[index];
    const zone = track.zoneAt(sample.x, sample.y);
    if (zone < 0) {
      currentZone = -1;
      continue;
    }
    if (zone !== currentZone) currentZone = zone;
    if (zone === expected && directionIsValid(sample.heading, track.gateHeading[zone])) {
      accepted.push({ gate: zone, index, x: sample.x, y: sample.y });
      expected = (expected + 1) & (gateCount - 1);
    }
  }

  if (accepted.length < gateCount + 1) {
    errors.push(`${names[circuit - 1]} topology route accepted only ${accepted.length}/${gateCount + 1} audit gates`);
    continue;
  }

  let minimumRatio = 1;
  let minimumPair = "";
  const edgeBypasses = [];
  for (let gate = 0; gate < gateCount; gate += 1) {
    const acceptance = accepted[gate];
    let entryIndex = acceptance.index;
    while (entryIndex > 0 && track.zoneAt(route[entryIndex - 1].x, route[entryIndex - 1].y) === gate) {
      entryIndex -= 1;
    }
    let exitIndex = acceptance.index;
    while (exitIndex + 1 < route.length
      && track.zoneAt(route[exitIndex + 1].x, route[exitIndex + 1].y) === gate) {
      exitIndex += 1;
    }
    const before = route[Math.max(0, entryIndex - 1)];
    const after = route[Math.min(route.length - 1, exitIndex + 1)];
    const expectedGate = gate;
    const bypass = shortestPath(track, before, after, (x, y) => {
      const zone = track.zoneAt(x, y);
      if (zone < 0) return false;
      if (zone === expectedGate) return true;
      return !(expectedGate === recrossExpected[circuit - 1]
        && zone === recrossAllowed[circuit - 1]);
    });
    if (bypass >= 0) {
      edgeBypasses.push(gate);
      if (trackLayout === "wide" && !classicEdgeBypasses[circuit - 1].includes(gate)) {
        errors.push(`${names[circuit - 1]} widening permits a new bypass of gate ${gate}`);
      }
    }

    if (circuit > 6) continue;
    const next = accepted[gate + 1];
    const legalDistance = next.index - acceptance.index;
    const nextGate = (gate + 1) & (gateCount - 1);
    const shortest = shortestPath(track, acceptance, next, (x, y) => {
      const zone = track.zoneAt(x, y);
      if (zone < 0 || zone === gate || zone === nextGate) return false;
      return !(nextGate === recrossExpected[circuit - 1]
        && zone === recrossAllowed[circuit - 1]);
    });
    if (shortest < 0) {
      errors.push(`${names[circuit - 1]} gates ${gate}->${nextGate} have no legal collision-map path`);
      continue;
    }
    const ratio = shortest / legalDistance;
    if (ratio < minimumRatio) {
      minimumRatio = ratio;
      minimumPair = `${gate}->${nextGate}`;
    }
    if (ratio < 0.6) {
      errors.push(`${names[circuit - 1]} gates ${gate}->${nextGate} permit a ${Math.round((1 - ratio) * 100)}% route cut`);
    }
  }

  const detail = circuit <= 6
    ? `tightest legal/shortest segment ${minimumPair} = ${minimumRatio.toFixed(2)}`
    : "crossing topology enforced by elevation validator";
  const edgeDetail = edgeBypasses.length
    ? `; downstream-detected edge bypasses ${edgeBypasses.join(",")}`
    : "";
  reports.push(`  ${names[circuit - 1]}: ${detail}${edgeDetail}`);
}

if (errors.length) {
  for (const error of errors) console.error(`error: ${error}`);
  process.exit(1);
}

console.log("Track shortcut topology validated");
for (const report of reports) console.log(report);
console.log("  no gate-to-gate collision-map cut removes 40% or more of its legal segment");
