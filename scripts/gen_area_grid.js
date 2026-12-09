// Generates Data_<Flavor>/mapdata_area_grid.lua: the AreaID of every 33-yard terrain square (MCNK chunk) of
// each continent, read from this client's own root ADT files. See README.md for usage.
//
// Format (one table per map, one string per tile that has at least one area):
//
//   Twm_areagrid["Azeroth"] = {
//       [tile] = "area*count,area*count,...",
//   }
//
//   tile  = row * 64 + col, where col and row are the two numbers of the ADT file name
//           (<map>_<col>_<row>.adt) -- the same tile key as everywhere else in this addon.
//   the string lists the tile's 16 x 16 squares run-length encoded ("area*count"), in the order
//           index = indexY * 16 + indexX, indexX/indexY being the MCNK header's own (0x04/0x08), i.e.
//           indexX runs along Big X and indexY along Big Y, both towards smaller values (see below).
//   area  = the raw AreaID of the square's MCNK (0: none). Sub-areas are kept as they are, not rolled up
//           to their zones.
//
// A square's centre in Big coordinates (same formula as gen_poi_areas.js / gen_area_centroids.js):
//   bigX = (32 - col - (indexX + 0.5) / 16) * 1600 / 3
//   bigY = (32 - row - (indexY + 0.5) / 16) * 1600 / 3
//
// The file ends with Twm_areazones[area] = zone, the top-level zone of every area that has a parent (AreaTable's
// ParentAreaID walked up to the top; an area with no entry is a zone itself).
//
// Tiles whose squares are all area 0 are left out. Phased copies of an area (the same AreaID painted on
// a far-away second piece of terrain) are kept: they are real terrain of the map.

const fs = require('fs');
const path = require('path');
const { parseCsvFile, findCsv } = require('./csv');
const { areasOfAdtDir, buildAliases } = require('./phase_alias');
const { flavorDir, ensureDb2Csv, ensureExtracted, envOr, resolveMapKeys, readCandidates } = require('./extract');

const ID_MCNK = (77 << 24) | (67 << 16) | (78 << 8) | 75; // 'M', 'C', 'N', 'K' as the file stores them, read little-endian
const AREAID_OFFSET = 0x34;
const INDEXX_OFFSET = 0x04;
const INDEXY_OFFSET = 0x08;

const escapeRegExp = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

// The 256 areas of a tile's squares, or null when the file has no MCNK at all.
function readTileAreas(filePath) {
	const buf = fs.readFileSync(filePath);
	const areas = new Array(256).fill(0);
	let found = 0;
	let offset = 0;
	while (offset + 8 <= buf.length) {
		const magic = buf.readUInt32LE(offset);
		const size = buf.readUInt32LE(offset + 4);
		const dataStart = offset + 8;
		if (magic === ID_MCNK && dataStart + AREAID_OFFSET + 4 <= buf.length) {
			const indexX = buf.readUInt32LE(dataStart + INDEXX_OFFSET);
			const indexY = buf.readUInt32LE(dataStart + INDEXY_OFFSET);
			if (indexX < 16 && indexY < 16) {
				areas[indexY * 16 + indexX] = buf.readUInt32LE(dataStart + AREAID_OFFSET);
				found++;
			}
		}
		offset = dataStart + size;
	}
	return found > 0 ? areas : null;
}

function encodeRuns(areas) {
	const parts = [];
	let current = areas[0];
	let count = 1;
	for (let i = 1; i < areas.length; i++) {
		if (areas[i] === current) {
			count++;
		} else {
			parts.push(current + '*' + count);
			current = areas[i];
			count = 1;
		}
	}
	parts.push(current + '*' + count);
	return parts.join(',');
}

function parseArgs(argv) {
	const opts = {
		workDir: null, flavor: null, clientDir: null, online: false, clientLocale: 'enUS',
		out: null, force: false, proxy: null, maps: null, candidatesKind: null, over: null,
	};

	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === '--work-dir') opts.workDir = argv[++i];
		else if (a === '--flavor') opts.flavor = argv[++i];
		else if (a === '--client-dir') opts.clientDir = argv[++i];
		else if (a === '--online') opts.online = true;
		else if (a === '--client-locale') opts.clientLocale = argv[++i];
		else if (a === '--out') opts.out = argv[++i];
		else if (a === '--force') opts.force = true;
		else if (a === '--proxy') opts.proxy = argv[++i];
		else if (a === '--maps') opts.maps = argv[++i];
		else if (a === '--candidates') opts.candidatesKind = argv[++i];
		else if (a === '--over') opts.over = argv[++i];
		else throw new Error(`Unknown option: ${a}`);
	}

	return opts;
}

function printUsage() {
	console.error('Usage: node gen_area_grid.js --work-dir <dir> --flavor <product> (--client-dir <path> | --online) --out <out-file.lua> (--candidates continents | --maps <Name1,Name2,...>) [--over <base map>|auto] [--force] [--proxy <url>]');
	console.error('  --over <base map>|auto: the maps given are terrain swap maps (auto: of each one\'s own base map, candidates/phases.json): the areas of a phase that are the same places as areas of the base map are written as Twm_areaphase[phase AreaID] = base AreaID (see phase_alias.js).');
	console.error('  Root ADTs are self-extracted (via CASCConsole) if not already present under <work-dir>/<flavor>/world/...');
}

function main() {
	let opts;
	try {
		opts = parseArgs(process.argv.slice(2));
	} catch (e) {
		console.error(e.message);
		printUsage();
		process.exit(1);
	}
	opts.workDir = envOr(opts.workDir, 'WORK_DIR');
	opts.clientDir = envOr(opts.clientDir, 'CLIENT_DIR');
	opts.flavor = envOr(opts.flavor, 'FLAVOR');
	opts.proxy = envOr(opts.proxy, 'PROXY');

	if (!opts.workDir || !opts.flavor || !opts.out) {
		printUsage();
		process.exit(1);
	}
	let maps;
	try {
		maps = resolveMapKeys({ maps: opts.maps, candidatesKind: opts.candidatesKind, workDir: opts.workDir, flavor: opts.flavor });
	} catch (e) {
		console.error(e.message);
		printUsage();
		process.exit(1);
	}
	if (maps.length === 0) {
		console.error(`No maps to process (candidates/${opts.candidatesKind}.json is empty) -- nothing to do.`);
		process.exit(0);
	}

	const flavorDirPath = flavorDir(opts.workDir, opts.flavor);
	const extractOpts = {
		workDir: opts.workDir, flavor: opts.flavor,
		clientDir: opts.clientDir, online: opts.online, clientLocale: opts.clientLocale,
		force: opts.force,
	};

	ensureDb2Csv({ ...extractOpts, table: 'AreaTable', proxy: opts.proxy });
	const parentOf = {}, nameOf = {};
	for (const r of parseCsvFile(findCsv(flavorDirPath, 'AreaTable.'))) {
		parentOf[r.ID] = parseInt(r.ParentAreaID, 10);
		nameOf[r.ID] = r.AreaName_lang;
	}
	const phaseParents = {};
	if (opts.over === 'auto') for (const p of readCandidates(opts.workDir, opts.flavor, 'phases')) phaseParents[p.key] = p.parentKey;
	const aliases = {};

	for (const mapName of maps) {
		const lower = escapeRegExp(mapName.toLowerCase());
		ensureExtracted({
			...extractOpts,
			pattern: `^world/maps/${lower}/([^/]+\\.wdt|[^/]+_\\d+_\\d+\\.adt)$`,
			checkPaths: [path.join('world', 'maps', mapName.toLowerCase(), `${mapName.toLowerCase()}.wdt`)],
		});
	}

	let output = "-- GENERATED FILE -- do not hand-edit, regenerate with scripts/gen_area_grid.js\n"
		+ "-- and replace this file wholesale. See scripts/README.md for details.\n"
		+ "--\n"
		+ "-- The AreaID of every 33-yard terrain square of each map, from the root ADTs' MCNK chunks.\n"
		+ "-- Twm_areagrid[\"<Map>\"][tile] = \"area*count,area*count,...\": tile = row * 64 + col (the ADT file\n"
		+ "-- name's own two numbers), then the tile's 16 x 16 squares run-length encoded in the order\n"
		+ "-- indexY * 16 + indexX (the MCNK header's own indexes). A square's centre, in Big coordinates:\n"
		+ "--   bigX = (32 - col - (indexX + 0.5) / 16) * 1600 / 3\n"
		+ "--   bigY = (32 - row - (indexY + 0.5) / 16) * 1600 / 3\n"
		+ "-- Area 0 = none; tiles without any area are left out.\n"
		+ "-- Twm_areazones[area] = the top-level zone the area is in (AreaTable's ParentAreaID walked up to the\n"
		+ "-- top), for the areas that are not top-level themselves; an area with no entry is a zone itself.\n\n"
		+ "Twm_areagrid = Twm_areagrid or {}\n\n";

	const usedAreas = new Set();

	for (const mapName of maps) {
		const adtDir = path.join(flavorDirPath, 'world', 'maps', mapName.toLowerCase());
		if (!fs.existsSync(adtDir)) {
			console.error(`WARNING: ${adtDir} does not exist -- skipping ${mapName}`);
			continue;
		}

		// a terrain swap map: its tiles replace the base map's whole, so a tile with no area in it (Forever's Dalaran City has
		// none) is written too, as a blank one: the areas of the terrain it replaces are gone
		const isSwap = opts.over === 'auto' ? Boolean(phaseParents[mapName]) : Boolean(opts.over);
		const tiles = [];
		const re = /(?:^|_)(\d+)_(\d+)\.adt$/i;
		for (const f of fs.readdirSync(adtDir)) {
			const m = re.exec(f);
			if (!m) continue;
			const col = parseInt(m[1], 10);
			const row = parseInt(m[2], 10);
			const areas = readTileAreas(path.join(adtDir, f));
			if (!areas || (areas.every(a => a === 0) && !isSwap)) continue;
			tiles.push({ tile: row * 64 + col, text: encodeRuns(areas), areas });
		}
		tiles.sort((a, b) => a.tile - b.tile);

		const distinct = new Set();
		let runs = 0;
		for (const t of tiles) {
			for (const a of t.areas) distinct.add(a);
			runs += t.text.split(',').length;
		}
		distinct.delete(0);
		for (const a of distinct) usedAreas.add(a);

		// a terrain swap map: its areas that are the same places as areas of the base map (phase_alias.js)
		const overKey = opts.over === 'auto' ? phaseParents[mapName] : opts.over;
		if (overKey) {
			const found = buildAliases({
				parentOf, nameOf,
				baseAreas: areasOfAdtDir(path.join(flavorDirPath, 'world', 'maps', overKey.toLowerCase())),
				swapAreas: distinct,
			});
			Object.assign(aliases, found);
			console.error(`  ${Object.keys(found).length} of its areas are areas of ${overKey}`);
		}
		console.error(`${mapName}: ${tiles.length} tiles with areas, ${distinct.size} distinct areas, ${runs} runs`);

		output += `Twm_areagrid["${mapName}"] = {\n`;
		for (const t of tiles)
			output += `    [${t.tile}] = "${t.text}",\n`;
		output += '}\n';
	}

	// the top-level zone of every area that has a parent
	const zones = [];
	for (const area of [...usedAreas].sort((a, b) => a - b)) {
		let root = area;
		for (let guard = 0; guard < 10 && parentOf[root]; guard++) root = parentOf[root];
		if (root !== area) zones.push(`[${area}]=${root}`);
	}
	// (added to the table, not assigned: another file of this kind -- a terrain swap map's -- adds its own)
	output += '\nTwm_areazones = Twm_areazones or {}\nfor area, zone in pairs({\n';
	for (let i = 0; i < zones.length; i += 8)
		output += '    ' + zones.slice(i, i + 8).join(', ') + ',\n';
	output += '}) do Twm_areazones[area] = zone end\n';
	console.error(`${zones.length} of ${usedAreas.size} areas have a top-level zone of their own`);

	const aliasList = Object.entries(aliases).sort((x, y) => x[0] - y[0]).map(([x, b]) => `[${x}]=${b}`);
	if (aliasList.length > 0) {
		output += '\n-- Twm_areaphase[a terrain swap map\'s AreaID] = the AreaID of the base map it is the same place as (scripts/phase_alias.js)\nTwm_areaphase = Twm_areaphase or {}\nfor phase, area in pairs({\n';
		for (let i = 0; i < aliasList.length; i += 8)
			output += '    ' + aliasList.slice(i, i + 8).join(', ') + ',\n';
		output += '}) do Twm_areaphase[phase] = area end\n';
	}

	fs.writeFileSync(opts.out, output);
	console.error(`\nWritten: ${opts.out} (${(output.length / 1024).toFixed(0)} KB)`);
}

main();
