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
        // 1. Append-Only Financial Payment Ledger
        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->uuid('uuid')->unique(); // For client idempotency
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            $table->decimal('amount', 10, 2);
            $table->string('payment_method')->default('cash'); // 'cash', 'bank_transfer', 'jazzcash', 'easypaisa', 'card'
            $table->string('payment_type')->default('advance'); // 'advance', 'interim', 'final_settlement', 'reversal'
            $table->string('reference_note')->nullable();
            $table->foreignId('received_by')->constrained('users');
            $table->timestamp('created_at')->useCurrent();

            $table->index(['order_id', 'created_at']);
        });

        // 2. Deliveries Log
        Schema::create('deliveries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            $table->foreignId('delivered_by')->constrained('users');
            $table->boolean('customer_acknowledged')->default(true);
            $table->string('notes')->nullable();
            $table->timestamp('delivered_at')->useCurrent();

            $table->index(['order_id', 'delivered_at']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('deliveries');
        Schema::dropIfExists('payments');
    }
};

