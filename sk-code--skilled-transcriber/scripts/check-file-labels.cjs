#!/usr/bin/env node
'use strict';

const fs = require('node:fs');
const path = require('node:path');

function skip(message) {
  console.error(`SKIP: ${message}`);
  process.exit(3);
}

function main() {
  const projectDir = path.resolve(process.argv[2] || process.cwd());
  const skilledRoot = process.env.SKILLED_ROOT;
  if (!skilledRoot) skip('SKILLED_ROOT is not set');
  const skillRoot = path.resolve(__dirname, '..');
  const metadata = JSON.parse(fs.readFileSync(path.join(skillRoot, 'graph-metadata.json'), 'utf8'));
  const regressions = metadata.fileLabels;
  if (!Array.isArray(regressions) || regressions.length === 0) {
    throw new Error('graph-metadata.json has no fileLabels regressions');
  }
  const gateFile = path.join(
    skilledRoot,
    '.skilled/skills/sk-code/sk-code-quality/scripts/lib/gate-files.cjs',
  );
  if (!fs.existsSync(gateFile)) skip(`missing per-file matcher at ${gateFile}`);
  const { fileLabels } = require(gateFile);
  const block = metadata.surface_detection;
  const markers = (key) => (Array.isArray(block[key]) ? block[key] : [])
    .map((marker) => marker.toLowerCase());
  const surface = {
    label: block.label.toUpperCase(),
    role: block.role,
    pathMarkers: markers('pathMarkers'),
    fileMarkers: markers('fileMarkers'),
    contentMarkers: markers('contentMarkers'),
    skillRoot,
  };
  let failed = false;
  for (const regression of regressions) {
    const relative = regression.path;
    const absolute = path.resolve(projectDir, relative);
    const outside = path.relative(projectDir, absolute);
    if (outside.startsWith('..') || path.isAbsolute(outside)) {
      throw new Error(`regression path leaves the project: ${relative}`);
    }
    if (!Array.isArray(regression.requires) || regression.requires.length === 0) {
      throw new Error(`regression has no required labels: ${relative}`);
    }
    const facts = {
      matchPath: relative,
      text: fs.readFileSync(absolute, 'utf8'),
      insideHub: false,
      hubLabels: new Set(),
      skillRoots: new Set(),
    };
    const labels = fileLabels(facts, [surface]);
    const missing = regression.requires.filter((label) => !labels.includes(label));
    console.log(JSON.stringify({ file: relative, labels, missing }));
    if (missing.length > 0) failed = true;
  }
  if (failed) process.exitCode = 1;
}

try {
  main();
} catch (error) {
  console.error(`FAIL: ${error.message}`);
  process.exitCode = 1;
}
