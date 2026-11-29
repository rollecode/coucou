// Where the island sits in its window for each screen edge (src/core/position.ts).

import { test } from "node:test";
import assert from "node:assert/strict";
import { islandEdge, placeIsland, standsUp } from "../src/core/position.ts";

test("an unknown or missing position is the top", () => {
  assert.equal(islandEdge(undefined), "top");
  assert.equal(islandEdge("middle"), "top");
  assert.equal(islandEdge("right"), "right");
});

test("the island hugs its edge, in the middle, rounded away from it", () => {
  assert.deepEqual(placeIsland("top", 720, 320, 200, 32, 10), { x: 260, y: 0, radius: "0 0 10px 10px" });
  assert.deepEqual(placeIsland("bottom", 720, 320, 200, 32, 10), { x: 260, y: 288, radius: "10px 10px 0 0" });
  assert.deepEqual(placeIsland("left", 720, 320, 200, 32, 10), { x: 0, y: 144, radius: "0 10px 10px 0" });
  assert.deepEqual(placeIsland("right", 720, 320, 200, 32, 10), { x: 520, y: 144, radius: "10px 0 0 10px" });
});

test("folded to its own size, the island fills the window", () => {
  for (const edge of ["top", "bottom", "left", "right"]) {
    const p = placeIsland(edge, 200, 32, 200, 32, 10);
    assert.equal(p.x, 0, edge);
    assert.equal(p.y, 0, edge);
  }
});

test("on a side the folded island stands up, the open one stays a card", () => {
  assert.equal(standsUp("left", "compact"), true);
  assert.equal(standsUp("right", "hidden"), true);
  assert.equal(standsUp("right", "expanded"), false);
  assert.equal(standsUp("top", "compact"), false);
  assert.equal(standsUp("bottom", "hidden"), false);
});
