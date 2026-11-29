<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class AppNotification extends Model
{
    use HasFactory;

    protected $table = 'app_notifications';

    protected $fillable = [
        'type',
        'title',
        'body',
        'payload',
        'device_identifier',
    ];

    protected $casts = [
        'payload' => 'array',
    ];
}

