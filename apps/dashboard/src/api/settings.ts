import { api } from './client';

export type DeviceBindingPolicy = 'strict' | 'replace' | 'multi';

export type PresenceGeofence = {
  enabled: boolean;
  latitude: number;
  longitude: number;
  radius_m: number;
};

export type AppSettings = {
  device_binding_policy: DeviceBindingPolicy;
  building_name_overrides: Record<string, string>;
  presence_geofence: PresenceGeofence;
};

export async function getSettings(): Promise<AppSettings> {
  const { data } = await api.get('/admin/settings');
  return data.data;
}

export async function updateBuildingNameOverrides(
  overrides: Record<string, string>,
): Promise<Record<string, string>> {
  const { data } = await api.put('/admin/settings/building-name-overrides', {
    overrides,
  });
  return data.data.building_name_overrides;
}

export async function updateDeviceBindingPolicy(
  value: DeviceBindingPolicy,
): Promise<DeviceBindingPolicy> {
  const { data } = await api.put('/admin/settings/device-binding-policy', { value });
  return data.data.device_binding_policy;
}

export async function updatePresenceGeofence(
  config: PresenceGeofence,
): Promise<PresenceGeofence> {
  const { data } = await api.put('/admin/settings/presence-geofence', config);
  return data.data.presence_geofence;
}
