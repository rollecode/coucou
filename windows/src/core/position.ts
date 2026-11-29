// Settings → General → Position: the screen edge the island lives on, in its
// middle (Rust pins the window there, island::Edge). The island sits against
// that edge of its window, opens away from it, and rounds only the corners
// that face the screen.

export type IslandEdge = "top" | "bottom" | "left" | "right";

const EDGES: readonly IslandEdge[] = ["top", "bottom", "left", "right"];

/** Anything unknown is the top, where the island always was. */
export function islandEdge(value: unknown): IslandEdge {
  return EDGES.includes(value as IslandEdge) ? (value as IslandEdge) : "top";
}

/**
 * On the left or right edge the folded and closed island stand up: their width
 * and height swap, Mochi goes to the top and their text runs down the island.
 * The open island stays a card.
 */
export function standsUp(edge: IslandEdge, mode: "hidden" | "compact" | "expanded"): boolean {
  return (edge === "left" || edge === "right") && mode !== "expanded";
}

export interface PlacedIsland {
  x: number;
  y: number;
  /** CSS border-radius: top-left, top-right, bottom-right, bottom-left. */
  radius: string;
}

/** The island of `w` × `h` with corners of `r`, in a window of `viewW` × `viewH`. */
export function placeIsland(
  edge: IslandEdge,
  viewW: number,
  viewH: number,
  w: number,
  h: number,
  r: number,
): PlacedIsland {
  const midX = (viewW - w) / 2;
  const midY = (viewH - h) / 2;
  switch (edge) {
    case "bottom": return { x: midX, y: viewH - h, radius: `${r}px ${r}px 0 0` };
    case "left": return { x: 0, y: midY, radius: `0 ${r}px ${r}px 0` };
    case "right": return { x: viewW - w, y: midY, radius: `${r}px 0 0 ${r}px` };
    case "top": return { x: midX, y: 0, radius: `0 0 ${r}px ${r}px` };
  }
}
