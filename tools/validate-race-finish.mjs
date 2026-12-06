#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const constants = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");
const physics = fs.readFileSync(path.join(projectRoot, "src/game/physics.asm"), "utf8");
const ai = fs.readFileSync(path.join(projectRoot, "src/game/ai.asm"), "utf8");
const state = fs.readFileSync(path.join(projectRoot, "src/game/state.asm"), "utf8");
const flow = fs.readFileSync(path.join(projectRoot, "src/game/flow.asm"), "utf8");

function constant(name) {
  const match = constants.match(new RegExp(`^${name}\\s+equ\\s+(\\d+)$`, "m"));
  if (!match) throw new Error(`Missing numeric constant: ${name}`);
  return Number(match[1]);
}

function sourceBlock(source, start, end) {
  const begin = source.indexOf(`${start}:`);
  const finish = source.indexOf(`${end}:`, begin);
  if (begin < 0 || finish < 0) throw new Error(`Missing assembly block ${start}..${end}`);
  return source.slice(begin, finish);
}

const carCount = constant("CAR_COUNT");
const raceLaps = constant("RACE_LAPS");
const finishersToEnd = constant("RACE_FINISHERS_TO_END");
const recordFinish = sourceBlock(physics, "RecordCurrentCarFinish", "RollbackCurrentCarPosition");
const finishCoast = sourceBlock(physics, "TickCurrentCarFinishCoast", "RecordCurrentCarFinish");
const updatePosition = sourceBlock(physics, "UpdateRacePosition", "UpdateRacePositionDone")
  + physics.slice(physics.indexOf("UpdateRacePositionDone:"), physics.indexOf("UpdateRacePositionDone:") + 40);
const finishCallCount = [...(physics + ai).matchAll(/jsr\s+RecordCurrentCarFinish/g)].length;
const resultsFlow = sourceBlock(flow, "RunResultsFrame", "CheckAttractRaceEnd");
const errors = [];

if (carCount !== 4 || raceLaps !== 3 || finishersToEnd !== 3) {
  errors.push("race must use four cars, three laps, and end on the third finisher");
}
if (!/^RaceFinishCount:/m.test(state) || !/clr\s+RaceFinishCount/.test(physics)) {
  errors.push("the per-race finisher counter must exist and reset at race initialization");
}
if (finishCallCount !== 2) {
  errors.push("both player and drone final-lap paths must record exactly one finish");
}
if (!/inc\s+RaceFinishCount/.test(recordFinish)
  || !/sta\s+b,x\s+lda\s+HumanCount\s+cmpa\s+#1\s+beq\s+RecordCurrentCarFinishEndRace/.test(recordFinish)
  || !/cmpa\s+#RACE_FINISHERS_TO_END/.test(recordFinish)
  || !/lda\s+#RACE_PHASE_FINISHED\s+sta\s+RacePhase/.test(recordFinish)
  || !/cmpb\s+HumanCount\s+bhs\s+RecordCurrentCarFinishCheckEnd/.test(recordFinish)) {
  errors.push("the finish recorder must end when the player or three drones finish and classify the player fourth when needed");
}
if (/sta\s+RacePhase/.test(finishCoast)) {
  errors.push("post-line coasting must not control when the race ends");
}
if (!/lda\s+CarLap,y\s+cmpa\s+#RACE_LAPS\s+bhs\s+UpdateRacePositionDone/.test(updatePosition)) {
  errors.push("the player's recorded finish place must remain frozen after lap three");
}
if (!/jsr\s+AdvanceCircuit\s+jmp\s+ReturnToTrackSelection/.test(resultsFlow)
  || /StartNewRace/.test(resultsFlow)) {
  errors.push("results confirmation must select the next circuit without starting it");
}

// Exercise every finishing order. The player ends the heat in any position;
// otherwise three preceding drones end it and assign the player fourth.
function permutations(values) {
  if (values.length === 1) return [values];
  return values.flatMap((value, index) => permutations(values.toSpliced(index, 1))
    .map((suffix) => [value, ...suffix]));
}

for (const order of permutations([...Array(carCount).keys()])) {
  for (const humans of [1, 2]) {
    let count = 0;
    const places = Array(humans).fill(carCount);
    for (const car of order) {
      count += 1;
      if (car < humans) places[car] = count;
      if (count === finishersToEnd || (humans === 1 && car === 0)) break;
    }
    const expected = humans === 2 ? finishersToEnd : Math.min(order.indexOf(0) + 1, finishersToEnd);
    if (count !== expected || places.some((place, car) => place !== order.indexOf(car) + 1)) {
      errors.push(`incorrect ${humans}-player results for order ${order}`);
    }
  }
}

if (errors.length) {
  for (const error of errors) console.error(`error: ${error}`);
  process.exit(1);
}

console.log("Race finish contract validated");
console.log(`  ${raceLaps} laps, player finish or ${finishersToEnd} preceding drones ends the race`);
console.log("  all 24 two-player orders end on finisher three with both human positions classified");
console.log("  results confirmation opens the selector on the next circuit");
