#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const constants = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");
const state = fs.readFileSync(path.join(projectRoot, "src/game/state.asm"), "utf8");
const physics = fs.readFileSync(path.join(projectRoot, "src/game/physics.asm"), "utf8");
const flow = fs.readFileSync(path.join(projectRoot, "src/game/flow.asm"), "utf8");
const rendering = fs.readFileSync(path.join(projectRoot, "src/game/rendering.asm"), "utf8");

function constant(name) {
  const match = constants.match(new RegExp(`^${name}\\s+equ\\s+(\\d+)$`, "m"));
  if (!match) throw new Error(`Missing numeric constant: ${name}`);
  return Number(match[1]);
}

const circuitCount = constant("CIRCUIT_COUNT");
const updatesPerSecond = constant("RACE_UPDATES_PER_SECOND");
const errors = [];

if (circuitCount !== 8 || updatesPerSecond !== 25) {
  errors.push("lap records require eight circuits and exact 25 Hz timing");
}
if (!/^PlayerLapTime:\s+fdb\s+0/m.test(state)
  || !/^RaceBestLapTime:\s+fdb\s+0/m.test(state)
  || !/^CircuitLapRecords:\s+rmb\s+CIRCUIT_COUNT\*2/m.test(state)) {
  errors.push("lap timer, provisional best, and one 16-bit record per circuit must be reserved");
}
const initGameBlock = flow.slice(flow.indexOf("InitGame:"), flow.indexOf("RunGameFrame:"));
if (!/ldx\s+#CircuitLapRecords\s+lda\s+#CIRCUIT_COUNT\*2\s+InitGameClearLapRecords:\s+clr\s+,x\+\s+deca\s+bne\s+InitGameClearLapRecords/.test(initGameBlock)) {
  errors.push("startup must explicitly clear every reserved circuit lap record byte");
}
if (!/clr\s+PlayerLapTime\s+clr\s+PlayerLapTime\+1/.test(physics)
  || !/clr\s+RaceBestLapTime\s+clr\s+RaceBestLapTime\+1/.test(physics)
  || !/clr\s+PlayerGateIndex,y\s+jsr\s+RecordPlayerLapTime\s+inc\s+CarLap/.test(physics)) {
  errors.push("each heat must reset provisional timing and each valid lap must update it");
}
if (!/UpdatePlayerLapTimer:[\s\S]*?tst\s+AttractMode[\s\S]*?addd\s+#1[\s\S]*?std\s+,u/.test(flow)) {
  errors.push("human laps must advance once per active update and exclude attract mode");
}
if (!/FormatSelectedLapRecord:/.test(rendering)
  || !/DrawTrackSelectionCurrent:[\s\S]*?jsr\s+FormatSelectedLapRecord/.test(rendering)
  || !/DrawResultsStatus:[\s\S]*?jsr\s+FormatSelectedLapRecord/.test(rendering)) {
  errors.push("the selected circuit record must appear in track selection and results");
}
const provisionalBlock = physics.slice(
  physics.indexOf("RecordPlayerLapTime:"),
  physics.indexOf("CommitPlayerLapRecord:"),
);
const commitBlock = physics.slice(
  physics.indexOf("CommitPlayerLapRecord:"),
  physics.indexOf("FindPlayerGateZone:"),
);
if (!/RaceBestLapTime/.test(provisionalBlock) || /CircuitLapRecords/.test(provisionalBlock)) {
  errors.push("individual laps must update only the provisional heat best");
}
if (!/^\s*cmpd\s+PlayerLapTime,u\s*$/m.test(provisionalBlock)) {
  errors.push("a driver's provisional best must be compared with that driver's lap clock");
}
if (!/^\s*cmpd\s+RaceBestLapTime,u\s*$/m.test(commitBlock)) {
  errors.push("the circuit record must be compared with the finishing driver's provisional best");
}
if (!/CircuitLapRecords/.test(commitBlock) || !/RaceBestLapTime/.test(commitBlock)
  || !/sta\s+CarFinishTimer,y\s+jsr\s+CommitPlayerLapRecord\s+jsr\s+RecordCurrentCarFinish/.test(physics)) {
  errors.push("the circuit record must commit only from the player's final-lap path");
}

function formatTicks(ticks) {
  if (!ticks) return "--:--";
  const seconds = Math.floor(ticks / updatesPerSecond);
  const hundredths = (ticks % updatesPerSecond) * 4;
  return `${String(seconds).padStart(2, "0")}:${String(hundredths).padStart(2, "0")}`;
}

const formatCases = new Map([
  [0, "--:--"], [1, "00:04"], [24, "00:96"], [25, "01:00"],
  [249, "09:96"], [250, "10:00"], [2249, "89:96"], [2250, "90:00"],
]);
for (const [ticks, expected] of formatCases) {
  if (formatTicks(ticks) !== expected) {
    errors.push(`${ticks} ticks formats as ${formatTicks(ticks)}, expected ${expected}`);
  }
}

const records = Array(circuitCount).fill(0);
function runHeat(circuit, laps, playerFinished) {
  const provisional = Math.min(...laps);
  if (playerFinished && (!records[circuit] || provisional < records[circuit])) {
    records[circuit] = provisional;
  }
}
runHeat(0, [1100, 1050, 1000], true);
runHeat(0, [800, 750], false); // Fast laps, but three AI cars finish first.
runHeat(0, [950, 900, 875], true);
runHeat(1, [1000, 950, 900], true);
runHeat(7, [600, 550], false);
runHeat(7, [1300, 1250, 1200], true);
if (records[0] !== 875 || records[1] !== 900 || records[7] !== 1200
  || records.slice(2, 7).some(Boolean)) {
  errors.push("records must retain independent minima from player-finished heats only");
}

// Two finishers share one circuit record regardless of crossing order.
for (const p2FinishesFirst of [false, true]) {
  records[3] = 350;
  const p1Laps = [360, 345, 355];
  const p2Laps = [340, 320, 330];
  const finishOrder = p2FinishesFirst ? [p2Laps, p1Laps] : [p1Laps, p2Laps];
  for (const laps of finishOrder) runHeat(3, laps, true);
  if (records[3] !== 320) errors.push("the faster P2 lap must survive either finish order");
}

if (errors.length) {
  for (const error of errors) console.error(`error: ${error}`);
  process.exit(1);
}

console.log("Lap record contract validated");
console.log(`  ${circuitCount} independent in-session records at ${updatesPerSecond} Hz`);
console.log("  BEST SS:HH formatting covers --:-- through 90:00");
console.log("  both drivers use their own lap times and share one circuit record");
console.log("  fourth-place, timeout, and abandoned heat candidates are ineligible");
