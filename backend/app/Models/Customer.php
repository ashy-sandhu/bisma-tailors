<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Customer extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'customer_number',
        'name',
        'phone',
        'alternate_phone',
        'notes',
        'created_by',
    ];

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function measurements(): HasMany
    {
        return $this->hasMany(CustomerMeasurement::class);
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class);
    }

    /**
     * Auto-generate sequential human-readable customer identifier.
     */
    public static function generateNextNumber(): string
    {
        $latest = self::withTrashed()->max('id') ?? 0;
        return sprintf('CUST-%04d', $latest + 1);
    }

    /**
     * Normalize a Pakistani phone number (e.g., '+92 308-910018' -> '0308910018').
     */
    public static function normalizePhone(?string $phone): string
    {
        if (!$phone) {
            return '';
        }

        $cleaned = preg_replace('/\D+/', '', $phone);
        if (str_starts_with($cleaned, '92') && strlen($cleaned) >= 12) {
            $cleaned = '0' . substr($cleaned, 2);
        }

        return $cleaned;
    }
}

