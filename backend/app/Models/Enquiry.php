<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Enquiry extends Model
{
    use HasFactory;

    protected $fillable = [
        'name',
        'phone',
        'email',
        'suit_count',
        'message',
        'status',
        'internal_notes',
    ];

    protected $casts = [
        'suit_count' => 'integer',
    ];
}

