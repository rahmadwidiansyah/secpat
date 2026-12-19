<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <style>
    body { font-family: DejaVu Sans, sans-serif; color: #172033; font-size: 11pt; }
    .header { border-bottom: 3px solid #1565c0; padding-bottom: 12px; margin-bottom: 18px; }
    h1 { color: #1565c0; font-size: 20pt; margin: 0 0 6px; }
    .meta { width: 100%; border-collapse: collapse; margin: 12px 0 18px; }
    .meta td { border: 1px solid #d9e1ea; padding: 7px; vertical-align: top; }
    .label { width: 26%; font-weight: bold; background: #f3f6fa; }
    h2 { font-size: 13pt; color: #263a5a; margin-top: 18px; }
    .footer { border-top: 1px solid #d9e1ea; margin-top: 24px; padding-top: 8px; color: #667085; font-size: 8pt; }
  </style>
</head>
<body>
  <div class="header">
    <h1>Laporan Insiden Keamanan</h1>
    <strong><?php echo e($documentNumber); ?></strong> · Versi <?php echo e($version); ?>

  </div>
  <table class="meta">
    <tr><td class="label">Nomor Insiden</td><td><?php echo e($incident->report_number); ?></td></tr>
    <tr><td class="label">Judul</td><td><?php echo e($incident->title); ?></td></tr>
    <tr><td class="label">Prioritas</td><td><?php echo e(strtoupper($incident->priority?->code ?? '-')); ?></td></tr>
    <tr><td class="label">Kategori</td><td><?php echo e($incident->category?->name ?? '-'); ?></td></tr>
    <tr><td class="label">Status</td><td><?php echo e(strtoupper(str_replace('_', ' ', $incident->status))); ?></td></tr>
    <tr><td class="label">Pelapor</td><td><?php echo e($incident->reporter?->name ?? '-'); ?></td></tr>
    <tr><td class="label">Diterima Server</td><td><?php echo e($incident->received_at_server?->format('d-m-Y H:i:s') ?? '-'); ?></td></tr>
  </table>
  <h2>Deskripsi Kejadian</h2>
  <p><?php echo e($incident->description); ?></p>
  <h2>Tindak Lanjut</h2>
  <?php $__empty_1 = true; $__currentLoopData = $incident->actions; $__env->addLoop($__currentLoopData); foreach($__currentLoopData as $action): $__env->incrementLoopIndices(); $loop = $__env->getLastLoop(); $__empty_1 = false; ?>
    <p><strong><?php echo e(str_replace('_', ' ', $action->action_type)); ?></strong><br><?php echo e($action->note ?? '-'); ?></p>
  <?php endforeach; $__env->popLoop(); $loop = $__env->getLastLoop(); if ($__empty_1): ?>
    <p>Tidak ada tindak lanjut tercatat.</p>
  <?php endif; ?>
  <div class="footer">Dokumen ini dibuat oleh sistem TVRI Security dan tidak boleh diperbarui sebagai file terpisah.</div>
</body>
</html>
<?php /**PATH /home/widi/Belajar/Magang/SecPat/apps/server/resources/views/incidents/pdf.blade.php ENDPATH**/ ?>