import { createRouter, createWebHistory } from 'vue-router';
import AppShell from '../layouts/AppShell.vue';
import LoginPage from '../pages/LoginPage.vue';
import SetupPage from '../pages/SetupPage.vue';
import NotFoundPage from '../pages/NotFoundPage.vue';
import IncidentListPage from '../pages/IncidentListPage.vue';
import IncidentDetailPage from '../pages/IncidentDetailPage.vue';
import GuardAdmin from '../pages/admin/GuardAdmin.vue';
import DeviceAdmin from '../pages/admin/DeviceAdmin.vue';
import BuildingAdmin from '../pages/admin/BuildingAdmin.vue';
import ZoneAdmin from '../pages/admin/ZoneAdmin.vue';
import CheckpointAdmin from '../pages/admin/CheckpointAdmin.vue';
import QrCodeAdmin from '../pages/admin/QrCodeAdmin.vue';
import RouteAdmin from '../pages/admin/RouteAdmin.vue';
import ShiftAdmin from '../pages/admin/ShiftAdmin.vue';
import ScheduleAdmin from '../pages/admin/ScheduleAdmin.vue';
import AssignmentAdmin from '../pages/admin/AssignmentAdmin.vue';
import FaceVerificationReviewPage from '../pages/admin/FaceVerificationReviewPage.vue';
import AuditLogPage from '../pages/admin/AuditLogPage.vue';
import DutyMonitorPage from '../pages/admin/DutyMonitorPage.vue';
import PatrolMonitorPage from '../pages/admin/PatrolMonitorPage.vue';
import { useAuthStore } from '../stores/auth';

const routes = [
  { path: '/', redirect: '/incidents' },
  { path: '/login', component: LoginPage, meta: { public: true, title: 'Masuk' } },
  { path: '/setup', component: SetupPage, meta: { public: true, title: 'Setup' } },
  {
    path: '/',
    component: AppShell,
    meta: { requiresAuth: true, permission: 'supervisor' },
    children: [
      { path: 'incidents', component: IncidentListPage },
      { path: 'incidents/:id', component: IncidentDetailPage },
      { path: 'admin/guards', component: GuardAdmin },
      { path: 'admin/devices', component: DeviceAdmin },
      { path: 'admin/buildings', component: BuildingAdmin },
      { path: 'admin/zones', component: ZoneAdmin },
      { path: 'admin/checkpoints', component: CheckpointAdmin },
      { path: 'admin/qr-codes', component: QrCodeAdmin },
      { path: 'admin/routes', component: RouteAdmin },
      { path: 'admin/shifts', component: ShiftAdmin },
      { path: 'admin/schedules', component: ScheduleAdmin },
      { path: 'admin/assignments', component: AssignmentAdmin },
      { path: 'admin/face-verifications', component: FaceVerificationReviewPage },
      { path: 'admin/audit-logs', component: AuditLogPage },
      { path: 'admin/duty', component: DutyMonitorPage },
      { path: 'admin/patrol', component: PatrolMonitorPage },
    ],
  },
  { path: '/:pathMatch(.*)*', component: NotFoundPage },
];

export const router = createRouter({ history: createWebHistory(), routes });

router.beforeEach(async (to, _from, next) => {
  const auth = useAuthStore();
  if (to.meta.public) return next();
  if (!auth.isAuthenticated) await auth.fetchMe();
  if (!auth.isAuthenticated) return next({ path: '/login', query: { redirect: to.fullPath } });
  if (to.meta.permission === 'supervisor' && !auth.isSupervisor) return next('/login');
  return next();
});
