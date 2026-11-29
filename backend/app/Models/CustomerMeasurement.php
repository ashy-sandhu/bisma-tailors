<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CustomerMeasurement extends Model
{
    use HasFactory;

    protected $fillable = [
        'customer_id',
        'profile_name',
        'garment_type',
        'lambaai',
        'tera',
        'chaati',
        'kamar',
        'ghaer',
        'baazu',
        'gala',
        'cuff_width',
        'cuff_length',
        'shalwar_length',
        'shalwar_width',
        'paoncha',
        'asan',
        'ban_patti',
        'extra_measurement',
        'suit_type',
        'collar_type',
        'cuff_style',
        'pocket_style',
        'daman_style',
        'stitch_type',
        'special_instructions',
    ];

    public function customer(): BelongsTo
    {
        return $this->belongsTo(Customer::class);
    }
}

