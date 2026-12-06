#!/usr/bin/env node

import { decodeTrackRows } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const dataSource = fs.readFileSync(path.join(projectRoot, "src/game/data.asm"), "utf8");
const constantsSource = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");
const physicsSource = fs.readFileSync(path.join(projectRoot, "src/game/physics.asm"), "utf8");

function labelBlock(label) {
  const match = dataSource.match(
    new RegExp(`^${label}:\\n([\\s\\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)`, "m"),
  );
  if (!match) throw new Error(`Missing assembly label: ${label}`);
  return match[1];
}

function numbers(label, directive) {
  return [...labelBlock(label).matchAll(new RegExp(`\\b${directive}\\s+([^\\n]+)`, "g"))]
    .flatMap((match) => match[1].split(",").map((field) => {
      const token = field.trim();
      const product = token.match(/^(\d+)\*(\d+)$/);
      return product ? Number(product[1]) * Number(product[2]) : Number(token);
    }));
}

function constant(name) {
  const match = constantsSource.match(new RegExp(`^${name}\\s+equ\\s+(\\d+)$`, "m"));
  if (!match) throw new Error(`Missing numeric constant: ${name}`);
  return Number(match[1]);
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

const circuitCount = 8;
const gateCount = constant("PLAYER_GATE_COUNT");
const wrongDirectionCheckpoints = constant("WRONG_DIRECTION_CHECKPOINTS");
const radiusX = constant("PLAYER_GATE_RADIUS_X");
const radiusY = constant("PLAYER_GATE_RADIUS_Y");
const finishRadiusX = constant("PLAYER_FINISH_GATE_RADIUS_X");
const carWidth = constant("CAR_SPRITE_WIDTH");
const recrossExpectedGate = numbers("CircuitPlayerRecrossExpectedGate", "fcb");
const recrossAllowedGate = numbers("CircuitPlayerRecrossAllowedGate", "fcb");
const finishColumns = numbers("CircuitFinishColumn", "fcb");
const finishTopRows = numbers("CircuitFinishTopRow", "fcb");
const finishBottomRows = numbers("CircuitFinishBottomRow", "fcb");
const errors = [];

function gateRadiusX(gate) {
  return gate === gateCount - 1 ? finishRadiusX : radiusX;
}

if (recrossExpectedGate.length !== circuitCount || recrossAllowedGate.length !== circuitCount) {
  errors.push("recross-exception tables must contain one entry per circuit");
}

for (let circuit = 1; circuit <= circuitCount; circuit += 1) {
  const rows = decodeTrackRows(labelBlock(`Circuit${circuit}TrackBits`));
  const gateX = numbers(`Circuit${circuit}PlayerGateX`, "fdb");
  const gateY = numbers(`Circuit${circuit}PlayerGateY`, "fcb");
  const recoveryX = numbers(`Circuit${circuit}PlayerRecoveryX`, "fdb");
  const recoveryY = numbers(`Circuit${circuit}PlayerRecoveryY`, "fcb");
  const gateHeading = numbers(`Circuit${circuit}PlayerGateHeading`, "fcb");
  const arrays = { gateX, gateY, recoveryX, recoveryY, gateHeading };

  for (const [name, values] of Object.entries(arrays)) {
    if (values.length !== gateCount) {
      errors.push(`circuit ${circuit} ${name} has ${values.length} values, expected ${gateCount}`);
    }
  }
  if (Object.values(arrays).some((values) => values.length !== gateCount)) continue;

  for (let gate = 0; gate < gateCount; gate += 1) {
    if (gateX[gate] !== recoveryX[gate] || gateY[gate] !== recoveryY[gate]) {
      errors.push(`circuit ${circuit} gate ${gate} and recovery point differ`);
    }
    for (const offsetX of [0, 7]) {
      for (const offsetY of [0, 7]) {
        const x = recoveryX[gate] + offsetX;
        const y = recoveryY[gate] + offsetY;
        if (rows[y >> 3]?.[x >> 3] !== "#") {
          errors.push(`circuit ${circuit} recovery ${gate} is not fully drivable`);
        }
      }
    }
    for (let other = gate + 1; other < gateCount; other += 1) {
      if (Math.abs(gateX[gate] - gateX[other]) < gateRadiusX(gate) + gateRadiusX(other)
        && Math.abs(gateY[gate] - gateY[other]) < radiusY * 2) {
        errors.push(`circuit ${circuit} gate zones ${gate} and ${other} overlap`);
      }
    }
  }

  // Follow the authored centreline for a complete lap plus the opening of the
  // next one. This mirrors the assembly gate state machine closely enough to
  // catch false warnings at corners, shared pavement, and adjacent sentinels.
  const waypointX = numbers(`Circuit${circuit}AiWaypointX`, "fdb");
  const waypointY = numbers(`Circuit${circuit}AiWaypointY`, "fcb");
  const finishX = finishColumns[circuit - 1] * 8;
  const finishTop = finishTopRows[circuit - 1] * 8;
  const finishBottom = finishBottomRows[circuit - 1] * 8;
  const finalGate = gateCount - 1;
  if (gateX[finalGate] !== finishX
    || recoveryX[finalGate] !== finishX
    || waypointX.at(-1) !== finishX) {
    errors.push(`circuit ${circuit} player/drone completion does not share finish X ${finishX}`);
  }
  if (gateY[finalGate] < finishTop
    || gateY[finalGate] + 7 >= finishBottom
    || waypointY.at(-1) < finishTop
    || waypointY.at(-1) + 7 >= finishBottom) {
    errors.push(`circuit ${circuit} player/drone completion is outside the finish stripe span`);
  }
  const startX = numbers(`Circuit${circuit}CarStartX`, "fdb")[0] / 8;
  const startY = numbers(
    circuit === 1 ? "Circuit1CarStartY" : "CircuitShiftedCarStartY",
    "fdb",
  )[0] / 8;
  const route = [
    [startX, startY],
    ...waypointX.map((x, index) => [x, waypointY[index]]),
    ...waypointX.slice(0, 4).map((x, index) => [x, waypointY[index]]),
  ];
  let expectedGate = 0;
  let currentZone = gateCount - 1;
  let acceptedGates = 0;
  let warnings = 0;
  const warningDetails = [];

  for (let segment = 0; segment + 1 < route.length; segment += 1) {
    const [startXValue, startYValue] = route[segment];
    const [endX, endY] = route[segment + 1];
    const heading = desiredHeading(startXValue, startYValue, endX, endY);
    const steps = Math.max(Math.abs(endX - startXValue), Math.abs(endY - startYValue)) * 2;
    if (!steps) continue;

    for (let step = 0; step <= steps; step += 1) {
      const x = startXValue + ((endX - startXValue) * step) / steps;
      const y = startYValue + ((endY - startYValue) * step) / steps;
      const zone = gateX.findIndex((gateXValue, gate) => (
        Math.abs(gateXValue - x) < gateRadiusX(gate)
          && Math.abs(gateY[gate] - y) < radiusY
      ));

      if (zone < 0) {
        const previousGate = (expectedGate + gateCount - 1) & (gateCount - 1);
        if (currentZone === expectedGate
          || (currentZone === previousGate
            && !directionIsValid(heading, gateHeading[currentZone]))
          || (expectedGate === recrossExpectedGate[circuit - 1]
            && currentZone === recrossAllowedGate[circuit - 1]
            && !directionIsValid(heading, (gateHeading[currentZone] + 8) & 15))) {
          warnings += 1;
          warningDetails.push(`expected ${expectedGate}, left ${currentZone} near (${Math.round(x)},${Math.round(y)}) heading ${heading}`);
        }
        currentZone = 0xff;
        continue;
      }
      if (zone === currentZone) {
        if (zone === expectedGate && directionIsValid(heading, gateHeading[zone])) {
          expectedGate = (expectedGate + 1) & (gateCount - 1);
          acceptedGates += 1;
        }
        continue;
      }

      currentZone = zone;
      if (zone === expectedGate) {
        if (directionIsValid(heading, gateHeading[zone])) {
          expectedGate = (expectedGate + 1) & (gateCount - 1);
          acceptedGates += 1;
        }
        continue;
      }

      const previousGate = (expectedGate + gateCount - 1) & (gateCount - 1);
      if (zone === previousGate) {
        if (!directionIsValid(heading, gateHeading[zone])) warnings += 1;
        continue;
      }
      if (expectedGate === recrossExpectedGate[circuit - 1]
        && zone === recrossAllowedGate[circuit - 1]) {
        if (!directionIsValid(heading, (gateHeading[zone] + 8) & 15)) warnings += 1;
        continue;
      }
      // Every other non-adjacent gate is out of order. Gate placement keeps
      // legal shared-pavement crossings away from these zones, so an older
      // gate is just as useful a loop sentinel as a numerically later one.
      warnings += 1;
      warningDetails.push(`expected ${expectedGate}, entered ${zone} near (${Math.round(x)},${Math.round(y)})`);
    }
  }

  if (acceptedGates < gateCount) {
    errors.push(`circuit ${circuit} centreline accepted only ${acceptedGates}/${gateCount} gates`);
  }
  if (warnings) {
    errors.push(`circuit ${circuit} centreline produced ${warnings} false warning(s): ${warningDetails.join("; ")}`);
  }
}

if (gateCount !== 8 || (gateCount & (gateCount - 1)) !== 0) {
  errors.push("player gate count must remain the eight-gate power-of-two sequence");
}
if (finishRadiusX !== carWidth) {
  errors.push("finish radius must equal car width so completion starts at stripe overlap");
}
if (!/CheckPlayerGateZoneXPositive:\s+pshs\s+d\s+lda\s+PlayerGateProbe\s+cmpa\s+#PLAYER_GATE_COUNT-1\s+puls\s+d\s+bne\s+CheckPlayerGateZoneBroadX\s+cmpd\s+#PLAYER_FINISH_GATE_RADIUS_X/.test(physicsSource)) {
  errors.push("runtime final-gate probe must use the finish-specific horizontal radius");
}
if (numbers("PlayerCheckpointProgress", "fcb").length !== gateCount) {
  errors.push("PlayerCheckpointProgress must match PLAYER_GATE_COUNT");
}

// A single physical gate can be rejected on entry and exit. Mirror the runtime
// latch to ensure that encounter counts once, the next distinct wrong gate
// warns, and valid forward progress resets the sequence.
const wrongDirectionState = { count: 0, gate: 0xff };
function recordWrongGate(gate) {
  if (gate === wrongDirectionState.gate) return false;
  wrongDirectionState.gate = gate;
  wrongDirectionState.count = Math.min(
    wrongDirectionCheckpoints,
    wrongDirectionState.count + 1,
  );
  return wrongDirectionState.count >= wrongDirectionCheckpoints;
}
function resetWrongGates() {
  wrongDirectionState.count = 0;
  wrongDirectionState.gate = 0xff;
}
if (wrongDirectionCheckpoints !== 2
  || recordWrongGate(4)
  || recordWrongGate(4)
  || !recordWrongGate(3)) {
  errors.push("wrong-direction warning must require two distinct consecutive checkpoints");
}
resetWrongGates();
if (recordWrongGate(2)) {
  errors.push("valid checkpoint progress must reset the wrong-direction sequence");
}

// Regression path measured from race 1 false pos.mov: the player follows the
// fully drivable outer edge of MONZA's top straight near (160,13), heading
// west. Gate 3 must cover that line instead of reporting gate 4 as skipped.
const monzaOuterGate = 3;
const monzaOuterX = 160;
const monzaOuterY = 13;
const monzaGateXForOuterLine = numbers("Circuit1PlayerGateX", "fdb");
const monzaGateYForOuterLine = numbers("Circuit1PlayerGateY", "fcb");
const monzaGateHeadingForOuterLine = numbers("Circuit1PlayerGateHeading", "fcb");
const monzaOuterLineCovered = (
  Math.abs(monzaGateXForOuterLine[monzaOuterGate] - monzaOuterX) < radiusX
  && Math.abs(monzaGateYForOuterLine[monzaOuterGate] - monzaOuterY) < radiusY
);
if (!monzaOuterLineCovered
  || !directionIsValid(8, monzaGateHeadingForOuterLine[monzaOuterGate])) {
  errors.push("MONZA gate 3 misses the recorded legal outer line");
}

// Regression path measured from nodet.mov: after gate 2, the shortcut enters
// gate 3 near (160,40), keeps its northbound approach instead of turning east,
// and exits near (160,16). It must therefore leave an unaccepted active zone.
const monacoGateX = numbers("Circuit2PlayerGateX", "fdb");
const monacoGateY = numbers("Circuit2PlayerGateY", "fcb");
const monacoHeading = numbers("Circuit2PlayerGateHeading", "fcb");
const monacoBranchGate = 3;
const monacoInside = Math.abs(monacoGateX[monacoBranchGate] - 160) < radiusX
  && Math.abs(monacoGateY[monacoBranchGate] - 40) < radiusY;
const monacoExited = Math.abs(monacoGateX[monacoBranchGate] - 160) >= radiusX
  || Math.abs(monacoGateY[monacoBranchGate] - 16) >= radiusY;
if (!monacoInside || !monacoExited
  || directionIsValid(14, monacoHeading[monacoBranchGate])
  || directionIsValid(12, monacoHeading[monacoBranchGate])) {
  errors.push("MONACO upper-right shortcut no longer trips the branch checkpoint");
}

// Regression path measured from spanodetect.mov: SPA enters gate 1 near
// (124,44), then continues north and leaves near (124,20) instead of turning
// southeast through the right-hand loop.
const spaGateX = numbers("Circuit4PlayerGateX", "fdb");
const spaGateY = numbers("Circuit4PlayerGateY", "fcb");
const spaHeading = numbers("Circuit4PlayerGateHeading", "fcb");
const spaBranchGate = 1;
const spaInside = Math.abs(spaGateX[spaBranchGate] - 124) < radiusX
  && Math.abs(spaGateY[spaBranchGate] - 44) < radiusY;
const spaExited = Math.abs(spaGateX[spaBranchGate] - 124) >= radiusX
  || Math.abs(spaGateY[spaBranchGate] - 20) >= radiusY;
if (!spaInside || !spaExited
  || directionIsValid(14, spaHeading[spaBranchGate])
  || directionIsValid(12, spaHeading[spaBranchGate])) {
  errors.push("SPA right-loop shortcut no longer trips the branch checkpoint");
}

// Regression path measured from suzuka undloop.mov: after accepting gate 6,
// the player turns northwest at the lower junction, misses gate 7/finish, and
// re-enters the old gate-3 diagonal near (164,92). Strict out-of-order checking
// must treat that numerically older gate as a loop sentinel.
const suzukaIndex = 2;
const suzukaGateX = numbers("Circuit3PlayerGateX", "fdb");
const suzukaGateY = numbers("Circuit3PlayerGateY", "fcb");
const suzukaLoopSamples = [
  [130,149], [163,149], [185,128], [167,106], [153,89],
];
const suzukaSentinel = 3;
const suzukaHitsSentinel = suzukaLoopSamples.some(([x, y]) => (
  Math.abs(suzukaGateX[suzukaSentinel] - x) < radiusX
    && Math.abs(suzukaGateY[suzukaSentinel] - y) < radiusY
));
if (recrossExpectedGate[suzukaIndex] !== 255 || !suzukaHitsSentinel) {
  errors.push("SUZUKA lower-junction loop no longer reaches its old-gate sentinel");
}

// Imola's middle lanes merge before the east hairpin. Gate 4 must sit beyond
// that merge at the turnaround, so a direct upper-to-lower cut misses gate 4
// and reaches gate 5 out of order instead of completing the sequence.
const imolaGateX = numbers("Circuit5PlayerGateX", "fdb");
const imolaGateY = numbers("Circuit5PlayerGateY", "fcb");
const imolaHeading = numbers("Circuit5PlayerGateHeading", "fcb");
const imolaShortcutSamples = [[164,60], [164,80], [156,96], [140,100]];
const imolaHitsGate4 = imolaShortcutSamples.some(([x, y]) => (
  Math.abs(imolaGateX[4] - x) < radiusX && Math.abs(imolaGateY[4] - y) < radiusY
));
const imolaHitsGate5 = imolaShortcutSamples.some(([x, y]) => (
  Math.abs(imolaGateX[5] - x) < radiusX && Math.abs(imolaGateY[5] - y) < radiusY
));
if (imolaHitsGate4 || !imolaHitsGate5) {
  errors.push("IMOLA middle-lane cut no longer skips gate 4 before entering gate 5");
}

// Regression path measured from imola false pos.mov: the legal hairpin line
// reaches about (177,107) after turning southwest. Gate 4 must remain active
// there so it is accepted before the player enters gate 5 near (157,116).
const imolaLegalTurnX = 177;
const imolaLegalTurnY = 107;
const imolaLegalTurnHeading = 6;
const imolaLegalTurnCovered = (
  Math.abs(imolaGateX[4] - imolaLegalTurnX) < radiusX
  && Math.abs(imolaGateY[4] - imolaLegalTurnY) < radiusY
);
if (!imolaLegalTurnCovered
  || !directionIsValid(imolaLegalTurnHeading, imolaHeading[4])) {
  errors.push("IMOLA gate 4 misses the recorded legal hairpin line");
}

// Y selects the human driver throughout the gate rules. A bare operand
// silently addresses P1, even when P2 is the car under evaluation.
const gateRules = physicsSource.split("UpdatePlayerLap:")[1].split("UpdatePlayerLapDone:")[0];
for (const line of gateRules.split("\n")) {
  if (/^\s+\w+\s+Player(?:GateIndex|GateZone|WrongDirectionCount|WrongDirectionGate)\s*$/.test(line)) {
    errors.push(`gate rule reads or writes P1 unconditionally: ${line.trim()}`);
  }
}

if (errors.length) {
  for (const error of errors) console.error(`error: ${error}`);
  process.exit(1);
}

console.log("Player gates validated");
console.log("  8 circuits, 64 non-overlapping gate/recovery zones");
console.log("  all player and drone completion points align with their visible finish stripe");
console.log("  every authored centreline completes without a false warning");
console.log("  MONACO upper-right shortcut exits an unaccepted branch gate");
console.log("  SPA right-loop shortcut exits an unaccepted branch gate");
console.log("  SUZUKA lower-junction loop enters its old-gate sentinel");
console.log("  IMOLA middle-lane cut reaches gate 5 with gate 4 still pending");
console.log("  IMOLA recorded legal hairpin line reaches gate 4 before gate 5");
