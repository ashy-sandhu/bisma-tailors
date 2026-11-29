<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FabricPhoto extends Model
{
    use HasFactory;

    public $timestamps = false;

    protected $fillable = [
        'order_id',
        'file_path',
        'file_name',
        'mime_type',
        'file_size',
        'created_at',
    ];

    protected $casts = [
        'file_size' => 'integer',
        'created_at' => 'datetime',
    ];

    protected $appends = ['url'];

    public function getUrlAttribute(): string
    {
        if (empty($this->file_path)) {
            return '';
        }
        if (str_starts_with($this->file_path, 'http://') || str_starts_with($this->file_path, 'https://')) {
            return $this->file_path;
        }

        // Prefer request host so photos work even if APP_URL is misconfigured to localhost in .env
        $host = request()->getSchemeAndHttpHost();
        if ($host && !str_contains($host, 'localhost') && !str_contains($host, '127.0.0.1')) {
            return rtrim($host, '/') . '/storage/' . ltrim($this->file_path, '/');
        }

        $appUrl = config('app.url');
        if ($appUrl && !str_contains($appUrl, 'localhost') && !str_contains($appUrl, '127.0.0.1')) {
            return rtrim($appUrl, '/') . '/storage/' . ltrim($this->file_path, '/');
        }

        return url('storage/' . ltrim($this->file_path, '/'));
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class);
    }
}

