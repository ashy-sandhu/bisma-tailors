<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\View\View;

class WorkroomDashboardController extends Controller
{
    /**
     * Render the Workroom Floor Dashboard.
     */
    public function index(Request $request): View
    {
        $today = now()->toDateString();
        $startOfMonth = now()->startOfMonth()->toDateTimeString();

        $todayDue = Order::with('customer')
            ->where('promised_delivery_date', $today)
            ->where('status', '!=', 'delivered')
            ->orderBy('id', 'desc')
            ->get();

        $overdueOrders = Order::with('customer')
            ->where('promised_delivery_date', '<', $today)
            ->where('status', '!=', 'delivered')
            ->orderBy('promised_delivery_date', 'asc')
            ->get();

        $inStitchingCount = Order::whereIn('status', ['received', 'cutting', 'stitching'])->count();

        $deliveredMonthCount = Order::where('status', 'delivered')
            ->where('delivered_at', '>=', $startOfMonth)
            ->count();

        $uncollectedBalance = (float) Order::where('status', '!=', 'delivered')->sum('balance_due');

        $recentOrders = Order::with(['customer', 'payments'])
            ->orderBy('id', 'desc')
            ->limit(8)
            ->get();

        $recentPayments = Payment::with(['order.customer', 'receiver'])
            ->orderBy('created_at', 'desc')
            ->limit(6)
            ->get();

        $recentAuditLogs = AuditLog::with('user')
            ->orderBy('created_at', 'desc')
            ->limit(5)
            ->get();

        return view('workroom.dashboard', [
            'todayDue' => $todayDue,
            'overdueOrders' => $overdueOrders,
            'inStitchingCount' => $inStitchingCount,
            'deliveredMonthCount' => $deliveredMonthCount,
            'uncollectedBalance' => $uncollectedBalance,
            'recentOrders' => $recentOrders,
            'recentPayments' => $recentPayments,
            'recentAuditLogs' => $recentAuditLogs,
        ]);
    }
}

