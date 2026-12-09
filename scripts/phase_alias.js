// Which areas of a terrain swap map are the same places as areas of the map it swaps (terrain phasing).
//
// A phase has AreaIDs of its own for what it changes: Northrend's 3.0 phase (map 2565) has "Sindragosa's Fall" as 14474
// where Northrend has 4533, its "Icecrown" is 14141 under the zone 210 of the same name. They are the same places, split by the
// tiles the swap covers (the area goes on outside them with its own ID), so the swapped map would have two of them. The rule:
// an area of the swap map that the base map does not have, and a base area with the same name in a zone of the same name, are
// one: alias[swap AreaID] = base AreaID (the lowest, where several have the name). What the swap has and the base does not
// (New Avalon) is not aliased; what the base has and the swap does not (the Argent Tournament Grounds) is gone; a place the
// phase renamed is two (the base's outside the swap's tiles, the phase's inside them).
//
// Used by gen_area_grid.js (written to the phase file as Twm_areaphase, which AreaMap.lua reads) and gen_poi_areas.js (the
// centre of an aliased area is worked out over both).

const fs = require('fs');
const path = require('path');

const ID_MCNK = (77 << 24) | (67 << 16) | (78 << 8) | 75; // 'MCNK' as the file stores it, read little-endian
const AREAID_OFFSET = 0x34;

// The set of AreaIDs (numbers) that the root ADTs of a map directory have a square of.
function areasOfAdtDir(dir) {
	const set = new Set();
	if (!fs.existsSync(dir)) return set;
	const re = /(?:^|_)(\d+)_(\d+)\.adt$/i;
	for (const f of fs.readdirSync(dir)) {
		if (!re.test(f)) continue;
		const buf = fs.readFileSync(path.join(dir, f));
		let offset = 0;
		while (offset + 8 <= buf.length) {
			const magic = buf.readUInt32LE(offset);
			const size = buf.readUInt32LE(offset + 4);
			const dataStart = offset + 8;
			if (magic === ID_MCNK && dataStart + AREAID_OFFSET + 4 <= buf.length) {
				const areaID = buf.readUInt32LE(dataStart + AREAID_OFFSET);
				if (areaID) set.add(areaID);
			}
			offset = dataStart + size;
		}
	}
	return set;
}

// {swap AreaID: base AreaID}. parentOf/nameOf: AreaTable by ID (strings or numbers as keys).
function buildAliases({ parentOf, nameOf, baseAreas, swapAreas }) {
	const rootOf = (id) => {
		let cur = id;
		for (let guard = 0; guard < 10 && parentOf[cur]; guard++) cur = parentOf[cur];
		return cur;
	};
	const keyOf = (id) => `${nameOf[id]}|${nameOf[rootOf(id)]}`;

	const byKey = {};
	for (const id of baseAreas) {
		if (!nameOf[id]) continue;
		(byKey[keyOf(id)] = byKey[keyOf(id)] || []).push(id);
	}

	const alias = {};
	for (const id of swapAreas) {
		if (baseAreas.has(id) || !nameOf[id]) continue;
		const same = byKey[keyOf(id)];
		if (same && same.length) alias[id] = Math.min(...same);
	}
	return alias;
}

module.exports = { areasOfAdtDir, buildAliases };
