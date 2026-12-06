#!/usr/bin/env node

import { decodeTrackRows } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const dataSource = fs.readFileSync(path.join(projectRoot, "src/game/data.asm"), "utf8");
const constantsSource = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");

function labelBlock(label) {
  const match = dataSource.match(
    new RegExp("^" + label + ":\\n([\\s\\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)", "m"),
  );
  if (!match) throw new Error("Missing assembly label: " + label);
  return match[1];
}

function numbers(label, directive) {
  return [...labelBlock(label).matchAll(new RegExp("\\b" + directive + "\\s+([^\\n]+)", "g"))]
    .flatMap((match) => match[1].split(",").map((field) => {
      const token = field.trim();
      if (token.startsWith("$")) return Number.parseInt(token.slice(1), 16);
      const product = token.match(/^(\d+)\*(\d+)$/);
      return product ? Number(product[1]) * Number(product[2]) : Number(token);
    }));
}

function constant(name) {
  const match = constantsSource.match(new RegExp("^" + name + "\\s+equ\\s+(\\d+)", "m"));
  if (!match) throw new Error("Missing numeric constant: " + name);
  return Number(match[1]);
}

function signedByte(value) {
  return value < 128 ? value : value - 256;
}

function velocityBands(label) {
  const values = numbers(label, "fcb").map(signedByte);
  if (values.length !== 128) throw new Error(label + " must contain 128 values");
  return Array.from({ length: 8 }, (_, band) => (
    values.slice(band * 16, band * 16 + 16)
  ));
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

const raceProfiles = [
  { name: "pace 0 phase 0", reach: 6, steerEvery: 2, speedDelta: 0 },
  { name: "pace 0 phase 1", reach: 6, steerEvery: 2, speedDelta: 0 },
  { name: "pace -1 phase 0", reach: 6, steerEvery: 2, speedDelta: -1 },
  { name: "pace -1 phase 1", reach: 6, steerEvery: 2, speedDelta: -1 },
  { name: "pace -2 phase 0", reach: 6, steerEvery: 2, speedDelta: -2 },
  { name: "pace -2 phase 1", reach: 6, steerEvery: 2, speedDelta: -2 },
  { name: "pace -3 phase 0", reach: 6, steerEvery: 2, speedDelta: -3 },
  { name: "pace -3 phase 1", reach: 6, steerEvery: 2, speedDelta: -3 },
  { name: "pace -4 phase 0", reach: 6, steerEvery: 2, speedDelta: -4 },
  { name: "pace -4 phase 1", reach: 6, steerEvery: 2, speedDelta: -4 },
];

const circuitCount = 8;
const raceLaps = constant("RACE_LAPS");
const gateCount = constant("PLAYER_GATE_COUNT");
const radiusX = constant("PLAYER_GATE_RADIUS_X");
const radiusY = constant("PLAYER_GATE_RADIUS_Y");
const finishRadiusX = constant("PLAYER_FINISH_GATE_RADIUS_X");
const carWidth = constant("CAR_SPRITE_WIDTH");
const carHeight = constant("CAR_SPRITE_HEIGHT");
const rampAirFrames = constant("RAMP_AIR_FRAMES");
const rampLaunchSpeed = constant("RAMP_LAUNCH_SPEED");
const startHeading = numbers("CarStartHeading", "fcb")[0];
const recrossExpected = numbers("CircuitPlayerRecrossExpectedGate", "fcb");
const recrossAllowed = numbers("CircuitPlayerRecrossAllowedGate", "fcb");
const velocityX = velocityBands("CarVelocityX");
const velocityY = velocityBands("CarVelocityY");
const errors = [];

function makeTrack(circuit) {
  const rows = decodeTrackRows(labelBlock("Circuit" + circuit + "TrackBits"));
  const waypointX = numbers("Circuit" + circuit + "AiWaypointX", "fdb");
  const waypointY = numbers("Circuit" + circuit + "AiWaypointY", "fcb");
  const waypointSpeed = numbers("Circuit" + circuit + "AiWaypointSpeed", "fcb");
  const waypointCount = waypointX.length;
  if (rows.length !== 22 || rows.some((row) => row.length !== 40)) {
    throw new Error("Circuit " + circuit + " is not a 40x22 track");
  }
  if (waypointCount !== waypointY.length
    || waypointCount !== waypointSpeed.length
    || (waypointCount & (waypointCount - 1)) !== 0) {
    throw new Error("Circuit " + circuit + " waypoint arrays are inconsistent");
  }
  return {
    circuit,
    rows,
    waypointX,
    waypointY,
    waypointSpeed,
    waypointCount,
    waypointMask: waypointCount - 1,
    startX: numbers("Circuit" + circuit + "CarStartX", "fdb")[0],
    startY: numbers(
      circuit === 1 ? "Circuit1CarStartY" : "CircuitShiftedCarStartY",
      "fdb",
    )[0],
    gateX: numbers("Circuit" + circuit + "PlayerGateX", "fdb"),
    gateY: numbers("Circuit" + circuit + "PlayerGateY", "fcb"),
    gateHeading: numbers("Circuit" + circuit + "PlayerGateHeading", "fcb"),
  };
}

function roadAt(track, x, y) {
  return x >= 0 && x < 320 && y >= 0 && y < 176
    && track.rows[y >> 3]?.[x >> 3] === "#";
}

function footprintOnRoad(track, x, y) {
  return [[0, 0], [carWidth - 1, 0], [0, carHeight - 1],
    [carWidth - 1, carHeight - 1]].every(([offsetX, offsetY]) => (
    roadAt(track, x + offsetX, y + offsetY)
  ));
}

function waypointTarget(track, waypoint) {
  return {
    x: track.waypointX[waypoint],
    y: track.waypointY[waypoint],
  };
}

function zoneAt(track, x, y) {
  return track.gateX.findIndex((gateX, gate) => (
    Math.abs(gateX - x) < (gate === gateCount - 1 ? finishRadiusX : radiusX)
      && Math.abs(track.gateY[gate] - y) < radiusY
  ));
}

function warnGate(state, car, event) {
  state.warnings.push(
    "lap " + (Math.floor(state.accepted / gateCount) + 1)
      + ", expected gate " + state.expected + ", " + event
      + " at (" + (car.x >> 3) + "," + (car.y >> 3) + ")"
      + " heading " + car.heading,
  );
}

function updateGates(track, state, car) {
  const x = car.x >> 3;
  const y = car.y >> 3;
  const zone = zoneAt(track, x, y);
  if (zone < 0) {
    const previous = (state.expected + gateCount - 1) & (gateCount - 1);
    if (state.currentZone === state.expected) {
      warnGate(state, car, "left unaccepted gate " + state.currentZone);
    } else if (state.currentZone === previous
      && !directionIsValid(car.heading, track.gateHeading[state.currentZone])) {
      warnGate(state, car, "left previous gate " + state.currentZone + " in reverse");
    } else if (state.expected === recrossExpected[track.circuit - 1]
      && state.currentZone === recrossAllowed[track.circuit - 1]
      && !directionIsValid(
        car.heading,
        (track.gateHeading[state.currentZone] + 8) & 15,
      )) {
      warnGate(state, car, "left recross gate " + state.currentZone + " incorrectly");
    }
    state.currentZone = 0xff;
    return;
  }

  if (zone === state.currentZone) {
    if (zone === state.expected && directionIsValid(car.heading, track.gateHeading[zone])) {
      state.crossings.push(
        zone + ":" + x + "," + y + "," + car.heading,
      );
      state.expected = (state.expected + 1) & (gateCount - 1);
      state.accepted += 1;
    }
    return;
  }

  state.currentZone = zone;
  if (zone === state.expected) {
    if (directionIsValid(car.heading, track.gateHeading[zone])) {
      state.crossings.push(
        zone + ":" + x + "," + y + "," + car.heading,
      );
      state.expected = (state.expected + 1) & (gateCount - 1);
      state.accepted += 1;
    }
    return;
  }

  const previous = (state.expected + gateCount - 1) & (gateCount - 1);
  if (zone === previous) {
    if (!directionIsValid(car.heading, track.gateHeading[zone])) {
      warnGate(state, car, "entered previous gate " + zone + " in reverse");
    }
    return;
  }
  if (state.expected === recrossExpected[track.circuit - 1]
    && zone === recrossAllowed[track.circuit - 1]) {
    if (!directionIsValid(car.heading, (track.gateHeading[zone] + 8) & 15)) {
      warnGate(state, car, "entered recross gate " + zone + " incorrectly");
    }
    return;
  }
  warnGate(state, car, "entered out-of-order gate " + zone);
}

function runRace(track, profile, race) {
  const car = {
    x: track.startX,
    y: track.startY,
    heading: startHeading,
    speed: 0,
    waypoint: 0,
    air: 0,
    launches: 0,
    corrections: 0,
  };
  const state = {
    expected: 0,
    currentZone: gateCount - 1,
    accepted: 0,
    warnings: [],
    crossings: [],
  };
  const targetAcceptances = raceLaps * gateCount;

  function updateFeature() {
    const x = car.x >> 3;
    const y = car.y >> 3;
    if (track.circuit === 7) {
      if (car.air || x < 144 || x > 168) return;
      if (y >= 96 && y <= 119 && car.heading >= 10 && car.heading <= 14) {
        car.heading = 12;
      } else if (y >= 56 && y <= 79 && car.heading >= 2 && car.heading <= 6) {
        car.heading = 4;
      } else {
        return;
      }
    } else {
      if (track.circuit !== 8 || car.air || y < 64 || y > 87) return;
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
    if (!footprintOnRoad(track, x, y)) return false;
    if (track.circuit !== 7
      || x > 175 || x + 7 < 144
      || y > 95 || y + 7 < 80) return true;
    return car.heading < 3
      || (car.heading >= 6 && car.heading < 11)
      || car.heading >= 14;
  }

  let frame = 0;
  for (; frame < 60000 && state.accepted < targetAcceptances; frame += 1) {
    let target = waypointTarget(track, car.waypoint);
    if (!car.air
      && Math.abs(target.x - (car.x >> 3)) < profile.reach
      && Math.abs(target.y - (car.y >> 3)) < profile.reach) {
      car.waypoint = (car.waypoint + 1) & track.waypointMask;
      target = waypointTarget(track, car.waypoint);
    }

    if (!car.air) {
      const desired = desiredHeading(car.x >> 3, car.y >> 3, target.x, target.y);
      if ((frame + race) % profile.steerEvery === 0) {
        const difference = (desired - car.heading) & 15;
        if (difference && difference < 8) car.heading = (car.heading + 1) & 15;
        else if (difference) car.heading = (car.heading + 15) & 15;
      }
      const targetSpeed = Math.max(24, Math.min(
        54,
        track.waypointSpeed[car.waypoint] + profile.speedDelta,
      ));
      if (car.speed < targetSpeed) car.speed += 1;
      else if (car.speed > targetSpeed) car.speed -= 1;
    }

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
      car.x = oldX;
      car.y = oldY;
      car.speed = 0;
      car.heading = desiredHeading(car.x >> 3, car.y >> 3, target.x, target.y);
      car.corrections += 1;
    }
    updateGates(track, state, car);
  }

  if (state.accepted !== targetAcceptances) {
    state.warnings.push(
      "completed only " + state.accepted + "/" + targetAcceptances
        + " gates in " + frame + " frames; next expected gate " + state.expected
        + ", waypoint " + car.waypoint + " at (" + (car.x >> 3)
        + "," + (car.y >> 3) + "), " + car.corrections + " barrier corrections",
    );
  }
  if ((track.circuit === 7 || track.circuit === 8) && car.launches < raceLaps) {
    state.warnings.push(
      "completed only " + car.launches + "/" + raceLaps + " required ramp launches",
    );
  }
  return { car, state, frames: frame };
}

let totalRaces = 0;
let totalLaps = 0;
let totalGates = 0;
let totalCorrections = 0;
const reports = [];

for (let circuit = 1; circuit <= circuitCount; circuit += 1) {
  const track = makeTrack(circuit);
  let circuitGates = 0;
  let circuitCorrections = 0;
  const circuitSignatures = new Set();
  for (let race = 0; race < raceProfiles.length; race += 1) {
    const profile = raceProfiles[race];
    const result = runRace(track, profile, race);
    circuitGates += result.state.accepted;
    circuitCorrections += result.car.corrections;
    circuitSignatures.add(result.state.crossings.join("|"));
    if (result.state.warnings.length) {
      for (const warning of result.state.warnings.slice(0, 8)) {
        errors.push(
          "circuit " + circuit + ", race " + (race + 1)
            + " (" + profile.name + "): " + warning,
        );
      }
    }
  }
  totalRaces += raceProfiles.length;
  totalLaps += raceProfiles.length * raceLaps;
  totalGates += circuitGates;
  totalCorrections += circuitCorrections;
  reports.push(
    "  circuit " + circuit + ": " + raceProfiles.length + " races, "
      + (raceProfiles.length * raceLaps) + " laps, " + circuitGates + " gates, "
      + circuitCorrections + " barrier corrections, "
      + circuitSignatures.size + " physical trajectory signatures",
  );
}

if (errors.length) {
  for (const error of errors) console.error("error: " + error);
  process.exit(1);
}

console.log("Player trajectory regression passed");
for (const report of reports) console.log(report);
console.log(
  "  total: " + totalRaces + " races, " + totalLaps + " laps, "
    + totalGates + " ordered gates, " + totalCorrections
    + " barrier corrections, 0 false warnings",
);
