#!/usr/bin/env node

import { decodeTrackRows, readTrackData } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const dataSource = readTrackData(projectRoot);
const physicsSource = fs.readFileSync(path.join(projectRoot, "src/game/physics.asm"), "utf8");
const constantsSource = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");

function constantValue(name) {
  const match = constantsSource.match(new RegExp(`^${name}\\s+equ\\s+(\\d+)`, "m"));
  if (!match) throw new Error(`Missing decimal assembly constant: ${name}`);
  return Number(match[1]);
}

const aiOneSpeedScale256 = constantValue("AI_ONE_SPEED_SCALE_256");
const aiPeakWaypointSpeed = constantValue("AI_PEAK_WAYPOINT_SPEED");
const aiOnePeakSpeedBonus = constantValue("AI_ONE_PEAK_SPEED_BONUS");
const aiTwoPeakSpeedBonus = constantValue("AI_TWO_PEAK_SPEED_BONUS");
const aiFastWaypointMinSpeed = constantValue("AI_FAST_WAYPOINT_MIN_SPEED");
const aiFastSectionSpeedBonus = constantValue("AI_FAST_SECTION_SPEED_BONUS");
const carMaxSpeed = constantValue("CAR_MAX_SPEED");
const crashSpeed = constantValue("CAR_CRASH_SPEED");

function labelBlock(label) {
  const match = dataSource.match(
    new RegExp(`^${label}:\\n([\\s\\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)`, "m"),
  );
  if (!match) throw new Error(`Missing assembly label: ${label}`);
  return match[1];
}

function numbers(label, directive) {
  return [...labelBlock(label).matchAll(new RegExp(`\\b${directive}\\s+([^\\n]+)`, "g"))]
    .flatMap((match) => match[1].split(",").map((value) => {
      const token = value.trim();
      if (token.startsWith("$")) return Number.parseInt(token.slice(1), 16);
      const product = token.match(/^(\d+)\*(\d+)$/);
      return product ? Number(product[1]) * Number(product[2]) : Number(token);
    }));
}

function signedByte(value) {
  return value < 128 ? value : value - 256;
}

function aiTargetSpeed(baseSpeed, carIndex) {
  let target = baseSpeed - carIndex;
  if (carIndex === 1) target = Math.floor((target * aiOneSpeedScale256) / 256);
  if (baseSpeed === aiPeakWaypointSpeed && carIndex === 1) {
    target += aiOnePeakSpeedBonus;
  } else if (baseSpeed === aiPeakWaypointSpeed && carIndex === 2) {
    target += aiTwoPeakSpeedBonus;
  }
  if (carIndex > 0
    && baseSpeed >= aiFastWaypointMinSpeed
    && !(carIndex === 2 && baseSpeed === aiPeakWaypointSpeed)) {
    target = Math.min(carMaxSpeed, target + aiFastSectionSpeedBonus);
  }
  return target;
}

const velocityX = numbers("CarVelocityX", "fcb").map(signedByte);
const velocityY = numbers("CarVelocityY", "fcb").map(signedByte);
const impactHeadings = numbers("TrackImpactHeadingByCorners", "fcb");
const waypointX = numbers("Circuit1AiWaypointX", "fdb");
const waypointY = numbers("Circuit1AiWaypointY", "fcb");
const waypointSpeed = numbers("Circuit1AiWaypointSpeed", "fcb");
const startX = numbers("Circuit1CarStartX", "fdb").map((value) => value / 8);
const startY = numbers("Circuit1CarStartY", "fdb").map((value) => value / 8);
const trackRows = decodeTrackRows(labelBlock("Circuit1TrackBits"));

if (velocityX.length !== 128 || velocityY.length !== 128) {
  throw new Error("Expected eight 16-heading velocity bands");
}

function desiredHeading(car) {
  const deltaX = waypointX[car.waypoint] - (car.x >> 3);
  const deltaY = waypointY[car.waypoint] - (car.y >> 3);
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

function roadAt(x, y) {
  return x >= 0 && x < 320 && y >= 0 && y < 176
    && trackRows[y >> 3][x >> 3] === "#";
}

function blockedCorners(car) {
  const x = car.x >> 3;
  const y = car.y >> 3;
  let mask = 0;
  if (!roadAt(x, y)) mask |= 1;
  if (!roadAt(x + 7, y)) mask |= 2;
  if (!roadAt(x, y + 7)) mask |= 4;
  if (!roadAt(x + 7, y + 7)) mask |= 8;
  return mask;
}

function impactHeading(car, corners) {
  if (corners === 6) return car.heading < 6 || car.heading >= 14 ? 2 : 10;
  if (corners === 9) return car.heading < 2 || car.heading >= 10 ? 14 : 6;
  if (corners === 15) return (car.heading + 8) & 15;
  return impactHeadings[corners];
}

function makeCar(index) {
  const initialX = startX[index] * 8;
  const initialY = startY[index] * 8;
  return {
    index,
    x: initialX,
    y: initialY,
    safeX: initialX,
    safeY: initialY,
    speed: 0,
    heading: 0,
    safeHeading: 0,
    waypoint: 0,
    laps: 0,
    grace: 0,
    escape: 0,
    stuck: 0,
    recoveries: 0,
    finishTimer: 0,
    finished: false,
    carHits: 0,
    trackHits: 0,
    lastWaypointFrame: 0,
    longestWaypointGap: 0,
  };
}

function overlaps(a, b) {
  return Math.abs(a.x - b.x) < 8 * 8 && Math.abs(a.y - b.y) < 8 * 8;
}

function run(initialFrameCounter) {
  const cars = [0, 1, 2, 3].map(makeCar);
  let frameCounter = initialFrameCounter;

  for (let frame = 1; frame <= 20000; frame += 1) {
    frameCounter = (frameCounter + 1) & 255;

    for (const car of cars.slice(1)) {
      if (car.finished || car.finishTimer) continue;
      const closeX = Math.abs(waypointX[car.waypoint] - (car.x >> 3)) < 6;
      const closeY = Math.abs(waypointY[car.waypoint] - (car.y >> 3)) < 6;
      if (closeX && closeY) {
        car.safeX = waypointX[car.waypoint] * 8;
        car.safeY = waypointY[car.waypoint] * 8;
        car.safeHeading = car.heading;
        car.stuck = 0;
        car.longestWaypointGap = Math.max(
          car.longestWaypointGap,
          frame - car.lastWaypointFrame,
        );
        car.lastWaypointFrame = frame;
        car.waypoint = (car.waypoint + 1) & 15;
        if (!car.waypoint) {
          car.laps += 1;
          if (car.laps >= 4) car.finishTimer = 12;
        }
      }
      if (car.finishTimer) continue;

      car.stuck = (car.stuck + 1) & 255;
      if (!car.stuck) {
        car.x = car.safeX;
        car.y = car.safeY;
        car.heading = desiredHeading(car);
        car.speed = 0;
        car.grace = 0;
        car.escape = 0;
        car.recoveries += 1;
      }

      if (!car.grace && !car.escape && ((frameCounter + car.index) & 1) === 0) {
        const desired = desiredHeading(car);
        const delta = (desired - car.heading) & 15;
        if (delta && delta < 8) car.heading = (car.heading + 1) & 15;
        else if (delta) car.heading = (car.heading + 15) & 15;
      }

      const targetSpeed = aiTargetSpeed(waypointSpeed[car.waypoint], car.index);
      if (car.speed < targetSpeed) car.speed += 1;
      else if (car.speed > targetSpeed) car.speed -= 1;
    }

    for (const car of cars) {
      if (car.finished) continue;
      if (car.grace) car.grace -= 1;
      if (car.escape) car.escape -= 1;

      const oldX = car.x;
      const oldY = car.y;
      const velocityIndex = ((car.speed >> 3) * 16) + car.heading;
      car.x += velocityX[velocityIndex];
      car.y += velocityY[velocityIndex];

      if (car.finishTimer) {
        car.finishTimer -= 1;
        if (!car.finishTimer) {
          car.finished = true;
          car.speed = 0;
        }
        continue;
      }

      let other = null;
      if (!car.grace) {
        other = cars.find((candidate) => candidate !== car
          && !candidate.grace && overlaps(car, candidate));
      }
      if (other) {
        car.speed = Math.min(car.speed >> 1, 47);
        car.grace = 20;
        other.grace = 20;
        car.carHits += 1;
      }

      const corners = blockedCorners(car);
      if (corners) {
        car.x = oldX;
        car.y = oldY;
        car.speed = 0;
        car.heading = impactHeading(car, corners);
        car.escape = 16;
        car.trackHits += 1;
      }
    }

    if (cars.slice(1).every((car) => car.finished)) return { cars, frames: frame };
  }
  return { cars, frames: 20000 };
}

function validateForcedCurbRecovery() {
  const car = makeCar(1);
  const straightX = 96;
  const edgeRow = trackRows.findIndex((row) => row[straightX >> 3] === "#");
  if (edgeRow <= 0) throw new Error("Expected a north curb on the Monza straight");
  car.x = straightX * 8;
  car.y = edgeRow * 8 * 8;
  car.speed = 32;
  car.heading = 12;

  const recoveryStartY = car.y;
  const oldX = car.x;
  const oldY = car.y;
  let velocityIndex = ((car.speed >> 3) * 16) + car.heading;
  car.x += velocityX[velocityIndex];
  car.y += velocityY[velocityIndex];
  const corners = blockedCorners(car);
  if (!corners) return false;

  car.x = oldX;
  car.y = oldY;
  car.speed = 0;
  car.heading = impactHeading(car, corners);
  car.escape = 16;

  for (let frame = 1; frame <= 16; frame += 1) {
    // This mirrors SteerCurrentDrone: collision headings are held while the
    // shared timer is live, but speed still builds toward the racing target.
    if (!car.escape && ((frame + car.index) & 1) === 0) {
      const desired = desiredHeading(car);
      const delta = (desired - car.heading) & 15;
      if (delta && delta < 8) car.heading = (car.heading + 1) & 15;
      else if (delta) car.heading = (car.heading + 15) & 15;
    }
    const targetSpeed = aiTargetSpeed(waypointSpeed[car.waypoint], car.index);
    if (car.speed < targetSpeed) car.speed += 1;
    if (car.escape) car.escape -= 1;
    velocityIndex = ((car.speed >> 3) * 16) + car.heading;
    car.x += velocityX[velocityIndex];
    car.y += velocityY[velocityIndex];
    if (blockedCorners(car)) return false;
  }

  const passed = car.heading === 4 && car.escape === 0 && car.y > recoveryStartY;
  console.log(
    `Forced Track 1 curb recovery: heading ${car.heading}, `
    + `moved ${((car.y - recoveryStartY) / 8).toFixed(1)} pixels inward, `
    + `escape timer ${car.escape}`,
  );
  return passed;
}

function validateFastCrashRollback() {
  const block = physicsSource.match(
    /^MoveCurrentCarFastCrash:\n([\s\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)/m,
  )?.[1] ?? "";
  const rollback = block.indexOf("jsr     RollbackCurrentCarPosition");
  const recovery = block.indexOf("jsr     StartCurrentCarCrashRecovery");
  const passed = rollback >= 0 && recovery > rollback;
  console.log(
    passed
      ? "Fast wall crash: rejected position rolled back before flame recovery"
      : "Fast wall crash: missing pre-flame position rollback",
  );
  return passed;
}

function validateFastCrashThreshold() {
  const passed = crashSpeed === 61;
  console.log(
    passed
      ? "Fast wall crash threshold: internal speeds 61-63"
      : `Fast wall crash threshold: expected 61, found ${crashSpeed}`,
  );
  return passed;
}

function validateAiPaceBands() {
  const peakBaseSpeed = Math.max(...waypointSpeed);
  const peakBands = [1, 2, 3].map(
    (carIndex) => aiTargetSpeed(peakBaseSpeed, carIndex) >> 3,
  );
  const fastBands = [1, 2, 3].map(
    (carIndex) => aiTargetSpeed(aiFastWaypointMinSpeed, carIndex) >> 3,
  );
  const passed = peakBands[0] === 7 && peakBands[1] === 7 && peakBands[2] === 6
    && fastBands.every((band) => band === 6);
  console.log(
    passed
      ? "AI fast/peak pace bands: fast = 6/6/6, peak = 7/7/6"
      : `AI pace bands: fast ${fastBands.join("/")}, peak ${peakBands.join("/")}`,
  );
  return passed;
}

let failed = !validateForcedCurbRecovery()
  || !validateFastCrashRollback()
  || !validateFastCrashThreshold()
  || !validateAiPaceBands();
for (const initialFrameCounter of [0, 1]) {
  const result = run(initialFrameCounter);
  console.log(`Track 1 stationary-player field, frame parity ${initialFrameCounter}:`);
  for (const car of result.cars.slice(1)) {
    console.log(
      `  drone ${car.index}: ${car.laps} laps, ${car.carHits} car hits, `
      + `${car.trackHits} track hits, ${car.recoveries} stall recoveries, `
      + `longest waypoint gap ${car.longestWaypointGap} frames, `
      + `finished at ${car.x >> 3},${car.y >> 3}`,
    );
    if (!car.finished
      || car.laps < 4
      || car.longestWaypointGap >= 256
      || (car.x >> 3) < waypointX.at(-1) + 8
      || blockedCorners(car)) failed = true;
  }
  console.log(`  field finished in ${result.frames} frames`);
}

if (failed) process.exitCode = 1;
