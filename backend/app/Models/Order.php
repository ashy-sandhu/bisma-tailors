<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;

class Order extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = [
        'order_number',
        'client_order_uuid',
        'customer_id',
        'user_id',
        'assigned_tailor_id',
        'suit_quantity',
        'unit_price',
        'extra_amount',
        'total_amount',
        'total_paid',
        'balance_due',
        'status',
        'stitch_type',
        'order_source',
        'is_urgent',
        'order_date',
        'promised_delivery_date',
        'delivered_at',
        'special_instructions',
        'version',
    ];

    protected $casts = [
        'suit_quantity' => 'integer',
        'unit_price' => 'decimal:2',
        'extra_amount' => 'decimal:2',
        'total_amount' => 'decimal:2',
        'total_paid' => 'decimal:2',
        'balance_due' => 'decimal:2',
        'is_urgent' => 'boolean',
        'order_date' => 'date',
        'promised_delivery_date' => 'date',
        'delivered_at' => 'datetime',
        'version' => 'integer',
    ];

    public function customer(): BelongsTo
    {
        return $this->belongsTo(Customer::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function assignedTailor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'assigned_tailor_id');
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function measurementSnapshot(): HasOne
    {
        return $this->hasOne(OrderMeasurement::class);
    }

    public function statusHistory(): HasMany
    {
        return $this->hasMany(OrderStatusHistory::class)->orderBy('created_at', 'desc');
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class)->orderBy('created_at', 'asc');
    }

    public function deliveries(): HasMany
    {
        return $this->hasMany(Delivery::class)->orderBy('delivered_at', 'desc');
    }

    public function fabricPhotos(): HasMany
    {
        return $this->hasMany(FabricPhoto::class);
    }

    public function extras(): HasMany
    {
        return $this->hasMany(OrderExtra::class);
    }

    /**
     * Generate authoritative sequential order slip number (e.g. BT-1001).
     */
    public static function generateNextOrderNumber(): string
    {
        $lastOrder = self::withTrashed()
            ->where('order_number', 'REGEXP', '^BT-[0-9]+$')
            ->orderByRaw('CAST(SUBSTRING(order_number, 4) AS UNSIGNED) DESC')
            ->first();

        if ($lastOrder && preg_match('/^BT-(\d+)$/', $lastOrder->order_number, $matches)) {
            $nextSeq = (int) $matches[1] + 1;
        } else {
            $count = self::withTrashed()->count();
            $nextSeq = 1000 + $count + 1;
        }

        return 'BT-' . $nextSeq;
    }

    /**
     * Recalculate financial balance based on append-only payment entries.
     */
    public function recalculateTotals(): void
    {
        $totalPaid = $this->payments()->sum('amount');
        $balance = max(0, (float) $this->total_amount - (float) $totalPaid);

        $this->forceFill([
            'total_paid' => $totalPaid,
            'balance_due' => $balance,
        ])->saveQuietly();
    }

    /**
     * Transition order status and append to status history.
     */
    public function transitionStatus(string $newStatus, ?int $userId = null, ?string $notes = null): void
    {
        $prev = $this->status;
        $this->status = $newStatus;
        if ($newStatus === 'delivered' && !$this->delivered_at) {
            $this->delivered_at = now();
        }
        $this->save();

        $this->statusHistory()->create([
            'previous_status' => $prev,
            'new_status' => $newStatus,
            'changed_by' => $userId,
            'notes' => $notes,
        ]);
    }
}

