#!/usr/bin/env node
// Merges Helm-declared settings into Seerr's settings.json at pod start.
//
// usage: merge-settings.js <settings.json> <defaults.json> <overrides.json> <secrets.json>
//
// - The live settings.json is the merge base; the chart defaults are used only
//   when it does not exist yet (brand new volume).
// - Objects merge key by key, so only keys declared in overrides change.
// - Arrays in overrides replace the live array, except the paths in
//   ARRAY_MERGE_KEYS, whose elements are matched on a key and merged.
// - secrets.json lists {path, env}: each value is read from that env var and
//   set at `path` in the overrides before merging. A missing or empty value
//   is fatal, so the pod never starts with a blank credential.
// - settings.json is replaced atomically (temp file, fsync, rename), so a
//   crash mid-write cannot leave it truncated.

const fs = require("node:fs");
const path = require("node:path");

const ARRAY_MERGE_KEYS = {
	"oidc.providers": "slug",
};

function isPlainObject(value) {
	return typeof value === "object" && value !== null && !Array.isArray(value);
}

function mergeArrayByKey(base, overrides, key, at) {
	const result = Array.isArray(base) ? base.slice() : [];
	for (const item of overrides) {
		if (!isPlainObject(item) || item[key] === undefined) {
			throw new Error(`every ${at} entry needs a "${key}"`);
		}
		const index = result.findIndex(
			(existing) => isPlainObject(existing) && existing[key] === item[key],
		);
		if (index === -1) {
			result.push(item);
		} else {
			result[index] = deepMerge(result[index], item, at);
		}
	}
	return result;
}

function deepMerge(base, overrides, at = "") {
	if (!isPlainObject(overrides)) {
		return overrides;
	}
	const result = isPlainObject(base) ? { ...base } : {};
	for (const [key, value] of Object.entries(overrides)) {
		const childPath = at ? `${at}.${key}` : key;
		if (Array.isArray(value) && ARRAY_MERGE_KEYS[childPath]) {
			result[key] = mergeArrayByKey(
				result[key],
				value,
				ARRAY_MERGE_KEYS[childPath],
				childPath,
			);
		} else if (isPlainObject(value) && isPlainObject(result[key])) {
			result[key] = deepMerge(result[key], value, childPath);
		} else {
			result[key] = value;
		}
	}
	return result;
}

// Parses "a.b[slug=x].c" / "a[0].b" into [{key, select}] segments.
function parsePath(spec) {
	return spec.split(".").map((part) => {
		const match = /^([^[\]]+)(?:\[([^\]=]+)(?:=([^\]]*))?\])?$/.exec(part);
		if (!match) {
			throw new Error(`invalid settings path "${spec}"`);
		}
		const [, key, selector, value] = match;
		if (selector === undefined) {
			return { key };
		}
		if (value === undefined) {
			if (!/^\d+$/.test(selector)) {
				throw new Error(`invalid array index in "${spec}"`);
			}
			return { key, index: Number(selector) };
		}
		return { key, match: { field: selector, value } };
	});
}

function setPath(root, spec, value) {
	const segments = parsePath(spec);
	let node = root;
	segments.forEach((segment, i) => {
		const last = i === segments.length - 1;
		const isArraySegment = "index" in segment || "match" in segment;
		if (!isArraySegment) {
			if (last) {
				node[segment.key] = value;
				return;
			}
			if (!isPlainObject(node[segment.key])) {
				node[segment.key] = {};
			}
			node = node[segment.key];
			return;
		}
		if (!Array.isArray(node[segment.key])) {
			node[segment.key] = [];
		}
		const array = node[segment.key];
		let index;
		if ("index" in segment) {
			index = segment.index;
			if (index > array.length) {
				throw new Error(`index out of range in "${spec}"`);
			}
			if (index === array.length) {
				array.push({});
			}
		} else {
			const { field, value: wanted } = segment.match;
			index = array.findIndex(
				(item) => isPlainObject(item) && String(item[field]) === wanted,
			);
			if (index === -1) {
				array.push({ [field]: wanted });
				index = array.length - 1;
			}
		}
		if (last) {
			array[index] = value;
		} else {
			if (!isPlainObject(array[index])) {
				array[index] = {};
			}
			node = array[index];
		}
	});
}

function readJson(file) {
	return JSON.parse(fs.readFileSync(file, "utf8"));
}

function writeAtomic(file, contents) {
	const dir = path.dirname(file);
	const tmp = path.join(dir, `.${path.basename(file)}.tmp`);
	const fd = fs.openSync(tmp, "w", 0o644);
	try {
		fs.writeSync(fd, contents);
		fs.fsyncSync(fd);
	} finally {
		fs.closeSync(fd);
	}
	fs.renameSync(tmp, file);
	// Persist the rename itself.
	const dirFd = fs.openSync(dir, "r");
	try {
		fs.fsyncSync(dirFd);
	} finally {
		fs.closeSync(dirFd);
	}
}

function main(argv, env) {
	const [settingsPath, defaultsPath, overridesPath, secretsPath] = argv;
	if (!settingsPath || !defaultsPath || !overridesPath || !secretsPath) {
		throw new Error(
			"usage: merge-settings.js <settings.json> <defaults.json> <overrides.json> <secrets.json>",
		);
	}

	const overrides = readJson(overridesPath);
	for (const { path: spec, env: name } of readJson(secretsPath)) {
		const value = env[name];
		if (value === undefined || value === "") {
			throw new Error(`secret for "${spec}" (${name}) is missing or empty`);
		}
		setPath(overrides, spec, value);
	}

	const live =
		fs.existsSync(settingsPath) && fs.statSync(settingsPath).size > 0;
	const base = readJson(live ? settingsPath : defaultsPath);
	const merged = deepMerge(base, overrides);
	writeAtomic(settingsPath, `${JSON.stringify(merged, null, 1)}\n`);
}

if (require.main === module) {
	try {
		main(process.argv.slice(2), process.env);
	} catch (error) {
		console.error(`Failed to merge Seerr settings: ${error.message}`);
		process.exit(1);
	}
}

module.exports = { deepMerge, setPath, parsePath, main };
