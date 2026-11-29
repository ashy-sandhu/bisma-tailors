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
        // 1. Fabric Reference Imagery
        Schema::create('fabric_photos', function (Blueprint $table) {
            $table->id();
            $table->foreignId('order_id')->constrained('orders')->cascadeOnDelete();
            $table->string('file_path');
            $table->string('file_name');
            $table->string('mime_type')->default('image/jpeg');
            $table->unsignedInteger('file_size')->default(0); // in bytes
            $table->timestamp('created_at')->useCurrent();

            $table->index('order_id');
        });

        // 2. Public Web Enquiries (from tailors.bismamall.com)
        Schema::create('enquiries', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('phone')->index();
            $table->string('email')->nullable();
            $table->unsignedInteger('suit_count')->default(1);
            $table->text('message')->nullable();
            $table->string('status')->default('new'); // 'new', 'contacted', 'converted', 'closed'
            $table->text('internal_notes')->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('enquiries');
        Schema::dropIfExists('fabric_photos');
    }
};

