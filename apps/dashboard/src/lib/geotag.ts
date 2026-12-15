import { formatDateTime } from './datetime';

export interface GeotagSource {
  latitude?: number | null;
  longitude?: number | null;
  gps_accuracy_m?: number | null;
  captured_at_device?: string | null;
}

/**
 * Label geotag untuk ditempel di atas foto, atau null bila koordinat tidak ada.
 * Berkas asli tidak diubah agar hash bukti tetap valid.
 */
export function geotagLabel(item: GeotagSource): string | null {
  if (item.latitude == null || item.longitude == null) return null;
  const accuracy = item.gps_accuracy_m != null ? ` ±${item.gps_accuracy_m}m` : '';
  const stamp = item.captured_at_device ? ` · ${formatDateTime(item.captured_at_device)}` : '';
  return `${item.latitude}, ${item.longitude}${accuracy}${stamp}`;
}
