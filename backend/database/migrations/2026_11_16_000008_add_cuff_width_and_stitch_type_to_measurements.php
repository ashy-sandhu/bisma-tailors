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
        // 1. Add cuff_width & stitch_type to customer_measurements
        Schema::table('customer_measurements', function (Blueprint $table) {
            if (!Schema::hasColumn('customer_measurements', 'cuff_width')) {
                $table->string('cuff_width', 20)->nullable()->after('gala');
            }
            if (!Schema::hasColumn('customer_measurements', 'stitch_type')) {
                $table->string('stitch_type', 50)->default('Single Silai')->after('daman_style');
            }
        });

        // 2. Add cuff_width & stitch_type to order_measurements
        Schema::table('order_measurements', function (Blueprint $table) {
            if (!Schema::hasColumn('order_measurements', 'cuff_width')) {
                $table->string('cuff_width', 20)->nullable()->after('gala');
            }
            if (!Schema::hasColumn('order_measurements', 'stitch_type')) {
                $table->string('stitch_type', 50)->default('Single Silai')->after('daman_style');
            }
        });

        // 3. Add stitch_type to orders table
        Schema::table('orders', function (Blueprint $table) {
            if (!Schema::hasColumn('orders', 'stitch_type')) {
                $table->string('stitch_type', 50)->default('Single Silai')->after('status');
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('customer_measurements', function (Blueprint $table) {
            $table->dropColumn(['cuff_width', 'stitch_type']);
        });

        Schema::table('order_measurements', function (Blueprint $table) {
            $table->dropColumn(['cuff_width', 'stitch_type']);
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn('stitch_type');
        });
    }
};

