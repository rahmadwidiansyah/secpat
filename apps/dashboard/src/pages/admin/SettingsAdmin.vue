<script setup lang="ts">
import { onMounted, ref } from 'vue';
import { Building2, Save, ShieldCheck, ShieldOff, Smartphone } from '@lucide/vue';
import PageTopbar from '../../components/layout/PageTopbar.vue';
import LoadingState from '../../components/state/LoadingState.vue';
import ErrorState from '../../components/state/ErrorState.vue';
import {
  getSettings,
  updateBuildingNameOverrides,
  updateDeviceBindingPolicy,
  type DeviceBindingPolicy,
} from '../../api/settings';
import { TVRI_BUILDINGS } from '../../features/map/siteLayout';

type Option = {
  value: DeviceBindingPolicy;
  title: string;
  description: string;
};

const options: Option[] = [
  {
    value: 'strict',
    title: 'Ketat',
    description:
      'Hanya satu perangkat aktif. Perangkat baru ditolak sampai yang lama dicabut admin.',
  },
  {
    value: 'replace',
    title: 'Ganti perangkat',
    description:
      'Perangkat baru otomatis mencabut perangkat lama. Disarankan.',
  },
  {
    value: 'multi',
    title: 'Multi-perangkat',
    description: 'Beberapa perangkat boleh aktif bersamaan.',
  },
];

const current = ref<DeviceBindingPolicy>('replace');
const buildingNames = ref<Record<string, string>>({});
const savedBuildingNames = ref<Record<string, string>>({});
const savingBuildings = ref(false);
const buildingsMessage = ref<string | null>(null);
const buildingsMessageError = ref(false);
const draft = ref<DeviceBindingPolicy>('replace');
const loading = ref(true);
const saving = ref(false);
const error = ref<string | null>(null);
const message = ref<string | null>(null);
const messageError = ref(false);

async function load() {
  loading.value = true;
  error.value = null;
  try {
    const settings = await getSettings();
    current.value = settings.device_binding_policy;
    draft.value = settings.device_binding_policy;
    savedBuildingNames.value = settings.building_name_overrides ?? {};
    buildingNames.value = {
      ...Object.fromEntries(TVRI_BUILDINGS.map((b) => [b.id, ''])),
      ...savedBuildingNames.value,
    };
  } catch {
    error.value = 'Tidak bisa memuat pengaturan perangkat.';
  } finally {
    loading.value = false;
  }
}

onMounted(load);

async function saveBuildings() {
  savingBuildings.value = true;
  buildingsMessage.value = null;
  buildingsMessageError.value = false;
  try {
    const overrides: Record<string, string> = {};
    for (const [id, name] of Object.entries(buildingNames.value)) {
      if (name.trim() !== '') overrides[id] = name.trim();
    }
    savedBuildingNames.value = await updateBuildingNameOverrides(overrides);
    buildingNames.value = {
      ...Object.fromEntries(TVRI_BUILDINGS.map((b) => [b.id, ''])),
      ...savedBuildingNames.value,
    };
    buildingsMessage.value = 'Nama bangunan disimpan.';
  } catch (cause: any) {
    buildingsMessage.value =
      cause?.response?.data?.message ?? 'Gagal menyimpan nama bangunan.';
    buildingsMessageError.value = true;
  } finally {
    savingBuildings.value = false;
  }
}

async function save() {
  if (draft.value === current.value) return;
  if (
    draft.value === 'strict' &&
    !window.confirm(
      'Mode ketat akan menolak login dari perangkat baru sampai admin mencabut perangkat lama. Lanjutkan?',
    )
  ) {
    return;
  }

  saving.value = true;
  message.value = null;
  messageError.value = false;
  try {
    current.value = await updateDeviceBindingPolicy(draft.value);
    draft.value = current.value;
    message.value = 'Kebijakan perangkat disimpan.';
  } catch (cause: any) {
    message.value =
      cause?.response?.data?.message ?? 'Gagal menyimpan kebijakan perangkat.';
    messageError.value = true;
    draft.value = current.value;
  } finally {
    saving.value = false;
  }
}
</script>

<template>
  <main>
    <PageTopbar
      title="Pengaturan"
      subtitle="Kebijakan global aplikasi dan perangkat mobile"
    />

    <LoadingState v-if="loading" />
    <ErrorState v-else-if="error" :message="error" @retry="load" />

    <form v-else class="settings-form" @submit.prevent="save">
      <p
        v-if="message"
        role="status"
        :class="['notice', messageError ? 'error' : 'success']"
      >
        {{ message }}
      </p>

      <fieldset class="card">
        <legend>
          <Smartphone class="icon-sm" aria-hidden="true" />
          Pembatasan perangkat saat login satpam
        </legend>

        <label
          v-for="option in options"
          :key="option.value"
          class="policy-option"
          :class="{ selected: draft === option.value }"
        >
          <input
            v-model="draft"
            type="radio"
            name="device_binding_policy"
            :value="option.value"
          />
          <span class="policy-body">
            <span class="policy-title">
              <ShieldCheck
                v-if="option.value !== 'multi'"
                class="icon-xs"
                aria-hidden="true"
              />
              <ShieldOff v-else class="icon-xs" aria-hidden="true" />
              {{ option.title }}
            </span>
            <span class="policy-desc">{{ option.description }}</span>
          </span>
          <span v-if="current === option.value" class="badge">Aktif</span>
        </label>
      </fieldset>

      <button type="submit" class="primary" :disabled="saving || draft === current">
        <Save class="icon-xs" aria-hidden="true" />
        {{ saving ? 'Menyimpan…' : 'Simpan kebijakan' }}
      </button>
    </form>

    <form class="settings-form building-form" @submit.prevent="saveBuildings">
      <p
        v-if="buildingsMessage"
        role="status"
        :class="['notice', buildingsMessageError ? 'error' : 'success']"
      >
        {{ buildingsMessage }}
      </p>

      <fieldset class="card">
        <legend>
          <Building2 class="icon-sm" aria-hidden="true" />
          Nama bangunan di peta
        </legend>
        <p class="hint">
          Kosongkan untuk memakai nama dari desain. Perubahan langsung dipakai
          halaman Peta.
        </p>
        <label v-for="building in TVRI_BUILDINGS" :key="building.id" class="rename-row">
          <span class="rename-id">{{ building.id }}</span>
          <input
            v-model="buildingNames[building.id]"
            type="text"
            maxlength="120"
            :placeholder="building.name"
          />
        </label>
      </fieldset>

      <button type="submit" class="primary" :disabled="savingBuildings">
        <Save class="icon-xs" aria-hidden="true" />
        {{ savingBuildings ? 'Menyimpan…' : 'Simpan nama bangunan' }}
      </button>
    </form>
  </main>
</template>

<style scoped>
.settings-form {
  display: grid;
  gap: 14px;
  max-width: 720px;
}
fieldset.card {
  display: grid;
  gap: 10px;
  border: 1px solid var(--border);
}
fieldset.card legend {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 0 6px;
  font-weight: 600;
}
.policy-option {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  padding: 12px;
  border: 1px solid var(--border);
  border-radius: var(--radius-sm);
  cursor: pointer;
  background: var(--surface-2, transparent);
}
.policy-option.selected {
  border-color: var(--accent);
  background: var(--accent-soft, rgba(37, 99, 235, 0.12));
}
.policy-option input {
  margin-top: 3px;
}
.policy-body {
  display: grid;
  gap: 3px;
  flex: 1;
}
.policy-title {
  display: flex;
  align-items: center;
  gap: 6px;
  font-weight: 600;
}
.hint {
  margin: 0;
  color: var(--text-muted);
  font-size: 12px;
}
.rename-row {
  display: grid;
  grid-template-columns: 180px minmax(0, 1fr);
  align-items: center;
  gap: 10px;
}
.rename-id {
  font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
  font-size: 11.5px;
  color: var(--text-muted);
}
.rename-row input {
  width: 100%;
}
.building-form {
  margin-top: 22px;
}
@media (max-width: 640px) {
  .rename-row { grid-template-columns: 1fr; gap: 3px; }
}
.policy-desc {
  color: var(--muted);
  font-size: 13px;
}
</style>
