#!/usr/bin/env node

import { decodeTrackRows, playerGateBounds, readTrackData, trackLayout } from "./track-rows.mjs";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const toolsDirectory = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(toolsDirectory, "..");
const constantsPath = path.join(projectRoot, "src", "constants.asm");
const outputDir = trackLayout === "classic" ? "build/classic" : "build";
const outputPath = process.argv[2]
  ? path.resolve(process.argv[2])
  : path.join(projectRoot, outputDir, "track-overview.svg");
const source = readTrackData(projectRoot);
const constantsSource = fs.readFileSync(constantsPath, "utf8");

function labelBlock(label) {
  const expression = new RegExp(
    `^${label}:\\n([\\s\\S]*?)(?=^[A-Za-z_][A-Za-z0-9_]*:)`,
    "m",
  );
  const match = source.match(expression);
  if (!match) {
    throw new Error(`Missing assembly label: ${label}`);
  }
  return match[1];
}

function trackRows(circuit) {
  return decodeTrackRows(labelBlock(`Circuit${circuit}TrackBits`));
}

function numericValues(label, directive) {
  const values = [];
  for (const line of labelBlock(label).split("\n")) {
    const match = line.match(new RegExp(`\\b${directive}\\s+(.+)$`));
    if (!match) continue;
    for (const field of match[1].split(",")) {
      const value = field.trim();
      if (/^\d+$/.test(value)) values.push(Number(value));
      else {
        const product = value.match(/^(\d+)\*(\d+)$/);
        if (product) values.push(Number(product[1]) * Number(product[2]));
      }
    }
  }
  return values;
}

function numericConstant(name) {
  const match = constantsSource.match(new RegExp(`^${name}\\s+equ\\s+(\\d+)$`, "m"));
  if (!match) throw new Error(`Missing numeric constant: ${name}`);
  return Number(match[1]);
}

function escapeXml(text) {
  return text.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");
}

const scale = 1;
const trackWidth = 320 * scale;
const trackHeight = 176 * scale;
const panelWidth = 344;
const panelHeight = 222;
const panelGapX = 18;
const panelGapY = 26;
const marginX = 18;
const top = 56;
const panelColumns = 4;
const circuitCount = 8;
const width = marginX * 2 + panelWidth * panelColumns + panelGapX * (panelColumns - 1);
const height = top + panelHeight * 2 + panelGapY + 54;
const names = [
  "Oval",
  "Hook",
  "Loop",
  "Angular U",
  "Horizontal U",
  "Twin lobes",
  "Vertical jump",
  "Ramp jump",
];
const finishColumns = numericValues("CircuitFinishColumn", "fcb");
const finishTopRows = numericValues("CircuitFinishTopRow", "fcb");
const finishBottomRows = numericValues("CircuitFinishBottomRow", "fcb");
const gateRadiusX = numericConstant("PLAYER_GATE_RADIUS_X");
const gateRadiusY = numericConstant("PLAYER_GATE_RADIUS_Y");
const finishGateRadiusX = numericConstant("PLAYER_FINISH_GATE_RADIUS_X");
const waypointColor = "#5ee7ff";
const startXsByCircuit = Array.from({ length: circuitCount }, (_, index) => (
  numericValues(`Circuit${index + 1}CarStartX`, "fdb").map((value) => value / 8)
));
const startColors = ["#ffd84a", "#ff5151", "#51a8ff", "#57db79"];
const svg = [];

svg.push(`<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}">`);
svg.push(`<rect width="100%" height="100%" fill="#0d1318"/>`);
svg.push(`<text x="${marginX}" y="31" fill="#f3f6f8" font-family="system-ui,sans-serif" font-size="22" font-weight="700">SUPER SPRINT MO5 · ${trackLayout.toUpperCase()} TRACKS</text>`);
svg.push(`<text x="${width - marginX}" y="30" text-anchor="end" fill="#9eabb4" font-family="system-ui,sans-serif" font-size="13">exact 40×22 collision maps</text>`);

for (let circuit = 1; circuit <= circuitCount; circuit += 1) {
  const column = (circuit - 1) % panelColumns;
  const row = Math.floor((circuit - 1) / panelColumns);
  const panelX = marginX + column * (panelWidth + panelGapX);
  const panelY = top + row * (panelHeight + panelGapY);
  const mapX = panelX + 12;
  const mapY = panelY + 34;
  const rows = trackRows(circuit);
  const startXs = startXsByCircuit[circuit - 1];
  const startYs = numericValues(
    circuit === 1 ? "Circuit1CarStartY" : "CircuitShiftedCarStartY",
    "fdb",
  ).map((value) => value / 8);

  if (rows.length !== 22 || rows.some((trackRow) => trackRow.length !== 40)) {
    throw new Error(`Circuit ${circuit} is not a 40x22 map`);
  }
  const roadCells = rows.flatMap((trackRow, y) => (
    [...trackRow].flatMap((cell, x) => (cell === "#" ? [[x, y]] : []))
  ));
  const roadXs = roadCells.map(([x]) => x);
  const roadYs = roadCells.map(([, y]) => y);
  const roadCenterX = (Math.min(...roadXs) + Math.max(...roadXs) + 1) * 4;
  const roadCenterY = (Math.min(...roadYs) + Math.max(...roadYs) + 1) * 4;
  if (Math.abs(roadCenterX - trackWidth / 2) > 4
    || Math.abs(roadCenterY - trackHeight / 2) > 4) {
    throw new Error(`Circuit ${circuit} road bounds are not centred in the playfield`);
  }

  const finishColumn = finishColumns[circuit - 1];
  const finishTop = finishTopRows[circuit - 1];
  const finishBottom = finishBottomRows[circuit - 1];
  if (finishTop >= finishBottom
    || rows.slice(finishTop, finishBottom).some((trackRow) => trackRow[finishColumn] !== "#")
    || (finishTop > 0 && rows[finishTop - 1][finishColumn] === "#")
    || (finishBottom < rows.length && rows[finishBottom][finishColumn] === "#")) {
    throw new Error(`Circuit ${circuit} finish line does not meet both lower-track borders`);
  }
  if (startXs.length !== 4 || startYs.length !== 4) {
    throw new Error(`Circuit ${circuit} does not define four grid positions`);
  }
  for (let car = 0; car < 4; car += 1) {
    const startX = startXs[car];
    const startY = startYs[car];
    if (startX + 7 >= finishColumn * 8) {
      throw new Error(`Circuit ${circuit} car ${car + 1} is not fully before the finish line`);
    }
    for (const offsetX of [0, 7]) {
      for (const offsetY of [0, 7]) {
        if (rows[(startY + offsetY) >> 3][(startX + offsetX) >> 3] !== "#") {
          throw new Error(`Circuit ${circuit} car ${car + 1} is not fully on the road`);
        }
      }
    }
  }
  for (let first = 0; first < 4; first += 1) {
    for (let second = first + 1; second < 4; second += 1) {
      if (Math.abs(startXs[first] - startXs[second]) < 8
        && Math.abs(startYs[first] - startYs[second]) < 8) {
        throw new Error(`Circuit ${circuit} starting cars ${first + 1} and ${second + 1} overlap`);
      }
    }
  }

  svg.push(`<g aria-label="Circuit ${circuit} ${escapeXml(names[circuit - 1])}">`);
  svg.push(`<rect x="${panelX}" y="${panelY}" width="${panelWidth}" height="${panelHeight}" rx="5" fill="#111b21" stroke="#34434c"/>`);
  svg.push(`<text x="${panelX + 12}" y="${panelY + 23}" fill="#f3f6f8" font-family="system-ui,sans-serif" font-size="15" font-weight="700">CIRCUIT ${circuit}</text>`);
  svg.push(`<text x="${panelX + panelWidth - 12}" y="${panelY + 23}" text-anchor="end" fill="#aeb9c0" font-family="system-ui,sans-serif" font-size="12">${escapeXml(names[circuit - 1])}</text>`);
  svg.push(`<rect x="${mapX}" y="${mapY}" width="${trackWidth}" height="${trackHeight}" fill="#18583c" stroke="#277651"/>`);

  for (let y = 0; y < rows.length; y += 1) {
    for (let x = 0; x < rows[y].length; x += 1) {
      if (rows[y][x] !== "#") continue;
      const pixelX = mapX + x * 8 * scale;
      const pixelY = mapY + y * 8 * scale;
      svg.push(`<rect x="${pixelX}" y="${pixelY}" width="${8 * scale}" height="${8 * scale}" fill="#555d64"/>`);
    }
  }

  for (let y = 0; y < rows.length; y += 1) {
    for (let x = 0; x < rows[y].length; x += 1) {
      if (rows[y][x] !== "#") continue;
      const x0 = mapX + x * 8 * scale;
      const y0 = mapY + y * 8 * scale;
      const x1 = x0 + 8 * scale;
      const y1 = y0 + 8 * scale;
      const curbColor = (x + y) % 2 === 0 ? "#f5e8cf" : "#d94b42";
      if (y === 0 || rows[y - 1][x] !== "#") svg.push(`<line x1="${x0}" y1="${y0}" x2="${x1}" y2="${y0}" stroke="${curbColor}" stroke-width="1.5"/>`);
      if (y === 21 || rows[y + 1][x] !== "#") svg.push(`<line x1="${x0}" y1="${y1}" x2="${x1}" y2="${y1}" stroke="${curbColor}" stroke-width="1.5"/>`);
      if (x === 0 || rows[y][x - 1] !== "#") svg.push(`<line x1="${x0}" y1="${y0}" x2="${x0}" y2="${y1}" stroke="${curbColor}" stroke-width="1.5"/>`);
      if (x === 39 || rows[y][x + 1] !== "#") svg.push(`<line x1="${x1}" y1="${y0}" x2="${x1}" y2="${y1}" stroke="${curbColor}" stroke-width="1.5"/>`);
    }
  }

  if (circuit === 7) {
    for (let rampX = 144; rampX < 176; rampX += 8) {
      svg.push(`<polygon points="${mapX + rampX},${mapY + 72} ${mapX + rampX + 4},${mapY + 64} ${mapX + rampX + 8},${mapY + 72}" fill="#f6d548"/>`);
      svg.push(`<polygon points="${mapX + rampX},${mapY + 104} ${mapX + rampX + 4},${mapY + 112} ${mapX + rampX + 8},${mapY + 104}" fill="#f6d548"/>`);
    }
  }
  if (circuit === 8) {
    svg.push(`<polygon points="${mapX + 176},${mapY + 64} ${mapX + 168},${mapY + 76} ${mapX + 176},${mapY + 88}" fill="#f6d548"/>`);
    svg.push(`<polygon points="${mapX + 192},${mapY + 64} ${mapX + 200},${mapY + 76} ${mapX + 192},${mapY + 88}" fill="#f6d548"/>`);
  }

  const waypointXs = numericValues(`Circuit${circuit}AiWaypointX`, "fdb");
  const waypointYs = numericValues(`Circuit${circuit}AiWaypointY`, "fcb");
  const route = waypointXs
    .map((x, index) => `${mapX + x + 4},${mapY + waypointYs[index] + 4}`)
    .join(" ");
  svg.push(`<polygon points="${route}" fill="none" stroke="${waypointColor}" stroke-width="1.4" stroke-dasharray="4 4" opacity="0.9"/>`);

  const gateXs = numericValues(`Circuit${circuit}PlayerRecoveryX`, "fdb");
  const gateYs = numericValues(`Circuit${circuit}PlayerRecoveryY`, "fcb");
  const bounds = playerGateBounds(numericValues, circuit, gateRadiusX, gateRadiusY, finishGateRadiusX);
  for (const [gate, [left, right, gateTop, gateBottom]] of bounds.entries()) {
    const gateX = mapX + gateXs[gate];
    const gateY = mapY + gateYs[gate];
    svg.push(`<rect x="${mapX + left}" y="${mapY + gateTop}" width="${right - left + 1}" height="${gateBottom - gateTop + 1}" fill="#ffcf4a" fill-opacity="0.08" stroke="#ffcf4a" stroke-width="1" stroke-dasharray="2 2"/>`);
    svg.push(`<circle cx="${gateX}" cy="${gateY}" r="7" fill="#111b21" stroke="#ffcf4a" stroke-width="1.2"/>`);
    svg.push(`<text x="${gateX}" y="${gateY + 3.5}" text-anchor="middle" fill="#ffdf72" font-family="system-ui,sans-serif" font-size="9" font-weight="700">${gate}</text>`);
  }

  const finishX = mapX + finishColumn * 8;
  const finishCheckerRows = (finishBottomRows[circuit - 1] - finishTopRows[circuit - 1]) * 2;
  for (let checkerY = 0; checkerY < finishCheckerRows; checkerY += 1) {
    for (let checkerX = 0; checkerX < 2; checkerX += 1) {
      const color = (checkerX + checkerY) % 2 === 0 ? "#ffffff" : "#1b2024";
      svg.push(`<rect x="${finishX + checkerX * 4}" y="${mapY + finishTopRows[circuit - 1] * 8 + checkerY * 4}" width="4" height="4" fill="${color}"/>`);
    }
  }

  for (let car = 0; car < 4; car += 1) {
    svg.push(`<rect x="${mapX + startXs[car]}" y="${mapY + startYs[car]}" width="7" height="7" rx="1" fill="${startColors[car]}" stroke="#111" stroke-width="1"/>`);
  }
  svg.push(`</g>`);
}

const legendY = height - 24;
svg.push(`<line x1="${marginX}" y1="${legendY - 5}" x2="${marginX + 28}" y2="${legendY - 5}" stroke="#5ee7ff" stroke-width="2" stroke-dasharray="5 4"/>`);
svg.push(`<text x="${marginX + 36}" y="${legendY}" fill="#aeb9c0" font-family="system-ui,sans-serif" font-size="12">AI racing line</text>`);
svg.push(`<rect x="${marginX + 155}" y="${legendY - 15}" width="16" height="12" fill="#18583c" stroke="#277651"/>`);
svg.push(`<text x="${marginX + 179}" y="${legendY}" fill="#aeb9c0" font-family="system-ui,sans-serif" font-size="12">collision grass / enforced divider</text>`);
svg.push(`<circle cx="${marginX + 400}" cy="${legendY - 8}" r="6" fill="#111b21" stroke="#ffcf4a"/>`);
svg.push(`<text x="${marginX + 414}" y="${legendY}" fill="#aeb9c0" font-family="system-ui,sans-serif" font-size="12">ordered player gates 0–7</text>`);
svg.push(`<text x="${width - marginX}" y="${legendY}" text-anchor="end" fill="#768690" font-family="system-ui,sans-serif" font-size="11">generated from src/game/tracks/${trackLayout}.asm</text>`);
svg.push(`</svg>`);

fs.mkdirSync(path.dirname(outputPath), { recursive: true });
fs.writeFileSync(outputPath, `${svg.join("\n")}\n`);
console.log(outputPath);
