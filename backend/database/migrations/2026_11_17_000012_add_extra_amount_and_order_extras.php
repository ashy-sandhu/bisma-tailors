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
        if (Schema::hasTable('orders')) {
            Schema::table('orders', function (Blueprint $table) {
                if (!Schema::hasColumn('orders', 'extra_amount')) {
                    $table->decimal('extra_amount', 10, 2)->default(0.00)->after('unit_price');
                }
            });
        }

        if (!Schema::hasTable('order_extras')) {
            Schema::create('order_extras', function (Blueprint $table) {
                $table->id();
                $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
                $table->string('item_name');
                $table->decimal('price', 10, 2)->default(0.00);
                $table->timestamps();
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('order_extras');
        if (Schema::hasTable('orders') && Schema::hasColumn('orders', 'extra_amount')) {
            Schema::table('orders', function (Blueprint $table) {
                $table->dropColumn('extra_amount');
            });
        }
    }
};

