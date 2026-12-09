// Research tool: the world map art variants of the UI maps that have a phase (UiMapXMapArt rows with PhaseID != 0), as PNGs,
// with the explored regions laid over the base art (an unexplored map is mostly fog, and means little to look at).
//
//   node export_worldmap_art.js --work-dir <dir> --flavor <product> --client-dir <wow-install-path> --out <dir> [--maps 179,174,...]
//
// The chain (DB2 tables, wago.tools): UiMap -> UiMapXMapArt (UiMapID, PhaseID, UiMapArtID) -> UiMapArtTile (the 256 x 256 tiles of the
// painted map: RowIndex, ColIndex, FileDataID; the canvas is UiMapArtStyleLayer's LayerWidth x LayerHeight) and WorldMapOverlay (the
// explored regions of that art: TextureWidth/Height, OffsetX/Y on the canvas, the tiles in WorldMapOverlayTile). One PNG per
// (UI map, art): <UiMapID>_<name>_art<UiMapArtID>_phase<PhaseIDs>.png. A summary of what each art is used for is printed.
//
// Needs <work-dir>/<flavor>/{UiMap,UiMapXMapArt,UiMapArt,UiMapArtTile,UiMapArtStyleLayer,WorldMapOverlay,WorldMapOverlayTile}.csv
// (ensureDb2Csv) and the BLPs, which it extracts by FileDataID (CASCConsole, from the install or the CDN).

const fs = require('fs');
const path = require('path');
const readline = require('readline');
const { PNG } = require('pngjs');
const { Blp, BLP_IMAGE_FORMAT } = require('@wowserhq/format');
const { parseCsvFile, findCsv } = require('./csv');
const { flavorDir, listfilePath, ensureDb2Csv, ensureExtractedFileDataIds, envOr } = require('./extract');

function parseArgs(argv) {
	const o = {};
	for (let i = 2; i < argv.length; i++) if (argv[i].startsWith('--')) o[argv[i].slice(2)] = argv[++i];
	return o;
}

async function loadListfile(file, wanted) {
	const paths = new Map();
	const rl = readline.createInterface({ input: fs.createReadStream(file) });
	for await (const line of rl) {
		const i = line.indexOf(';');
		if (i < 0) continue;
		const id = Number(line.slice(0, i));
		if (wanted.has(id)) paths.set(id, line.slice(i + 1).trim());
	}
	return paths;
}

// A BLP as {width, height, data (RGBA bytes)}.
function readBlp(file) {
	const blp = new Blp();
	blp.load(fs.readFileSync(file));
	const img = blp.getImage(0, BLP_IMAGE_FORMAT.IMAGE_ABGR8888);
	return { width: blp.width, height: blp.height, data: img.data };
}

// Draws `src` on `canvas` at (x, y), alpha-blended, clipped to the canvas and to (clipW, clipH) of the source.
function blit(canvas, src, x, y, clipW, clipH) {
	const w = Math.min(src.width, clipW === undefined ? src.width : clipW);
	const h = Math.min(src.height, clipH === undefined ? src.height : clipH);
	for (let sy = 0; sy < h; sy++) {
		const dy = y + sy;
		if (dy < 0 || dy >= canvas.height) continue;
		for (let sx = 0; sx < w; sx++) {
			const dx = x + sx;
			if (dx < 0 || dx >= canvas.width) continue;
			const si = (sy * src.width + sx) * 4, di = (dy * canvas.width + dx) * 4;
			const a = src.data[si + 3] / 255;
			for (let c = 0; c < 3; c++) canvas.data[di + c] = Math.round(src.data[si + c] * a + canvas.data[di + c] * (1 - a));
			canvas.data[di + 3] = 255;
		}
	}
}

(async () => {
	const opts = parseArgs(process.argv);
	const workDir = envOr(opts['work-dir'], 'WORK_DIR');
	const flavor = envOr(opts.flavor, 'FLAVOR');
	const clientDir = envOr(opts['client-dir'], 'CLIENT_DIR');
	const outDir = opts.out;
	if (!workDir || !flavor || !outDir) {
		console.error('usage: node export_worldmap_art.js --work-dir <dir> --flavor <product> --client-dir <path> --out <dir> [--maps <UiMapID,...>]');
		process.exit(1);
	}
	const dir = flavorDir(workDir, flavor);
	for (const table of ['UiMap', 'UiMapXMapArt', 'UiMapArt', 'UiMapArtTile', 'UiMapArtStyleLayer', 'WorldMapOverlay', 'WorldMapOverlayTile']) {
		ensureDb2Csv({ workDir, flavor, table, proxy: envOr(opts.proxy, 'PROXY') });
	}
	const read = (t) => parseCsvFile(findCsv(dir, t + '.'));
	const uiName = {};
	for (const r of read('UiMap')) uiName[r.ID] = r.Name_lang;
	const xart = read('UiMapXMapArt');
	const tiles = read('UiMapArtTile');
	const overlays = read('WorldMapOverlay');
	const overlayTiles = read('WorldMapOverlayTile');
	const layer = read('UiMapArtStyleLayer').find(r => r.LayerIndex === '0') || { LayerWidth: '1002', LayerHeight: '668' };
	const canvasW = parseInt(layer.LayerWidth, 10), canvasH = parseInt(layer.LayerHeight, 10);

	// the UI maps that have a phase variant (or the ones asked for), and for each its arts with the phases that choose them
	const wantedMaps = opts.maps ? new Set(opts.maps.split(',')) : null;
	const phasedMaps = new Set(xart.filter(r => r.PhaseID !== '0').map(r => r.UiMapID));
	const jobs = []; // {uiMapID, artID, phases:[...]}
	for (const uiMapID of phasedMaps) {
		if (wantedMaps && !wantedMaps.has(uiMapID)) continue;
		const byArt = new Map();
		for (const r of xart.filter(x => x.UiMapID === uiMapID)) {
			if (!byArt.has(r.UiMapArtID)) byArt.set(r.UiMapArtID, []);
			byArt.get(r.UiMapArtID).push(r.PhaseID);
		}
		for (const [artID, phases] of byArt) jobs.push({ uiMapID, artID, phases });
	}

	// every FileDataID the jobs need
	const ids = new Set();
	const tilesOf = {}, overlaysOf = {};
	for (const job of jobs) {
		tilesOf[job.artID] = tilesOf[job.artID] || tiles.filter(t => t.UiMapArtID === job.artID && t.LayerIndex === '0');
		overlaysOf[job.artID] = overlaysOf[job.artID] || overlays.filter(o => o.UiMapArtID === job.artID);
		for (const t of tilesOf[job.artID]) ids.add(Number(t.FileDataID));
		for (const o of overlaysOf[job.artID]) {
			for (const t of overlayTiles.filter(x => x.WorldMapOverlayID === o.ID)) ids.add(Number(t.FileDataID));
		}
	}
	ids.delete(0);
	const paths = await loadListfile(listfilePath(workDir), ids);
	const rel = (id) => paths.get(id) || `unknown/FILEDATA_${id}`;
	console.error(`${jobs.length} art variant(s) of ${new Set(jobs.map(j => j.uiMapID)).size} UI map(s); ${ids.size} BLP file(s) needed`);
	ensureExtractedFileDataIds({ workDir, flavor, clientDir, clientLocale: 'enUS', files: [...ids].map(id => ({ id, rel: rel(id) })) });

	const cache = new Map();
	const blp = (id) => {
		if (!cache.has(id)) {
			const file = path.join(dir, rel(id));
			cache.set(id, fs.existsSync(file) ? readBlp(file) : null);
		}
		return cache.get(id);
	};

	fs.mkdirSync(outDir, { recursive: true });
	let missing = 0;
	for (const job of jobs) {
		const png = new PNG({ width: canvasW, height: canvasH });
		png.data.fill(0);
		for (const t of tilesOf[job.artID]) {
			const img = blp(Number(t.FileDataID));
			if (img) blit(png, img, parseInt(t.ColIndex, 10) * 256, parseInt(t.RowIndex, 10) * 256); else missing++;
		}
		for (const o of overlaysOf[job.artID]) {
			const ox = parseInt(o.OffsetX, 10), oy = parseInt(o.OffsetY, 10);
			const tw = parseInt(o.TextureWidth, 10), th = parseInt(o.TextureHeight, 10);
			for (const t of overlayTiles.filter(x => x.WorldMapOverlayID === o.ID)) {
				const img = blp(Number(t.FileDataID));
				if (!img) { missing++; continue; }
				const col = parseInt(t.ColIndex, 10), row = parseInt(t.RowIndex, 10);
				blit(png, img, ox + col * 256, oy + row * 256, tw - col * 256, th - row * 256);
			}
		}
		const name = (uiName[job.uiMapID] || 'map').replace(/[^A-Za-z0-9]+/g, '');
		const file = path.join(outDir, `${job.uiMapID}_${name}_art${job.artID}_phase${job.phases.join('-')}.png`);
		fs.writeFileSync(file, PNG.sync.write(png));
		console.error(`  ${path.basename(file)}   (${tilesOf[job.artID].length} tiles, ${overlaysOf[job.artID].length} explored regions)`);
	}
	if (missing) console.error(`${missing} tile(s) had no extracted BLP`);
})().catch(e => { console.error(e); process.exit(1); });
