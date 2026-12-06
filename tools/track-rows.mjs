// Expand the five MSB-first bytes on each authored track row.
export function decodeTrackRows(block) {
  return [...block.matchAll(/fcb\s+(%[01]{8}(?:,%[01]{8}){4})/g)]
    .map(([, bytes]) => bytes.replace(/[%,]/g, "").replaceAll("0", ".").replaceAll("1", "#"));
}
