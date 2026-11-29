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
        // 1. Customers Table
        Schema::create('customers', function (Blueprint $table) {
            $table->id();
            $table->string('customer_number')->unique(); // e.g. 'CUST-0001'
            $table->string('name')->index();
            $table->string('phone')->index(); // Normalized phone (e.g. 0308910018)
            $table->string('alternate_phone')->nullable();
            $table->text('notes')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
            $table->softDeletes();
        });

        // 2. Customer Reusable Measurements Profile
        Schema::create('customer_measurements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('customer_id')->constrained('customers')->cascadeOnDelete();
            $table->string('profile_name')->default('Standard Gents');
            $table->string('garment_type')->default('shalwar_kameez'); // 'shalwar_kameez', 'kurta', 'waistcoat'
            
            // 10 Core Measurement values in inches
            $table->string('lambaai', 20)->nullable();      // Length
            $table->string('tera', 20)->nullable();         // Shoulder
            $table->string('chaati', 20)->nullable();       // Chest
            $table->string('kamar', 20)->nullable();        // Waist
            $table->string('ghaer', 20)->nullable();        // Daman width
            $table->string('baazu', 20)->nullable();        // Sleeve
            $table->string('gala', 20)->nullable();         // Collar / Neck
            $table->string('shalwar_length', 20)->nullable();
            $table->string('paoncha', 20)->nullable();
            $table->string('asan', 20)->nullable();         // Crotch

            // Styling Preferences
            $table->string('suit_type')->default('Shalwar Kameez');
            $table->string('collar_type')->default('Ban');
            $table->string('cuff_style')->default('Cut Cuff');
            $table->string('pocket_style')->default('1 Front, 1 Side');
            $table->string('daman_style')->default('Gol (Round)');
            $table->text('special_instructions')->nullable();

            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('customer_measurements');
        Schema::dropIfExists('customers');
    }
};

