<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        $categories = [
            ['code' => 'INTRUSION', 'name' => 'Penerobosan / intrusi', 'description' => 'Pintu/jendela terbuka, orang tidak berwenang.'],
            ['code' => 'SAFETY', 'name' => 'Keselamatan', 'description' => 'Bahaya fisik, kebakaran, kecelakaan.'],
            ['code' => 'SUSPICIOUS', 'name' => 'Aktivitas mencurigakan', 'description' => 'Perilaku aneh, barang ditinggalkan.'],
            ['code' => 'EQUIPMENT', 'name' => 'Kerusakan peralatan', 'description' => 'CCTV, pintu, kunci, alarm rusak.'],
            ['code' => 'OTHER', 'name' => 'Lainnya', 'description' => null],
        ];

        foreach ($categories as $category) {
            if (DB::table('incident_categories')->where('code', $category['code'])->exists()) {
                DB::table('incident_categories')->where('code', $category['code'])->update([
                    'name' => $category['name'],
                    'description' => $category['description'],
                    'is_active' => true,
                    'updated_at' => now(),
                ]);

                continue;
            }

            DB::table('incident_categories')->insert([
                'id' => (string) Str::uuid(),
                'code' => $category['code'],
                'name' => $category['name'],
                'description' => $category['description'],
                'is_active' => true,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }

        $priorities = [
            ['code' => 'low', 'name' => 'Rendah', 'severity_order' => 10, 'broadcast_to_on_duty' => false, 'requires_acknowledgement' => false],
            ['code' => 'medium', 'name' => 'Sedang', 'severity_order' => 20, 'broadcast_to_on_duty' => false, 'requires_acknowledgement' => false],
            ['code' => 'high', 'name' => 'Tinggi', 'severity_order' => 30, 'broadcast_to_on_duty' => false, 'requires_acknowledgement' => true],
            ['code' => 'urgent', 'name' => 'Darurat', 'severity_order' => 40, 'broadcast_to_on_duty' => true, 'requires_acknowledgement' => true],
        ];

        foreach ($priorities as $priority) {
            if (DB::table('incident_priorities')->where('code', $priority['code'])->exists()) {
                DB::table('incident_priorities')->where('code', $priority['code'])->update([
                    'name' => $priority['name'],
                    'severity_order' => $priority['severity_order'],
                    'broadcast_to_on_duty' => $priority['broadcast_to_on_duty'],
                    'requires_acknowledgement' => $priority['requires_acknowledgement'],
                    'is_active' => true,
                    'updated_at' => now(),
                ]);

                continue;
            }

            DB::table('incident_priorities')->insert([
                'id' => (string) Str::uuid(),
                'code' => $priority['code'],
                'name' => $priority['name'],
                'severity_order' => $priority['severity_order'],
                'broadcast_to_on_duty' => $priority['broadcast_to_on_duty'],
                'requires_acknowledgement' => $priority['requires_acknowledgement'],
                'is_active' => true,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }

        if (! DB::table('document_sequences')->where('sequence_key', 'INS')->exists()) {
            DB::table('document_sequences')->insert([
                'id' => (string) Str::uuid(),
                'sequence_key' => 'INS',
                'period_key' => now()->format('Y-m'),
                'last_number' => 0,
                'updated_at' => now(),
            ]);
        }
    }

    public function down(): void
    {
        // Reference data is non-destructive; nothing to roll back.
    }
};
