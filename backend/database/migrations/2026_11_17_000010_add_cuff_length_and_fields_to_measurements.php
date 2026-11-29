<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 1. Add fields to customer_measurements
        Schema::table('customer_measurements', function (Blueprint $table) {
            if (!Schema::hasColumn('customer_measurements', 'cuff_length')) {
                $table->string('cuff_length', 20)->nullable()->after('cuff_width');
            }
            if (!Schema::hasColumn('customer_measurements', 'shalwar_width')) {
                $table->string('shalwar_width', 20)->nullable()->after('shalwar_length');
            }
            if (!Schema::hasColumn('customer_measurements', 'ban_patti')) {
                $table->string('ban_patti', 20)->nullable()->after('asan');
            }
            if (!Schema::hasColumn('customer_measurements', 'extra_measurement')) {
                $table->string('extra_measurement', 50)->nullable()->after('ban_patti');
            }
        });

        // 2. Add fields to order_measurements
        Schema::table('order_measurements', function (Blueprint $table) {
            if (!Schema::hasColumn('order_measurements', 'cuff_length')) {
                $table->string('cuff_length', 20)->nullable()->after('cuff_width');
            }
            if (!Schema::hasColumn('order_measurements', 'shalwar_width')) {
                $table->string('shalwar_width', 20)->nullable()->after('shalwar_length');
            }
            if (!Schema::hasColumn('order_measurements', 'ban_patti')) {
                $table->string('ban_patti', 20)->nullable()->after('asan');
            }
            if (!Schema::hasColumn('order_measurements', 'extra_measurement')) {
                $table->string('extra_measurement', 50)->nullable()->after('ban_patti');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('customer_measurements', function (Blueprint $table) {
            $table->dropColumn(['cuff_length', 'shalwar_width', 'ban_patti', 'extra_measurement']);
        });

        Schema::table('order_measurements', function (Blueprint $table) {
            $table->dropColumn(['cuff_length', 'shalwar_width', 'ban_patti', 'extra_measurement']);
        });
    }
};

