<?php

namespace App\Console\Commands;

use App\Http\Controllers\Api\NotificationController;
use Illuminate\Console\Command;

class SendDaily9amNotificationsCommand extends Command
{
    /**
     * The name and signature of the console command.
     */
    protected $signature = 'bisma:send-9am-notifications';

    /**
     * The console command description.
     */
    protected $description = 'Dispatches the daily 9:00 AM delivery target and overdue suits alerts to all logged-in devices.';

    /**
     * Execute the console command.
     */
    public function handle(): int
    {
        $this->info('Calculating 9:00 AM daily briefing and overdue alerts...');

        $created = NotificationController::generate9amDailyBriefing();

        $this->info('Created ' . count($created) . ' notification(s) successfully.');
        foreach ($created as $notif) {
            $this->line(" - [{$notif->type}] {$notif->title}: {$notif->body}");
        }

        return self::SUCCESS;
    }
}

