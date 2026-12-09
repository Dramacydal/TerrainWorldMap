// Generates Data_<Flavor>/mapdata_terrain_swaps.lua: the maps the game uses to swap the terrain of another map
// (terrain phasing: the server's SMSG_PHASE_SHIFT_CHANGE names them in VisibleMapIDs, the client then draws their
// tiles in place of the base map's, at the same tile coordinates). See README.md for usage.
//
// The rule, from the client's own Map.db2 (Map.csv): a swap map is a map whose ParentMapID is the base map it swaps
// (no other map has a ParentMapID, whatever its InstanceType: checked in all four clients; Era: 2868 "Eastern
// Plaguelands (Scarlet Raid Phase)", parent 0). The list is candidates/phases.json (gen_candidates.js): the swap
// maps whose base is a map this addon draws. What the client data does NOT say is when a swap is active -- that is the server's -- so that part is
// the hand-maintained Twm_SeasonOnlyMaps (a swap map listed there is applied while that season is active, see
// TerrainWorldMap.lua's TWM_TerrainSwapSource). The tiles a swap map has come from parse_wdt.js --maps <its ID>
// (Data_<Flavor>/mapdata_tiles_phases.lua); this script prints that command for each map it finds.
//
// Output:
//   Twm_TerrainSwaps = {
//       {map = "<base map directory>", source = "<swap map directory>", id = "<swap map ID>", name = "<its name>",
//        baseID = "<base map ID>", baseName = "<its name>"},
//   }
// where `map` is the Directory of the base map (the key Twm_WDTValidTiles / Twm_areagrid use for a continent) and
// `source` the swap map's own directory (the key of its tiles, areas and landmarks in the data tables, and of its minimap
// directory), `id` its Map ID (what Twm_SeasonOnlyMaps lists) -- one and the same for the maps whose directory is their ID.

const fs = require('fs');
const path = require('path');
const { parseCsvFile, findCsv } = require('./csv');
const { flavorDir, ensureDb2Csv, envOr, readCandidates } = require('./extract');

function parseArgs(argv) {
	const opts = { workDir: null, flavor: null, out: null, force: false, proxy: null };
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === '--work-dir') opts.workDir = argv[++i];
		else if (a === '--flavor') opts.flavor = argv[++i];
		else if (a === '--out') opts.out = argv[++i];
		else if (a === '--force') opts.force = true;
		else if (a === '--proxy') opts.proxy = argv[++i];
		else throw new Error(`Unknown option: ${a}`);
	}
	return opts;
}

function main() {
	let opts;
	try {
		opts = parseArgs(process.argv.slice(2));
	} catch (e) {
		console.error(e.message);
		process.exit(1);
	}
	opts.workDir = envOr(opts.workDir, 'WORK_DIR');
	opts.flavor = envOr(opts.flavor, 'FLAVOR');
	opts.proxy = envOr(opts.proxy, 'PROXY');
	if (!opts.workDir || !opts.flavor || !opts.out) {
		console.error('Usage: node gen_terrain_swaps.js --work-dir <dir> --flavor <product> --out <out-file.lua> [--force] [--proxy <url>]  (run gen_candidates.js first)');
		process.exit(1);
	}

	// the swap maps of the maps this addon draws (gen_candidates.js: candidates/phases.json) and their names
	ensureDb2Csv({ workDir: opts.workDir, flavor: opts.flavor, table: 'Map', proxy: opts.proxy, force: opts.force });
	const rows = parseCsvFile(findCsv(flavorDir(opts.workDir, opts.flavor), 'Map.'));
	const byID = {};
	for (const r of rows) byID[r.ID] = r;

	const swaps = readCandidates(opts.workDir, opts.flavor, 'phases').map(p => ({
		id: p.id, source: p.key, name: byID[p.id] ? byID[p.id].MapName_lang : p.key,
		base: p.parentKey, baseID: p.parent, baseName: byID[p.parent] ? byID[p.parent].MapName_lang : p.parentKey,
	}));

	let output = "-- GENERATED FILE -- do not hand-edit, regenerate with scripts/gen_terrain_swaps.js\n"
		+ "-- and replace this file wholesale. See scripts/README.md for details.\n"
		+ "--\n"
		+ "-- The maps the game uses to swap the terrain of another map (terrain phasing): the maps of Map.db2 that have a\n"
		+ "-- ParentMapID, the base map they swap. `map` is the base map's directory, `source` the\n"
		+ "-- swap map's directory (its key in the data tables) and `id` its Map ID. The tiles of a swap map are in mapdata_tiles_phases.lua. When a swap is active\n"
		+ "-- the client data does not say: a swap map listed in Twm_SeasonOnlyMaps (mapdata_seasons.lua) is applied while\n"
		+ "-- that season is active (TWM_TerrainSwapSource, TerrainWorldMap.lua).\n\n"
		+ "Twm_TerrainSwaps = {\n";
	for (const s of swaps) {
		output += `    {map = "${s.base}", source = "${s.source}", id = "${s.id}", name = "${s.name.replace(/"/g, "'")}", baseID = "${s.baseID}", baseName = "${s.baseName.replace(/"/g, "'")}"},\n`;
	}
	output += "}\n";
	fs.writeFileSync(opts.out, output);

	console.error(`${swaps.length} terrain swap map(s) in ${opts.flavor}:`);
	for (const s of swaps) console.error(`  ${s.id} ${s.name}  (swaps ${s.base})`);
	if (swaps.length > 0) {
		console.error('Their tiles, areas and landmarks (all of them at once):');
		console.error(`  node parse_wdt.js --work-dir <dir> --flavor ${opts.flavor} --client-dir <path> --out Data_<Flavor>/mapdata_tiles_phases.lua --candidates phases`);
		console.error(`  node gen_area_grid.js --work-dir <dir> --flavor ${opts.flavor} --client-dir <path> --out Data_<Flavor>/mapdata_area_grid_phases.lua --candidates phases`);
		console.error(`  node gen_poi_areas.js --work-dir <dir> --flavor ${opts.flavor} --client-dir <path> --mapareas-file Data_<Flavor>/mapdata_continents.lua --out Data_<Flavor>/mapdata_poi_areas_phases.lua --candidates phases --over auto`);
	}
	console.error(`\nWritten: ${opts.out}`);
}

main();
