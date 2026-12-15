export type MapCamera = {
  yaw: number;
  pitch: number;
  zoom: number;
  panX: number;
  panY: number;
  is3D: boolean;
};

export type ProjectedPoint = { x: number; y: number; depth: number };

export const CAMERA_3D: MapCamera = {
  yaw: 0.32,
  pitch: 0.74,
  zoom: 1,
  panX: 0,
  panY: 0,
  is3D: true,
};

export const CAMERA_2D: MapCamera = {
  yaw: 0,
  pitch: 1.54,
  zoom: 1,
  panX: 0,
  panY: 0,
  is3D: false,
};

export const MIN_ZOOM = 0.35;
export const MAX_ZOOM = 2.4;
export const MIN_PITCH = 0.35;
export const MAX_PITCH = 1.54;

export function projectPoint(
  x: number,
  y: number,
  z: number,
  camera: MapCamera,
  width: number,
  height: number,
): ProjectedPoint {
  const cos = Math.cos(camera.yaw);
  const sin = Math.sin(camera.yaw);
  const rx = x * cos - y * sin;
  const ry = x * sin + y * cos;
  return {
    x: width / 2 + camera.panX + rx * camera.zoom,
    y:
      height / 2 +
      camera.panY +
      (ry * Math.sin(camera.pitch) - z * Math.cos(camera.pitch)) *
        camera.zoom,
    depth: rx * Math.sin(camera.pitch) + ry,
  };
}

/** One-finger / held-mouse drag: rotate yaw horizontally, pitch vertically. */
export function rotateCamera(
  camera: MapCamera,
  dx: number,
  dy: number,
  width: number,
  height: number,
): MapCamera {
  return clampCamera(
    {
      ...camera,
      yaw: camera.yaw + dx * 0.008,
      pitch: camera.pitch + dy * 0.006,
    },
    width,
    height,
  );
}

/** Shift-drag or middle/right drag: move the map without rotating it. */
export function panCamera(
  camera: MapCamera,
  dx: number,
  dy: number,
  width: number,
  height: number,
): MapCamera {
  return clampCamera(
    { ...camera, panX: camera.panX + dx, panY: camera.panY + dy },
    width,
    height,
  );
}

/** Kamera yang menempatkan titik rencana (x, y, z) di tengah layar. */
export function focusCamera(
  camera: MapCamera,
  x: number,
  y: number,
  z: number,
  width: number,
  height: number,
  minZoom = MIN_ZOOM,
): MapCamera {
  const zoom = Math.max(camera.zoom, 1.2);
  const cos = Math.cos(camera.yaw);
  const sin = Math.sin(camera.yaw);
  const rx = x * cos - y * sin;
  const ry = x * sin + y * cos;
  return clampCamera(
    {
      ...camera,
      zoom,
      panX: -rx * zoom,
      panY: -(ry * Math.sin(camera.pitch) - z * Math.cos(camera.pitch)) * zoom,
    },
    width,
    height,
    minZoom,
  );
}

export function clampCamera(
  camera: MapCamera,
  width: number,
  height: number,
  minZoom = MIN_ZOOM,
): MapCamera {
  const twoPi = Math.PI * 2;
  let yaw = camera.yaw % twoPi;
  if (yaw > Math.PI) yaw -= twoPi;
  if (yaw < -Math.PI) yaw += twoPi;

  return {
    ...camera,
    yaw,
    pitch: Math.min(MAX_PITCH, Math.max(MIN_PITCH, camera.pitch)),
    zoom: Math.min(MAX_ZOOM, Math.max(minZoom, camera.zoom)),
    panX: Math.min(width / 2, Math.max(-width / 2, camera.panX)),
    panY: Math.min(height / 2, Math.max(-height / 2, camera.panY)),
  };
}
