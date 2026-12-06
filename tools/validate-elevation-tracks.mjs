#!/usr/bin/env node

import { decodeTrackRows } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const source = fs.readFileSync(path.join(projectRoot, "src/game/data.asm"), "utf8");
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
const aiDenseFastWaypointMinSpeed = constantValue("AI_DENSE_FAST_WAYPOINT_MIN_SPEED");
const aiFastSectionSpeedBonus = constantValue("AI_FAST_SECTION_SPEED_BONUS");
const carMaxSpeed = constantValue("CAR_MAX_SPEED");
const rampAirFrames = constantValue("RAMP_AIR_FRAMES");
const rampLaunchSpeed = constantValue("RAMP_LAUNCH_SPEED");
const obstacleMinimumDistance = constantValue("OBSTACLE_MIN_MANHATTAN_DISTANCE");
const obstacleTypeOil = constantValue("OBSTACLE_TYPE_OIL");
const obstacleTypeWater = constantValue("OBSTACLE_TYPE_WATER");
const oilHeadingChange = constantValue("OIL_HEADING_CHANGE");
const obstacleCooldownFrames = constantValue("OBSTACLE_COOLDOWN_FRAMES");

function labelBlock(label) {
  const match = source.match(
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
      if (/^[A-Z][A-Z0-9_]+$/.test(token)) return constantValue(token);
      const product = token.match(/^(\d+)\*(\d+)$/);
      return product ? Number(product[1]) * Number(product[2]) : Number(token);
    }));
}

const obstacleTypesByCombination = numbers("ObstacleTypesByCombination", "fcb");
const expectedObstacleTypes = [
  obstacleTypeOil, obstacleTypeOil,
  obstacleTypeWater, obstacleTypeWater,
  obstacleTypeOil, obstacleTypeWater,
];
if (obstacleTypesByCombination.join(",") !== expectedObstacleTypes.join(",")) {
  throw new Error("ObstacleTypesByCombination must define oil/oil, water/water, oil/water");
}

function signedByte(value) {
  return value < 128 ? value : value - 256;
}

function velocityBands(label) {
  const values = numbers(label, "fcb").map(signedByte);
  if (values.length !== 128) throw new Error(`${label} must contain 128 values`);
  return Array.from({ length: 8 }, (_, band) => values.slice(band * 16, band * 16 + 16));
}

function aiTargetSpeed(baseSpeed, carIndex, circuitIndex) {
  let target = baseSpeed - carIndex;
  if (carIndex === 1) target = Math.floor((target * aiOneSpeedScale256) / 256);
  if (baseSpeed === aiPeakWaypointSpeed && carIndex === 1) {
    target += aiOnePeakSpeedBonus;
  } else if (baseSpeed === aiPeakWaypointSpeed && carIndex === 2) {
    target += aiTwoPeakSpeedBonus;
  }
  const fastSection = baseSpeed >= aiFastWaypointMinSpeed
    || (circuitIndex === 5 && baseSpeed >= aiDenseFastWaypointMinSpeed);
  if (carIndex > 0
    && fastSection
    && !(carIndex === 2 && baseSpeed === aiPeakWaypointSpeed)) {
    target = Math.min(carMaxSpeed, target + aiFastSectionSpeedBonus);
  }
  return target;
}

const finishColumns = numbers("CircuitFinishColumn", "fcb");
const finishTopRows = numbers("CircuitFinishTopRow", "fcb");
const finishBottomRows = numbers("CircuitFinishBottomRow", "fcb");
const arrow1Columns = numbers("CircuitArrow1Column", "fcb");
const arrow1Rows = numbers("CircuitArrow1Row", "fcb");
const arrow2Columns = numbers("CircuitArrow2Column", "fcb");
const arrow2Rows = numbers("CircuitArrow2Row", "fcb");

const velocityX = velocityBands("CarVelocityX");
const velocityY = velocityBands("CarVelocityY");

function validateObstacleCandidates(circuit) {
  const rows = decodeTrackRows(labelBlock(`Circuit${circuit}TrackBits`));
  const candidateX = numbers(`Circuit${circuit}ObstacleCandidateX`, "fcb");
  const candidateY = numbers(`Circuit${circuit}ObstacleCandidateY`, "fcb");
  const errors = [];
  if (candidateX.length !== 8 || candidateY.length !== 8) {
    errors.push("candidate coordinate arrays must both contain eight cells");
  }

  const reserved = new Set([
    `${arrow1Columns[circuit - 1]},${arrow1Rows[circuit - 1]}`,
    `${arrow2Columns[circuit - 1]},${arrow2Rows[circuit - 1]}`,
  ]);
  for (let row = finishTopRows[circuit - 1]; row < finishBottomRows[circuit - 1]; row += 1) {
    reserved.add(`${finishColumns[circuit - 1]},${row}`);
  }
  if (circuit === 7) {
    for (const column of [18, 19, 20, 21]) {
      reserved.add(`${column},8`);
      reserved.add(`${column},13`);
    }
  } else if (circuit === 8) {
    for (const row of [8, 9, 10]) {
      reserved.add(`21,${row}`);
      reserved.add(`24,${row}`);
    }
  }

  const seen = new Set();
  for (let index = 0; index < Math.min(candidateX.length, candidateY.length); index += 1) {
    const column = candidateX[index];
    const row = candidateY[index];
    const key = `${column},${row}`;
    if (seen.has(key)) errors.push(`candidate ${index} duplicates ${key}`);
    seen.add(key);
    if (reserved.has(key)) errors.push(`candidate ${index} overlaps a track marking at ${key}`);
    for (let deltaY = -1; deltaY <= 1; deltaY += 1) {
      for (let deltaX = -1; deltaX <= 1; deltaX += 1) {
        if (rows[row + deltaY]?.[column + deltaX] !== "#") {
          errors.push(`candidate ${index} at ${key} lacks a full road-cell border`);
          deltaY = 2;
          break;
        }
      }
    }
  }
  for (let index = 0; index < Math.min(candidateX.length, candidateY.length); index += 1) {
    const next = (index + 1) & 7;
    const distance = Math.abs(candidateX[index] - candidateX[next])
      + Math.abs(candidateY[index] - candidateY[next]);
    if (distance < obstacleMinimumDistance) {
      errors.push(`selectable pair ${index}/${next} is only ${distance} cells apart`);
    }
  }
  return errors;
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

function simulate(circuit, carIndex, obstacleLayout = null, quiet = false) {
  const rows = decodeTrackRows(labelBlock(`Circuit${circuit}TrackBits`));
  const waypointX = numbers(`Circuit${circuit}AiWaypointX`, "fdb");
  const waypointY = numbers(`Circuit${circuit}AiWaypointY`, "fcb");
  const waypointSpeed = numbers(`Circuit${circuit}AiWaypointSpeed`, "fcb");
  const waypointCount = waypointX.length;
  if (waypointCount !== waypointY.length
    || waypointCount !== waypointSpeed.length
    || (waypointCount & (waypointCount - 1)) !== 0) {
    throw new Error(`Circuit ${circuit} waypoint arrays must have one power-of-two length`);
  }
  const startX = numbers(`Circuit${circuit}CarStartX`, "fdb").map((value) => value / 8);
  const carStartY = numbers(
    circuit === 1 ? "Circuit1CarStartY" : "CircuitShiftedCarStartY",
    "fdb",
  ).map((value) => value / 8);
  const obstacleCandidateX = numbers(`Circuit${circuit}ObstacleCandidateX`, "fcb");
  const obstacleCandidateY = numbers(`Circuit${circuit}ObstacleCandidateY`, "fcb");
  const obstacles = [];
  if (obstacleLayout) {
    let candidate = obstacleLayout.start;
    for (let slot = 0; slot < 2; slot += 1) {
      obstacles.push({
        x: obstacleCandidateX[candidate],
        y: obstacleCandidateY[candidate],
        type: obstacleTypesByCombination[obstacleLayout.combination * 2 + slot],
      });
      candidate = (candidate + 1) & 7;
    }
  }
  const car = {
    x: startX[carIndex] * 8,
    y: carStartY[carIndex] * 8,
    heading: 0,
    speed: 0,
    waypoint: 0,
    layer: 0,
    air: 0,
    laps: 0,
    launches: 0,
    corrections: 0,
    obstacleCooldown: 0,
  };
  const road = (x, y) => (
    x >= 0 && x < 320 && y >= 0 && y < 176 && rows[y >> 3][x >> 3] === "#"
  );

  function updateFeature() {
    const x = car.x >> 3;
    const y = car.y >> 3;
    if (circuit === 7) {
      if (car.air || x < 144 || x > 168) return;
      if (y >= 96 && y <= 119 && car.heading >= 10 && car.heading <= 14) {
        car.heading = 12;
      } else if (y >= 56 && y <= 79 && car.heading >= 2 && car.heading <= 6) {
        car.heading = 4;
      } else {
        return;
      }
    } else {
      if (circuit !== 8 || car.air || y < 64 || y > 87) return;
      if (x >= 192 && x <= 215 && ((car.heading - 6) & 15) < 5) {
        car.heading = 8;
      } else if (x >= 152 && x <= 175 && (car.heading < 3 || car.heading >= 14)) {
        car.heading = 0;
      } else {
        return;
      }
    }
    car.speed = Math.max(car.speed, rampLaunchSpeed);
    car.air = rampAirFrames;
    car.launches += 1;
  }

  function trackClear() {
    const x = car.x >> 3;
    const y = car.y >> 3;
    for (const [offsetX, offsetY] of [[0, 0], [7, 0], [0, 7], [7, 7]]) {
      if (!road(x + offsetX, y + offsetY)) return false;
    }
    if (circuit !== 7
      || x > 175 || x + 7 < 144
      || y > 95 || y + 7 < 80) return true;
    return car.heading < 3
      || (car.heading >= 6 && car.heading < 11)
      || car.heading >= 14;
  }

  function applyObstacle(frame) {
    if (!car.speed) return;
    const column = ((car.x >> 3) + 4) >> 3;
    const row = ((car.y >> 3) + 4) >> 3;
    const obstacle = obstacles.find((candidate) => (
      candidate.x === column && candidate.y === row
    ));
    if (!obstacle) return;
    if (car.obstacleCooldown) return;
    car.obstacleCooldown = obstacleCooldownFrames;
    if (obstacle.type === obstacleTypeWater) {
      car.speed >>= 1;
      return;
    }
    car.heading = (
      car.heading
        + (((frame + carIndex + obstacleLayout.start) & 1)
          ? oilHeadingChange
          : -oilHeadingChange)
    ) & 15;
  }

  for (let frame = 0; frame < 20000; frame += 1) {
    if (!car.air) {
      if (Math.abs(waypointX[car.waypoint] - (car.x >> 3)) < 6
        && Math.abs(waypointY[car.waypoint] - (car.y >> 3)) < 6) {
        car.waypoint = (car.waypoint + 1) & (waypointCount - 1);
        if (!car.waypoint) car.laps += 1;
      }
      const desired = desiredHeading(
        car.x >> 3,
        car.y >> 3,
        waypointX[car.waypoint],
        waypointY[car.waypoint],
      );
      if (((frame + carIndex) & 1) === 0) {
        const delta = (desired - car.heading) & 15;
        if (delta && delta < 8) car.heading = (car.heading + 1) & 15;
        else if (delta) car.heading = (car.heading + 15) & 15;
      }
      const targetSpeed = aiTargetSpeed(
        waypointSpeed[car.waypoint],
        carIndex,
        circuit - 1,
      );
      if (car.speed < targetSpeed) car.speed += 1;
      else if (car.speed > targetSpeed) car.speed -= 1;
    }

    if (car.obstacleCooldown) car.obstacleCooldown -= 1;
    updateFeature();
    const oldX = car.x;
    const oldY = car.y;
    const speedBand = car.speed >> 3;
    car.x += velocityX[speedBand][car.heading];
    car.y += velocityY[speedBand][car.heading];
    if (car.air) {
      car.air -= 1;
      if (car.air) continue;
    }
    if (!trackClear()) {
      if (!quiet && car.corrections < 8) {
        console.log(
          `  correction ${car.corrections + 1}: waypoint ${car.waypoint}, `
          + `attempt ${car.x >> 3},${car.y >> 3}, heading ${car.heading}, `
          + `speed ${car.speed}`,
        );
      }
      car.x = oldX;
      car.y = oldY;
      car.speed >>= 1;
      car.heading = desiredHeading(
        car.x >> 3,
        car.y >> 3,
        waypointX[car.waypoint],
        waypointY[car.waypoint],
      );
      car.corrections += 1;
    } else {
      applyObstacle(frame);
    }
  }
  return car;
}

let failed = false;
for (let circuit = 1; circuit <= 8; circuit += 1) {
  const errors = validateObstacleCandidates(circuit);
  console.log(
    errors.length
      ? `Circuit ${circuit} obstacle candidates: ${errors.join("; ")}`
      : `Circuit ${circuit} obstacle candidates: 8 safe cells, selectable pairs `
        + `at least ${obstacleMinimumDistance} cells apart`,
  );
  if (errors.length) failed = true;
}
for (let circuit = 1; circuit <= 8; circuit += 1) {
  for (const carIndex of [1, 2, 3]) {
    const result = simulate(circuit, carIndex);
    console.log(
      `Circuit ${circuit} drone ${carIndex}: ${result.laps} laps, `
      + `${result.launches} launches, `
      + `${result.corrections} barrier corrections, `
      + `waypoint ${result.waypoint} at ${result.x >> 3},${result.y >> 3}`,
    );
    if (result.laps < 2
      || result.corrections !== 0
      || ((circuit === 7 || circuit === 8) && result.launches < 2)) failed = true;
  }
}

for (let circuit = 1; circuit <= 8; circuit += 1) {
  for (const carIndex of [1, 2, 3]) {
    let minimumLaps = Number.POSITIVE_INFINITY;
    let maximumCorrections = 0;
    for (let combination = 0; combination < 3; combination += 1) {
      for (let start = 0; start < 8; start += 1) {
        const result = simulate(circuit, carIndex, { start, combination }, true);
        minimumLaps = Math.min(minimumLaps, result.laps);
        maximumCorrections = Math.max(maximumCorrections, result.corrections);
        if (result.laps < 2) {
          console.log(
            `  failed layout start ${start}, combination ${combination}: `
            + `waypoint ${result.waypoint} at ${result.x >> 3},${result.y >> 3}`,
          );
        }
      }
    }
    console.log(
      `Circuit ${circuit} drone ${carIndex} obstacle layouts: `
      + `minimum ${minimumLaps} laps, maximum ${maximumCorrections} barrier corrections`,
    );
    if (minimumLaps < 2) failed = true;
  }
}
if (failed) process.exitCode = 1;
