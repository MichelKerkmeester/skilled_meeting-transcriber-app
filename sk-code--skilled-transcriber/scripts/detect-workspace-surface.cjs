#!/usr/bin/env node
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');

function skip(message) {
  console.error(`SKIP: ${message}`);
  process.exit(3);
}

async function main() {
  const projectArg = process.argv[2];
  if (!projectArg) {
    console.error('usage: node detect-workspace-surface.cjs <project-dir>');
    process.exit(2);
  }
  const projectDir = path.resolve(projectArg);
  if (!fs.existsSync(projectDir)) skip(`missing workspace fixture at ${projectDir}`);
  const skilledRoot = process.env.SKILLED_ROOT;
  if (!skilledRoot) skip('SKILLED_ROOT is not set');
  const pluginPath = path.join(
    skilledRoot,
    '.opencode/plugins/system-skilled-advisor.js',
  );
  if (!fs.existsSync(pluginPath)) skip(`missing advisor plugin at ${pluginPath}`);
  const pluginURL = pathToFileURL(pluginPath).href;
  // Expose the private function in memory and leave the installed plugin untouched.
  let source = fs.readFileSync(pluginPath, 'utf8');
  // Resolve imports from the plugin folder before loading the source from a data URL.
  source = source.replace(
    /(\bfrom\s*['"])(\.{1,2}\/[^'"]+)(['"])/g,
    (_match, prefix, specifier, suffix) => {
      const resolved = path.resolve(path.dirname(pluginPath), specifier);
      return `${prefix}${pathToFileURL(resolved).href}${suffix}`;
    },
  );
  source = source.split('import.meta.url').join(JSON.stringify(pluginURL));
  source += '\nexport { detectWorkspaceSurface as __testDetectWorkspaceSurface };\n';
  const moduleURL = `data:text/javascript;base64,${Buffer.from(source).toString('base64')}`;
  const plugin = await import(moduleURL);
  const detect = plugin.__testDetectWorkspaceSurface;
  if (typeof detect !== 'function') skip('the advisor plugin has no detectWorkspaceSurface function');
  const surface = detect(projectDir);
  console.log(surface === null ? 'null' : surface);
}

main().catch((error) => {
  console.error(`FAIL: workspace surface probe could not load: ${error.message}`);
  process.exit(1);
});
