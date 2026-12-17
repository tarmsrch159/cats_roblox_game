#!/usr/bin/env node
/**
 * One-off cleanup of the mechanical Selene warnings:
 *   - Enum.Font.GothamSemibold -> Enum.Font.GothamMedium (deprecated)
 *   - UDim2.new(x, 0, y, 0)     -> UDim2.fromScale(x, y)
 *   - unused `dt` parameter in PetRenderController
 *
 * Safe to re-run; it is idempotent.
 */

import { readFileSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const rootDir = resolve(dirname(fileURLToPath(import.meta.url)), "..");

const FILES = [
	"src/client/Controllers/HUDController.luau",
	"src/client/Controllers/HatchAnimationController.luau",
	"src/client/Controllers/PetRenderController.luau",
	"src/server/Services/EggService.luau",
	"src/server/Services/FarmingService.luau",
	"src/shared/ProceduralModelBuilder.luau",
];

let changedFiles = 0;

for (const relativePath of FILES) {
	const filePath = join(rootDir, relativePath);
	let source = readFileSync(filePath, "utf8");
	const before = source;

	source = source.replaceAll("Enum.Font.GothamSemibold", "Enum.Font.GothamMedium");
	source = source.replace(/UDim2\.new\(([-\d.]+), 0, ([-\d.]+), 0\)/g, "UDim2.fromScale($1, $2)");

	if (relativePath.endsWith("PetRenderController.luau")) {
		source = source.replace(
			"local function updateAllPets(dt: number)",
			"local function updateAllPets()",
		);
		source = source.replace(/updateAllPets\((?:dt|deltaTime)\)/g, "updateAllPets()");
	}

	if (source !== before) {
		writeFileSync(filePath, source, "utf8");
		changedFiles += 1;
		console.log(`updated ${relativePath}`);
	}
}

console.log(`\n${changedFiles} file(s) updated.`);
