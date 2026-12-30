import type { View } from './tyre3d'
/** Kept apart from the 3D engine so the first screen does not download it. */
export const VIEWS: Record<'hero' | 'tread' | 'side' | 'back', View> = { hero: { yaw: -.62, tilt: .1, zoom: 1 }, tread: { yaw: -.12, tilt: .3, zoom: 1.12 }, side: { yaw: -Math.PI / 2, tilt: 0, zoom: 1.02 }, back: { yaw: .62, tilt: .1, zoom: 1 } }
