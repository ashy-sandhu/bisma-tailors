<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Schedule::command('bisma:send-9am-notifications')
    ->dailyAt('09:00')
    ->timezone('Asia/Karachi');

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Artisan::command('app:wipe-test-data', function () {
    $this->warn('Wiping all test customers, orders, measurements, and financial entries...');
    \Illuminate\Support\Facades\DB::statement('SET FOREIGN_KEY_CHECKS=0;');
    \Illuminate\Support\Facades\DB::table('fabric_photos')->truncate();
    \Illuminate\Support\Facades\DB::table('order_measurements')->truncate();
    \Illuminate\Support\Facades\DB::table('order_items')->truncate();
    \Illuminate\Support\Facades\DB::table('order_status_history')->truncate();
    \Illuminate\Support\Facades\DB::table('payments')->truncate();
    \Illuminate\Support\Facades\DB::table('deliveries')->truncate();
    \Illuminate\Support\Facades\DB::table('orders')->truncate();
    \Illuminate\Support\Facades\DB::table('customer_measurements')->truncate();
    \Illuminate\Support\Facades\DB::table('customers')->truncate();
    \Illuminate\Support\Facades\DB::table('enquiries')->truncate();
    \Illuminate\Support\Facades\DB::statement('SET FOREIGN_KEY_CHECKS=1;');
    $this->info('All test customers and entries wiped successfully. System ready for live production!');
})->purpose('Wipe all test customers, orders, and payments while keeping users and roles intact');
