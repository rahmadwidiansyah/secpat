import { ref } from 'vue';

const mobileOpen = ref(false);

export function useSidebar() {
  function openMobileSidebar() {
    mobileOpen.value = true;
  }

  function closeMobileSidebar() {
    mobileOpen.value = false;
  }

  function toggleMobileSidebar() {
    mobileOpen.value = !mobileOpen.value;
  }

  return {
    mobileOpen,
    openMobileSidebar,
    closeMobileSidebar,
    toggleMobileSidebar,
  };
}
