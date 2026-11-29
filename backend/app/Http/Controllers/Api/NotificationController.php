<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\Order;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\StreamedResponse;

class NotificationController extends Controller
{
    /**
     * Poll / fetch recent notification feed.
     */
    public function feed(Request $request): JsonResponse
    {
        $afterId = (int) $request->query('after_id', 0);
        $limit = min(50, (int) $request->query('limit', 20));

        $query = AppNotification::orderBy('id', 'asc');
        if ($afterId > 0) {
            $query->where('id', '>', $afterId);
        } else {
            // If first time connecting without an ID, return recent 10 items
            $recentIds = AppNotification::orderBy('id', 'desc')->take($limit)->pluck('id');
            $query->whereIn('id', $recentIds);
        }

        $notifications = $query->take($limit)->get();
        $latestId = AppNotification::max('id') ?? 0;

        return response()->json([
            'notifications' => $notifications,
            'latest_id' => $latestId,
        ]);
    }

    /**
     * Server-Sent Events (SSE) direct live stream.
     */
    public function stream(Request $request): StreamedResponse
    {
        $afterId = (int) $request->query('after_id', AppNotification::max('id') ?? 0);

        return response()->stream(function () use ($afterId) {
            $lastSeenId = $afterId;
            $startTime = time();

            // Stream for up to 60 seconds per HTTP connection
            while (time() - $startTime < 60) {
                if (connection_aborted()) {
                    break;
                }

                $newNotifications = AppNotification::where('id', '>', $lastSeenId)
                    ->orderBy('id', 'asc')
                    ->take(10)
                    ->get();

                foreach ($newNotifications as $notification) {
                    echo "event: notification\n";
                    echo 'data: ' . json_encode($notification) . "\n\n";
                    $lastSeenId = $notification->id;
                    ob_flush();
                    flush();
                }

                // Heartbeat ping every 5 seconds to keep socket alive
                echo ": ping\n\n";
                ob_flush();
                flush();

                sleep(2);
            }
        }, 200, [
            'Content-Type' => 'text/event-stream',
            'Cache-Control' => 'no-cache, no-transform',
            'Connection' => 'keep-alive',
            'X-Accel-Buffering' => 'no',
        ]);
    }

    /**
     * Generate 9:00 AM Daily Briefing & Overdue Notifications.
     */
    public static function generate9amDailyBriefing(): array
    {
        $today = Carbon::now('Asia/Karachi')->toDateString();

        // 1. Calculate Today's Promised Deliveries
        $todayOrders = Order::whereDate('promised_delivery_date', $today)
            ->where('status', '!=', 'delivered')
            ->get();

        $totalTodaySuits = $todayOrders->sum('suit_quantity');
        $urgentTodaySuits = $todayOrders->where('is_urgent', true)->sum('suit_quantity');

        $createdNotifications = [];

        // Always show today deliveries notification
        if ($urgentTodaySuits > 0) {
            $title = "⚡ Today Deliveries: {$totalTodaySuits} Suits Scheduled";
            $body = "{$totalTodaySuits} suits scheduled for delivery today (including {$urgentTodaySuits} URGENT).";
        } else {
            $title = "Today Deliveries: {$totalTodaySuits} Suits Scheduled";
            $body = "{$totalTodaySuits} suits are scheduled for delivery today.";
        }

        $notif1 = AppNotification::create([
            'type' => 'today_deliveries_9am',
            'title' => $title,
            'body' => $body,
            'payload' => [
                'total_today' => $totalTodaySuits,
                'urgent_today' => $urgentTodaySuits,
                'target_date' => $today,
            ],
            'device_identifier' => 'server_system',
        ]);
        $createdNotifications[] = $notif1;

        // 2. Calculate Overdue Suits (Promise date passed and not delivered)
        $overdueOrders = Order::whereDate('promised_delivery_date', '<', $today)
            ->where('status', '!=', 'delivered')
            ->get();

        $overdueSuitsCount = $overdueOrders->sum('suit_quantity');

        // Only create overdue notification IF overdue suits exist
        if ($overdueSuitsCount > 0) {
            $notif2 = AppNotification::create([
                'type' => 'overdue_alert_9am',
                'title' => "⚠️ Overdue Alert: {$overdueSuitsCount} Suits Pending!",
                'body' => "Delivery date has passed for {$overdueSuitsCount} suit(s). Please complete and handover to customers.",
                'payload' => [
                    'overdue_count' => $overdueSuitsCount,
                    'target_date' => $today,
                ],
                'device_identifier' => 'server_system',
            ]);
            $createdNotifications[] = $notif2;
        }

        return $createdNotifications;
    }
}

