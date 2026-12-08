// Regenerates Data_<Flavor>/mapdata_poi_flightmasters.lua's Twm_flightmasters
// (marker positions + faction + per-locale names), Twm_taxipaths (raw route
// graph), and Twm_taxipathnodes (real curved route shapes) from TaxiNodes.db2
// joined against TaxiPath.db2 and TaxiPathNode.db2.
//
// Each Twm_flightmasters entry is a table with named fields --
// {id, faction, name = {enUS = ..., deDE = ..., ...}, x, y} -- rather than
// the positional {field1, field2, ...} arrays every other Twm_poi_* table
// uses, specifically to fit the per-locale name table in cleanly. name is
// keyed by client locale because, unlike Landmarks/Capitals/Dungeons (see
// architecture.md's live-name-resolution section), a flight master has no
// AreaID/MapID of its own to resolve a live, locale-correct name from at
// render time -- every locale's name has to be baked in here instead, from
// TaxiNodes.db2 fetched once per locale (wago.tools:
// /db2/TaxiNodes/csv?product=<product>&locale=<locale>, self-downloaded per locale).
//
// Faction ("Alliance"/"Horde"/"Neutral"):
// TaxiNodes.Flags is a bitmask, bit 0x1 = usable by Alliance, bit 0x2 =
// usable by Horde (confirmed empirically against known-faction hubs, e.g.
// Stormwind/Ironforge = 1, Undercity/Tarren Mill = 2). Both bits set (3)
// means "usable by both factions" -- confirmed against the Eastern
// Plaguelands faction-war towers -- mapped to "Neutral". Flags == 0
// (neither bit) is NOT treated as Neutral -- see isRealFlightPoint below,
// it's dropped entirely instead, since in practice it only ever showed up
// on junk/duplicate rows in this data, never a genuinely reachable node
// that wasn't also covered by a proper Flags 1/2/3 row.
//
// Junk rows: TaxiNodes.db2 also carries a lot of rows that aren't real,
// player-choosable flight points -- boat/zeppelin dock waypoints ("Transport,
// ..."), scripted one-off quest flights ("Quest Path ...: ..."), a dev-only
// island ("Programmer Isle"), and generic scripted targets ("Generic, ...").
// Used to be filtered by a name-prefix heuristic, but every single one of
// these rows already has Flags == 0 (neither faction bit) -- confirmed
// empirically across all 4 flavors' full TaxiNodes tables, 0 false
// negatives -- so isRealFlightPoint's own flags check below already drops
// every one of them on its own; the name pattern never actually did
// anything a plain DB2 field check didn't already cover, so it was removed.
//
// Separately, a node with zero TaxiPath rows referencing it (either
// direction) is dropped regardless of name -- confirmed against WoW:
// Forever's "zzOLD..." rows (Blizzard's rename-instead-of-delete
// convention for deprecated/replaced data): these pass every other check
// but are fully disconnected, so this structural signal catches them (and
// anything like them in the future) without relying on a name pattern.
//
// Positions use the same {bigX, bigY} = {Pos_1, Pos_0} convention as
// AreaTrigger in gen_poi_instances.js (raw world coords ARE Big coords,
// just axis-swapped, no zone-box percentage math needed here). Each
// marker's TaxiNode ID is kept (the `id` field) so Lua can join it back
// against Twm_taxipaths.
//
// Twm_taxipaths is the raw TaxiPath.db2 table (id, from, to), filtered only
// to rows where BOTH endpoints survived the junk/continent filter above --
// deliberately NOT deduped (A->B and B->A can both exist as separate rows
// for the same real route) and NOT restricted to same-continent pairs.
// That's left to a runtime pass (see TaxiRoutes.lua) that builds both a
// per-node neighbor list (for the hover-preview line display) and a
// deduped per-continent route list (for the "always show" toggle) --
// dedup has to happen after the join since it depends on which pairs
// actually resolve to the same continent, which is runtime-only info.
//
// Twm_taxipathnodes holds TaxiPathNode.db2's actual spline points, keyed by
// TaxiPath.ID and ordered by NodeIndex -- only for PathIDs that survived
// into Twm_taxipaths above, so junk/filtered routes don't drag their spline
// data along. FlightPaths.lua draws the straight endpoint-to-endpoint line
// by default and only walks this curved spline while Shift is held (holding
// Shift is the toggle for "show the real flight path shape" -- see
// sets/flightmasters.lua's tooltip and FlightPaths.lua for the rendering
// side).

const fs = require('fs');
const path = require('path');
const { parseCsvFile, findCsv } = require('./csv');
const { flavorDir, ensureDb2Csv, envOr } = require('./extract');
const { skipTransportPaths, isSkipped } = require('./skip_lists');

// Client locales TaxiNodes.Name_lang is fetched for (wago.tools:
// /db2/TaxiNodes/csv?product=<product>&locale=<locale>) -- flight masters
// have no live-resolvable name API (unlike Landmarks/Capitals/Dungeons,
// see architecture.md's live-name-resolution section), so every locale's
// name has to be baked in at generation time instead. enUS is also the
// structural source of truth (Flags/CharacterBitNumber/Pos/ContinentID are
// identical across locale exports -- only Name_lang differs), so it's
// required; the rest are optional per-locale name overlays.
const LOCALES = ['enUS', 'deDE', 'esES', 'esMX', 'frFR', 'itIT', 'koKR', 'ptBR', 'ruRU', 'zhCN', 'zhTW'];

// A node with neither faction bit set (Flags & 3 == 0) or with
// CharacterBitNumber == 0 is dropped -- CharacterBitNumber is which bit of
// the player's "known taxi nodes" bitmask this node occupies once unlocked;
// 0 turned out to mean "not a real, individually-unlockable flight point"
// (confirmed: junk rows like "Northshire Abbey"/"Naxxramas"/"Southshore
// Ferry" all have it, alongside a redundant zero-flags duplicate of the
// real Booty Bay node that already exists separately with Flags 1 and 2).
// Trade-off: this also drops a few rows that otherwise looked legitimate --
// the Eastern Plaguelands faction-war towers and one of the two "Nighthaven,
// Moonglade" entries all have Flags == 3 (a real faction-restriction value)
// but CharacterBitNumber == 0 too, so they're excluded as well.
function isRealFlightPoint(n) {
	const flags = parseInt(n.Flags, 10) || 0;
	if ((flags & 3) === 0) return false;
	if ((parseInt(n.CharacterBitNumber, 10) || 0) === 0) return false;
	return true;
}

// TaxiPathNode.Flags: a stop (the boat or zeppelin waits at a dock), a teleport (the transport
// jumps from this node to the next one).
const TAXI_NODE_TELEPORT = 1;
const TAXI_NODE_STOP = 2;
// Stops closer than this on one continent are one dock (a loop stops at its start twice).
const TRANSPORT_DOCK_MERGE_YARDS = 100;
// Every stop of a boat or zeppelin lasts at least this many seconds (TaxiPathNode.Delay).
const TRANSPORT_MIN_STOP_DELAY = 30;
// A route whose nodes are higher than this on average (TaxiPathNode.Loc_2) is in the air: a zeppelin.
// The routes of all four flavors are 0 (boats) or 50 and more.
const TRANSPORT_AIR_MIN_HEIGHT = 20;
// A loop's last nodes (at most this many, within this many yards) are its first ones again.
const TRANSPORT_MAX_LOOP_REPEAT = 6;
const TRANSPORT_LOOP_REPEAT_YARDS = 25;

function extractContinentNames(luaText) {
	const names = new Set();
	const re = /Twm_mapareas\["([^"]+)"\]\s*=\s*\{/g;
	let m;
	while ((m = re.exec(luaText)))
		names.add(m[1]);
	return names;
}

function factionFor(flagsStr) {
	const flags = parseInt(flagsStr, 10) || 0;
	const alliance = (flags & 1) !== 0;
	const horde = (flags & 2) !== 0;
	if (alliance && !horde) return 'Alliance';
	if (horde && !alliance) return 'Horde';
	return 'Neutral';
}

function parseArgs(argv) {
	const opts = { workDir: null, flavor: null, mapareasFile: null, out: null, force: false, proxy: null };
	for (let i = 0; i < argv.length; i++) {
		const a = argv[i];
		if (a === '--work-dir') opts.workDir = argv[++i];
		else if (a === '--flavor') opts.flavor = argv[++i];
		else if (a === '--mapareas-file') opts.mapareasFile = argv[++i];
		else if (a === '--out') opts.out = argv[++i];
		else if (a === '--force') opts.force = true;
		else if (a === '--proxy') opts.proxy = argv[++i];
		else throw new Error(`Unknown option: ${a}`);
	}
	return opts;
}

function printUsage() {
	console.error('Usage: node gen_poi_flightmasters.js --work-dir <dir> --flavor <product> --mapareas-file <target flavor mapdata_continents.lua> --out <out-file.lua> [--force] [--proxy <url>]');
	console.error('  TaxiNodes.<locale>.csv is self-downloaded for each of ' + LOCALES.join('/') + '.');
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
	opts.flavor = envOr(opts.flavor, 'FLAVOR');
	opts.proxy = envOr(opts.proxy, 'PROXY');

	if (!opts.workDir || !opts.flavor || !opts.mapareasFile || !opts.out) {
		printUsage();
		process.exit(1);
	}

	const dl = { workDir: opts.workDir, flavor: opts.flavor, force: opts.force, proxy: opts.proxy };
	ensureDb2Csv({ ...dl, table: 'TaxiPath' });
	ensureDb2Csv({ ...dl, table: 'TaxiPathNode' });
	ensureDb2Csv({ ...dl, table: 'Map' });
	for (const locale of LOCALES)
		ensureDb2Csv({ ...dl, table: 'TaxiNodes', locale });
	const flavorDirPath = flavorDir(opts.workDir, opts.flavor);
	const localesDir = path.join(flavorDirPath, 'locales');

	// enUS is both a name locale AND the structural source of truth --
	// Flags/CharacterBitNumber/Pos/ContinentID are identical across every
	// locale's export of the same DB2 row, only Name_lang differs.
	const taxiNodeRows = parseCsvFile(findCsv(localesDir, 'TaxiNodes.enUS.'));
	const taxiPathRows = parseCsvFile(findCsv(flavorDirPath, 'TaxiPath.'));
	const taxiPathNodeRows = parseCsvFile(findCsv(flavorDirPath, 'TaxiPathNode.'));
	const mapRows = parseCsvFile(findCsv(flavorDirPath, 'Map.'));
	const continentNames = extractContinentNames(fs.readFileSync(opts.mapareasFile, 'utf8'));

	// Name_lang for every other locale, keyed by TaxiNode ID -- missing
	// locale files are skipped with a warning rather than a hard failure,
	// so a partial locale set still produces usable (just less-translated)
	// output instead of nothing.
	const namesByLocale = {};
	for (const locale of LOCALES) {
		if (locale === 'enUS') continue;
		let rows;
		try {
			rows = parseCsvFile(findCsv(localesDir, `TaxiNodes.${locale}.`));
		} catch (e) {
			console.error(`Skipping ${locale}: ${e.message}`);
			continue;
		}
		const byID = {};
		for (const r of rows) byID[r.ID] = r.Name_lang;
		namesByLocale[locale] = byID;
	}

	const mapByID = {};
	for (const r of mapRows) mapByID[r.ID] = r;

	// A node with zero TaxiPath rows referencing it (either direction) has
	// no route to anywhere -- a real, player-usable flight master always
	// has at least one. Confirmed against WoW: Forever's own "zzOLD..."
	// rows (Blizzard's internal rename-instead-of-delete convention for
	// deprecated/replaced data, e.g. "zzOLDBolder'ok, Riverglades") --
	// these otherwise pass every other check (real faction flags, nonzero
	// CharacterBitNumber) but are fully disconnected leftover dev rows, so
	// this structural check catches them (and any future junk like it)
	// without needing to keep a name-prefix pattern up to date.
	const nodeIDsWithPaths = new Set();
	for (const p of taxiPathRows) {
		nodeIDsWithPaths.add(p.FromTaxiNode);
		nodeIDsWithPaths.add(p.ToTaxiNode);
	}

	// Surviving nodes only, keyed by TaxiNode ID -- TaxiPath edges reference
	// junk/off-continent nodes too, and both endpoints must have survived
	// for a route to be drawable.
	const nodeByID = {};
	const byContinent = {};
	let kept = 0, notRealSkipped = 0, noContinentSkipped = 0, noRouteSkipped = 0;

	for (const n of taxiNodeRows) {
		if (!isRealFlightPoint(n)) {
			notRealSkipped++;
			continue;
		}

		if (!nodeIDsWithPaths.has(n.ID)) {
			noRouteSkipped++;
			continue;
		}

		const contMapRow = mapByID[n.ContinentID];
		const contName = contMapRow && contMapRow.Directory;
		if (!contName || !continentNames.has(contName)) {
			noContinentSkipped++;
			continue;
		}

		const x = parseFloat(n.Pos_1), y = parseFloat(n.Pos_0);
		const names = { enUS: n.Name_lang };
		for (const locale of Object.keys(namesByLocale)) {
			const localized = namesByLocale[locale][n.ID];
			if (localized) names[locale] = localized;
		}
		const entry = { id: n.ID, continent: contName, faction: factionFor(n.Flags), names, x, y };
		nodeByID[n.ID] = entry;
		(byContinent[contName] = byContinent[contName] || []).push(entry);
		kept++;
	}

	console.error(`${kept} flight masters kept (${notRealSkipped} failed the faction-flags/CharacterBitNumber check, ${noRouteSkipped} had no TaxiPath route at all, ${noContinentSkipped} not on an open-world continent)`);

	// Raw TaxiPath rows, filtered only to pairs where both endpoints
	// survived the junk/continent filter above -- no dedup, no
	// continent-matching. See this file's header for why.
	const paths = [];
	let pathsKept = 0, pathsMissingNode = 0;

	for (const p of taxiPathRows) {
		if (!nodeByID[p.FromTaxiNode] || !nodeByID[p.ToTaxiNode]) {
			pathsMissingNode++;
			continue;
		}
		paths.push({ id: p.ID, from: p.FromTaxiNode, to: p.ToTaxiNode });
		pathsKept++;
	}

	console.error(`${pathsKept} flight paths kept (${pathsMissingNode} referenced a filtered-out node)`);

	// Spline points, grouped by PathID and ordered by NodeIndex -- only for
	// PathIDs that survived into `paths` above.
	const keptPathIDs = new Set(paths.map(p => p.id));
	const nodesByPath = {};
	let splineNodesKept = 0, splineNodesSkipped = 0;

	for (const n of taxiPathNodeRows) {
		if (!keptPathIDs.has(n.PathID)) {
			splineNodesSkipped++;
			continue;
		}
		(nodesByPath[n.PathID] = nodesByPath[n.PathID] || []).push(n);
		splineNodesKept++;
	}
	for (const pid in nodesByPath) {
		nodesByPath[pid].sort((a, b) => parseInt(a.NodeIndex, 10) - parseInt(b.NodeIndex, 10));
	}

	console.error(`${splineNodesKept} spline points kept across ${Object.keys(nodesByPath).length} paths (${splineNodesSkipped} belonged to a filtered-out path)`);

	// Boats and zeppelins: TaxiPath rows that are not between two flight points but whose
	// TaxiPathNode list has stops (flag TAXI_NODE_STOP, a pause at a dock). A scripted quest
	// flight has none; a flight between two flight points is kept above. See TRANSPORT_* below.
	const nodeRowByID = {};
	for (const n of taxiNodeRows) nodeRowByID[n.ID] = n;
	const allNodesByPath = {};
	for (const n of taxiPathNodeRows)
		(allNodesByPath[n.PathID] = allNodesByPath[n.PathID] || []).push(n);

	const transports = [];
	for (const p of taxiPathRows) {
		const fromRow = nodeRowByID[p.FromTaxiNode], toRow = nodeRowByID[p.ToTaxiNode];
		if (fromRow && isRealFlightPoint(fromRow) && toRow && isRealFlightPoint(toRow)) continue;
		if (isSkipped(skipTransportPaths, opts.flavor, p.ID)) continue;

		const pathNodes = allNodesByPath[p.ID];
		if (!pathNodes) continue;
		pathNodes.sort((a, b) => parseInt(a.NodeIndex, 10) - parseInt(b.NodeIndex, 10));

		const continentOf = (n) => {
			const dir = mapByID[n.ContinentID] && mapByID[n.ContinentID].Directory;
			return dir && continentNames.has(dir) ? dir : null;
		};

		// A boat or zeppelin waits at its docks; a scripted quest ship or vehicle stops for a few
		// seconds, or at several places (every route of the four flavors that is a real transport
		// waits 30 seconds or more at every stop, usually 60).
		const stopNodes = pathNodes.filter(n => parseInt(n.Flags, 10) & TAXI_NODE_STOP);
		if (stopNodes.some(n => (parseInt(n.Delay, 10) || 0) < TRANSPORT_MIN_STOP_DELAY)) continue;

		// The docks: the stops, one per place (a loop stops at the start again).
		const docks = [];
		for (const n of pathNodes) {
			if (!(parseInt(n.Flags, 10) & TAXI_NODE_STOP)) continue;
			const continent = continentOf(n);
			if (!continent) continue;
			const x = parseFloat(n.Loc_1), y = parseFloat(n.Loc_0);
			if (docks.some(d => d.continent === continent && Math.hypot(d.x - x, d.y - y) < TRANSPORT_DOCK_MERGE_YARDS)) continue;
			docks.push({ continent, x, y });
		}
		if (docks.length < 2) continue;

		// The route, cut where it changes continent (a continent not on our list ends a piece) and
		// where it jumps: from a teleport node the transport is moved to the next one at once (a
		// zeppelin leaves the sight at one place and comes back at another one, on one continent
		// or not), so the two are not joined.
		const segments = [];
		let current = null;
		for (const n of pathNodes) {
			const continent = continentOf(n);
			if (!continent) {
				current = null;
				continue;
			}
			if (!current || current.continent !== continent) {
				current = { continent, points: [] };
				segments.push(current);
			}
			current.points.push({ x: parseFloat(n.Loc_1), y: parseFloat(n.Loc_0) });
			if (parseInt(n.Flags, 10) & TAXI_NODE_TELEPORT) current = null;
		}
		// A path that goes round a loop on one continent repeats its first nodes at its end (the
		// nodes the spline of the server wraps round: the first 3 nodes of Moa'ki - Unu'pe are the
		// last 3 again, and the route is nodes 0 to 25 and then 0 again). Drawn as it stands the
		// start is on the line twice, slightly apart. The repeat is cut off and the loop closed at
		// the first node.
		if (segments.length === 1 && segments[0].points.length === pathNodes.length) {
			const points = segments[0].points;
			let repeated = 0;
			for (let k = 1; k <= Math.min(TRANSPORT_MAX_LOOP_REPEAT, points.length - 1); k++) {
				let same = true;
				for (let i = 0; i < k && same; i++) {
					const a = points[i], b = points[points.length - k + i];
					same = Math.hypot(a.x - b.x, a.y - b.y) <= TRANSPORT_LOOP_REPEAT_YARDS;
				}
				if (same) repeated = k;
			}
			if (repeated > 0) {
				points.splice(points.length - repeated, repeated);
				points.push({ x: points[0].x, y: points[0].y });
			}
		}

		// a piece of one point (what a jump leaves) is no line
		for (let i = segments.length - 1; i >= 0; i--)
			if (segments[i].points.length < 2) segments.splice(i, 1);

		// A boat is on the water (height 0), a zeppelin or the like in the air.
		const heights = pathNodes.map(n => parseFloat(n.Loc_2) || 0);
		const kind = heights.reduce((a, b) => a + b, 0) / heights.length < TRANSPORT_AIR_MIN_HEIGHT ? 'boat' : 'zeppelin';

		transports.push({ id: p.ID, kind, docks, segments });
	}

	console.error(`${transports.length} transport routes (boats/zeppelins): ${transports.map(t => t.id).join(', ')}`);

	let fullOutput = "-- GENERATED FILE -- do not hand-edit, regenerate with scripts/gen_poi_flightmasters.js\n"
		+ "-- and replace this file wholesale. See scripts/README.md for details.\n"
		+ "--\n"
		+ "-- Flight master markers, derived from TaxiNodes.db2. Faction is baked in\n"
		+ "-- (\"Alliance\"/\"Horde\"/\"Neutral\") since flight masters have no live-\n"
		+ "-- resolvable API of their own to re-derive it from at render time. name is\n"
		+ "-- keyed by client locale (enUS/deDE/esES/esMX/frFR/itIT/koKR/ptBR/ruRU/\n"
		+ "-- zhCN/zhTW) for the same reason -- unlike Landmarks/Capitals/Dungeons\n"
		+ "-- (see architecture.md's live-name-resolution section), a flight master has\n"
		+ "-- no AreaID/MapID of its own to resolve a live name from, so every locale's\n"
		+ "-- name has to be baked in here instead; TaxiRoutes.lua picks the current\n"
		+ "-- client's own locale at load time, falling back to enUS if that locale is\n"
		+ "-- missing (e.g. enGB/ptPT clients, which aren't fetched separately -- see\n"
		+ "-- LOCALE_ALIASES there).\n\n"
		+ "Twm_flightmasters = {\n";

	for (const contName of Object.keys(byContinent).sort()) {
		const list = byContinent[contName].slice().sort((a, b) => a.names.enUS.localeCompare(b.names.enUS));
		fullOutput += `    ["${contName}"] = {\n`;
		for (const e of list) {
			fullOutput += `        {\n`;
			fullOutput += `            id = ${e.id},\n`;
			fullOutput += `            faction = "${e.faction}",\n`;
			fullOutput += `            name = {\n`;
			for (const locale of LOCALES) {
				if (!e.names[locale]) continue;
				const name = e.names[locale].replace(/\\/g, '\\\\').replace(/"/g, '\\"');
				fullOutput += `                ${locale} = "${name}",\n`;
			}
			fullOutput += `            },\n`;
			fullOutput += `            x = ${e.x.toFixed(2)},\n`;
			fullOutput += `            y = ${e.y.toFixed(2)},\n`;
			fullOutput += `        },\n`;
		}
		fullOutput += '    },\n';
	}
	fullOutput += '}\n\n';

	fullOutput += "-- Raw TaxiPath.db2 rows -- {ID, FromTaxiNode, ToTaxiNode} -- deliberately\n"
		+ "-- undeduped and not grouped by continent (see this file's header);\n"
		+ "-- TaxiRoutes.lua builds the actual per-node/per-continent lookup tables\n"
		+ "-- from this at load time.\n\n"
		+ "Twm_taxipaths = {\n";
	for (const e of paths) {
		fullOutput += `    {${e.id}, ${e.from}, ${e.to}},\n`;
	}
	fullOutput += '}\n\n';

	fullOutput += "-- TaxiPathNode.db2's real spline points per TaxiPath.ID, ordered by\n"
		+ "-- NodeIndex -- {x, y} in Big coords, same convention as everything else in\n"
		+ "-- this file. Only used for the curved-route display (hold Shift -- see\n"
		+ "-- FlightPaths.lua); the straight-line default only needs each route's two\n"
		+ "-- endpoints, already in Twm_flightmasters above.\n\n"
		+ "Twm_taxipathnodes = {\n";
	for (const pid of Object.keys(nodesByPath).sort((a, b) => parseInt(a, 10) - parseInt(b, 10))) {
		fullOutput += `    [${pid}] = {\n`;
		for (const n of nodesByPath[pid]) {
			const x = parseFloat(n.Loc_1).toFixed(2), y = parseFloat(n.Loc_0).toFixed(2);
			fullOutput += `        {${x}, ${y}},\n`;
		}
		fullOutput += '    },\n';
	}
	fullOutput += '}\n\n';

	fullOutput += "-- Boats and zeppelins -- TaxiPath rows that are not between two flight points and\n"
		+ "-- have stops (see gen_poi_flightmasters.js). id = TaxiPath.ID, kind = \"boat\" or\n"
		+ "-- \"zeppelin\" (by height), docks = the stops (continent key, Big coordinates),\n"
		+ "-- segments = the route cut where it changes continent ({x, y} Big coordinates).\n"
		+ "-- TaxiRoutes.lua builds the lookup tables.\n\n"
		+ "Twm_transports = {\n";
	for (const t of transports) {
		fullOutput += `    {\n        id = ${t.id},\n        kind = "${t.kind}",\n`;
		fullOutput += '        docks = {\n';
		for (const d of t.docks)
			fullOutput += `            {continent = "${d.continent}", x = ${d.x.toFixed(2)}, y = ${d.y.toFixed(2)}},\n`;
		fullOutput += '        },\n        segments = {\n';
		for (const s of t.segments) {
			fullOutput += `            {continent = "${s.continent}", points = {\n`;
			for (const pt of s.points)
				fullOutput += `                {${pt.x.toFixed(2)}, ${pt.y.toFixed(2)}},\n`;
			fullOutput += '            }},\n';
		}
		fullOutput += '        },\n    },\n';
	}
	fullOutput += '}\n';

	fs.writeFileSync(opts.out, fullOutput);
	console.error(`Written: ${opts.out}`);
}

main();
