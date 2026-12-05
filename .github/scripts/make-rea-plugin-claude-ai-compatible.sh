#!/usr/bin/env bash
# claude.ai cannot sync npm-sourced plugins, so copy the published rea-agents plugin into plugins/rea.
set -euo pipefail
version=$(node -p 'const s=require("./.claude-plugin/marketplace.json").plugins[0].source; if (s.source!=="npm"||s.package!=="rea-agents") throw new Error("upstream changed rea plugin source, review this script"); s.version')

tmp=$(mktemp -d)
npm pack "rea-agents@$version" --silent --pack-destination "$tmp" >/dev/null
tar -xzf "$tmp"/rea-agents-*.tgz -C "$tmp"

rm -rf plugins/rea
mkdir -p plugins/rea/.claude-plugin plugins/rea/assets
cp -R "$tmp/package/skills" plugins/rea/skills
cp "$tmp/package/assets/rea-plugin.png" plugins/rea/assets/
cp "$tmp/package/LICENSE" plugins/rea/

PACKAGED="$tmp/package/.claude-plugin/plugin.json" VERSION="$version" node <<'JS'
const fs = require("fs");
const write = (file, data) => fs.writeFileSync(file, JSON.stringify(data, null, 2) + "\n");
const { PACKAGED, VERSION } = process.env;
const plugin = JSON.parse(fs.readFileSync(PACKAGED));
plugin.mcpServers = { rea: { command: "npx", args: ["-y", `rea-agents@${VERSION}`, "mcp"] } };
write("plugins/rea/.claude-plugin/plugin.json", plugin);
const market = JSON.parse(fs.readFileSync(".claude-plugin/marketplace.json"));
market.plugins[0].source = "./plugins/rea";
write(".claude-plugin/marketplace.json", market);
JS

# The root manifest points at a ./skills folder that only exists in the npm build.
rm -f .claude-plugin/plugin.json
rm -rf "$tmp"
