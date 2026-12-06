#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const constants = fs.readFileSync(path.join(projectRoot, "src/constants.asm"), "utf8");
const timing = fs.readFileSync(path.join(projectRoot, "src/timing.asm"), "utf8");
const main = fs.readFileSync(path.join(projectRoot, "src/main.asm"), "utf8");
const flow = fs.readFileSync(path.join(projectRoot, "src/game/flow.asm"), "utf8");
const physics = fs.readFileSync(path.join(projectRoot, "src/game/physics.asm"), "utf8");
const state = fs.readFileSync(path.join(projectRoot, "src/game/state.asm"), "utf8");
const sound = fs.readFileSync(path.join(projectRoot, "src/sound.asm"), "utf8");
const rendering = fs.readFileSync(path.join(projectRoot, "src/game/rendering.asm"), "utf8");

function numericConstant(name) {
  const match = constants.match(new RegExp(`^${name}\\s+equ\\s+(?:\\$([0-9A-Fa-f]+)|(\\d+))`, "m"));
  if (!match) throw new Error(`Missing numeric assembly constant: ${name}`);
  return match[1] ? Number.parseInt(match[1], 16) : Number(match[2]);
}

const frameStatus = numericConstant("GATE_ARRAY_FRAME_STATUS");
const activeMask = numericConstant("GATE_ARRAY_ACTIVE_MASK");
const videoFramesPerSecond = numericConstant("VIDEO_FRAMES_PER_SECOND");
const raceUpdatesPerSecond = numericConstant("RACE_UPDATES_PER_SECOND");
const soundAmbientCycles = numericConstant("SOUND_AMBIENT_CYCLES");
const soundEventCycles = numericConstant("SOUND_EVENT_CYCLES");
const soundMaxDelay = numericConstant("SOUND_MAX_DELAY");

const edgeWait = [
  /^WaitFrame:/m,
  /^WaitFrameActive:/m,
  /lda\s+GATE_ARRAY_FRAME_STATUS/,
  /bita\s+#GATE_ARRAY_ACTIVE_MASK/,
  /beq\s+WaitFrameActive/,
  /^WaitFrameBlank:/m,
  /bne\s+WaitFrameBlank/,
].every((pattern) => pattern.test(timing));

const overrunAwareRaceWait = [
  /lda\s+GameState\s+cmpa\s+#GAME_STATE_RACE\s+bne\s+WaitFrameActive/,
  /lda\s+RacePhase\s+cmpa\s+#RACE_PHASE_ACTIVE\s+beq\s+WaitFrameBlank/,
].every((pattern) => pattern.test(timing));

const timingUnits = [
  /RACE_COUNTDOWN_FRAMES\s+equ\s+VIDEO_FRAMES_PER_SECOND\*3/,
  /ATTRACT_IDLE_FRAMES\s+equ\s+VIDEO_FRAMES_PER_SECOND\*20/,
  /ATTRACT_PLAY_FRAMES\s+equ\s+RACE_UPDATES_PER_SECOND\*20/,
  /WRONG_DIRECTION_FRAMES\s+equ\s+RACE_UPDATES_PER_SECOND\*2/,
  /lda\s+#RACE_UPDATES_PER_SECOND\s+sta\s+RaceTimeFrames/.test(flow),
  /fcb\s+RACE_UPDATES_PER_SECOND/.test(state),
  /lda\s+#RACE_UPDATES_PER_SECOND\s+sta\s+RaceTimeFrames/.test(physics),
].every((check) => check instanceof RegExp ? check.test(constants) : check);

const mainLoop = /MainLoop:\s+jsr\s+WaitFrame\s+jsr\s+RunGameFrame/m.test(main);
const raceHudBlock = rendering.slice(
  rendering.indexOf("UpdateRaceHud:"),
  rendering.indexOf("UpdateRaceHudTime:"),
);
const exactVisibleCountdown = [
  /dec\s+RaceTimeSeconds\s+jsr\s+UpdateRaceHudTime\s+tst\s+RaceTimeSeconds/.test(flow),
  /UpdateRaceHudTime:[\s\S]*?RaceHudText\+37[\s\S]*?RaceHudText\+38/.test(rendering),
  !/RaceHudText\+(?:37|38)/.test(raceHudBlock),
].every(Boolean);
const soundUpdateOffset = flow.indexOf("jsr     UpdateSound");
const carEraseOffset = flow.indexOf("jsr     EraseCars");
const boundedSound = soundAmbientCycles <= 4
  && soundEventCycles <= 6
  && soundMaxDelay <= 24;
const stateDrivenSound = [
  /^QueueSound:/m,
  /^UpdateSound:/m,
  /SoundRaceStart:\s+lda\s+#SOUND_TYPE_START\s+bra\s+QueueSound/,
  /SoundCountdown:\s+lda\s+#SOUND_TYPE_COUNTDOWN\s+bra\s+QueueSound/,
  /SoundFinish:\s+lda\s+#SOUND_TYPE_FINISH\s+bra\s+QueueSound/,
  /SoundCrash:\s+lda\s+#SOUND_TYPE_CRASH[\s\S]*?^QueueSound:/m,
].every((pattern) => pattern.test(sound));
const errors = [];

if (frameStatus !== 0xA7E7) errors.push("frame status must use MO5 gate-array register $A7E7");
if (activeMask !== 0x80) errors.push("INITN must use bit 7");
if (videoFramesPerSecond !== 50) errors.push("video timing must use the MO5 50 Hz frame rate");
if (raceUpdatesPerSecond !== 25) errors.push("active-race clocks must use the measured 25 Hz update rate");
if (!edgeWait) errors.push("WaitFrame must wait for both active display and vertical blank");
if (!overrunAwareRaceWait) errors.push("active racing must not turn a small overrun into another skipped frame");
if (!timingUnits) errors.push("wall-clock durations must use the timing rate of their game state");
if (!mainLoop) errors.push("MainLoop must pace RunGameFrame through WaitFrame");
if (!exactVisibleCountdown) errors.push("race time glyphs must redraw only on the exact second boundary");
if (!stateDrivenSound) errors.push("event sounds must queue state instead of playing complete blocking tones");
if (soundUpdateOffset < 0 || carEraseOffset < 0 || soundUpdateOffset >= carEraseOffset) {
  errors.push("UpdateSound must run before active-race car restoration");
}
if (!boundedSound) errors.push("one update's sound burst exceeds its timing budget");
if (/FRAME_DELAY_(?:OUTER|INNER)/.test(constants + timing)) {
  errors.push("legacy fixed-delay timing is still present");
}

if (errors.length) {
  for (const error of errors) console.error(`error: ${error}`);
  process.exit(1);
}

console.log("Frame timing contract validated");
console.log("  MO5 INITN active-to-blank edge at $A7E7 bit 7");
console.log(`  ${videoFramesPerSecond} video frames/second, ${1000 / videoFramesPerSecond} ms each`);
console.log(`  ${raceUpdatesPerSecond} measured race updates/second, wall-clock counters compensated`);
console.log("  visible race countdown redraws on each exact 25-update second boundary");
console.log(`  bounded audio: ${soundEventCycles} event cycles, ${soundMaxDelay}-count maximum half-period`);
