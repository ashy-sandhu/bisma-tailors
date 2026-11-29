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
        // 1. Orders Table
        Schema::create('orders', function (Blueprint $table) {
            $table->id();
            $table->string('order_number')->unique(); // e.g. 'BT-2026-00001'
            $table->string('client_order_uuid')->nullable()->unique(); // Idempotency key for offline drafts
            $table->foreignId('customer_id')->constrained('customers');
            $table->foreignId('user_id')->constrained('users'); // Intake creator
            $table->foreignId('assigned_tailor_id')->nullable()->constrained('users')->nullOnDelete();
            
            $table->unsignedInteger('suit_quantity')->default(1);
            $table->decimal('unit_price', 10, 2)->default(0.00);
            $table->decimal('total_amount', 10, 2)->default(0.00);
            $table->decimal('total_paid', 10, 2)->default(0.00);
            $table->decimal('balance_due', 10, 2)->default(0.00);

            $table->string('status')->default('received')->index(); // 'received', 'cutting', 'stitching', 'ready', 'delivered', 'cancelled'
            $table->date('order_date')->index();
            $table->date('promised_delivery_date')->index();
            $table->timestamp('delivered_at')->nullable();
            
            $table->text('special_instructions')->nullable();
            $table->unsignedInteger('version')->default(1); // Optimistic locking
            
            $table->timestamps();
            $table->softDeletes();
        });

        // 2. Order Garment Items (allows multiple items per order slip)
        Schema::create('order_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            $table->unsignedInteger('item_index')->default(1);
            $table->string('item_title')->default('Gents Shalwar Kameez');
            $table->string('garment_type')->default('shalwar_kameez');
            $table->string('status')->default('received');
            $table->decimal('unit_price', 10, 2)->default(0.00);
            $table->timestamps();
        });

        // 3. Order Measurements Snapshot (Immutable snapshot for the specific order)
        Schema::create('order_measurements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            
            // 10 Measurements in inches
            $table->string('lambaai', 20)->nullable();
            $table->string('tera', 20)->nullable();
            $table->string('chaati', 20)->nullable();
            $table->string('kamar', 20)->nullable();
            $table->string('ghaer', 20)->nullable();
            $table->string('baazu', 20)->nullable();
            $table->string('gala', 20)->nullable();
            $table->string('shalwar_length', 20)->nullable();
            $table->string('paoncha', 20)->nullable();
            $table->string('asan', 20)->nullable();

            // Styling Snapshot
            $table->string('suit_type')->default('Shalwar Kameez');
            $table->string('collar_type')->default('Ban');
            $table->string('cuff_style')->default('Cut Cuff');
            $table->string('pocket_style')->default('1 Front, 1 Side');
            $table->string('daman_style')->default('Gol (Round)');
            $table->text('special_instructions')->nullable();

            $table->timestamps();
        });

        // 4. Order Status Audit History
        Schema::create('order_status_history', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            $table->string('previous_status')->nullable();
            $table->string('new_status');
            $table->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->text('notes')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['order_id', 'created_at']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('order_status_history');
        Schema::dropIfExists('order_measurements');
        Schema::dropIfExists('order_items');
        Schema::dropIfExists('orders');
    }
};

