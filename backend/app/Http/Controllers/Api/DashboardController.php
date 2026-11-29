<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    /**
     * Operational KPI summary for mobile dashboard and workroom floor overview.
     */
    public function summary(Request $request): JsonResponse
    {
        $today = now()->toDateString();
        $startOfMonth = now()->startOfMonth()->toDateTimeString();

        $todayDueSuits = (int) Order::where('promised_delivery_date', $today)
            ->where('status', '!=', 'delivered')
            ->sum('suit_quantity');

        $overdueSuits = (int) Order::where('promised_delivery_date', '<', $today)
            ->where('status', '!=', 'delivered')
            ->sum('suit_quantity');

        $inStitchingSuits = (int) Order::whereIn('status', ['received', 'cutting', 'stitching'])
            ->sum('suit_quantity');

        $readyPickupSuits = (int) Order::whereIn('status', ['ready', 'ready_for_pickup'])
            ->sum('suit_quantity');

        $deliveredSuits = (int) Order::where('status', 'delivered')
            ->sum('suit_quantity');

        $uncollectedBalance = (float) Order::where('status', '!=', 'delivered')
            ->sum('balance_due');

        $upcomingDeliveries = Order::with('customer')
            ->where('status', '!=', 'delivered')
            ->where('promised_delivery_date', '>=', $today)
            ->orderBy('promised_delivery_date', 'asc')
            ->limit(20)
            ->get();

        return response()->json([
            'date' => now()->toFormattedDateString(),
            'kpis' => [
                'today_due' => $todayDueSuits,
                'urgent_overdue' => $overdueSuits,
                'in_stitching' => $inStitchingSuits,
                'ready_pickup' => $readyPickupSuits,
                'delivered' => $deliveredSuits,
                'uncollected_balances' => $uncollectedBalance,
            ],
            'upcoming_deliveries' => $upcomingDeliveries,
        ]);
    }
}

