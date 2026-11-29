<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Device;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\View\View;

class WorkroomFinanceController extends Controller
{
    /**
     * Display append-only financial payments ledger.
     */
    public function payments(Request $request): View
    {
        $query = Payment::with(['order.customer', 'receiver'])
            ->orderBy('created_at', 'desc');

        if ($method = $request->query('method')) {
            $query->where('payment_method', $method);
        }

        if ($type = $request->query('type')) {
            $query->where('payment_type', $type);
        }

        $totalCollectedToday = (float) Payment::whereDate('created_at', now()->toDateString())->sum('amount');
        $totalCollectedMonth = (float) Payment::where('created_at', '>=', now()->startOfMonth())->sum('amount');

        $payments = $query->paginate(25)->withQueryString();

        return view('workroom.finance.payments', [
            'payments' => $payments,
            'totalCollectedToday' => $totalCollectedToday,
            'totalCollectedMonth' => $totalCollectedMonth,
            'currentMethod' => $method,
            'currentType' => $type,
        ]);
    }

    /**
     * Display system security audit logs.
     */
    public function auditLogs(Request $request): View
    {
        $query = AuditLog::with('user')->orderBy('created_at', 'desc');

        if ($action = $request->query('action')) {
            $query->where('action', 'LIKE', "%{$action}%");
        }

        $logs = $query->paginate(30)->withQueryString();

        return view('workroom.settings.audit_logs', compact('logs', 'action'));
    }

    /**
     * Display authorized mobile devices and terminals.
     */
    public function devices(): View
    {
        $devices = Device::with('user')->orderBy('last_seen_at', 'desc')->get();
        return view('workroom.settings.devices', compact('devices'));
    }

    /**
     * Display customer consultation enquiries submitted via tailors.bismamall.com.
     */
    public function enquiries(Request $request): View
    {
        $query = \App\Models\Enquiry::orderBy('created_at', 'desc');

        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        $enquiries = $query->paginate(20)->withQueryString();

        return view('workroom.settings.enquiries', compact('enquiries', 'status'));
    }

    /**
     * Update enquiry status (e.g. new -> contacted -> converted).
     */
    public function updateEnquiryStatus(Request $request, $id): \Illuminate\Http\RedirectResponse
    {
        $enquiry = \App\Models\Enquiry::findOrFail($id);
        $validated = $request->validate([
            'status' => 'required|in:new,contacted,converted,closed',
            'internal_notes' => 'nullable|string|max:500',
        ]);

        $enquiry->update($validated);

        return back()->with('success', "Enquiry status updated to {$enquiry->status}.");
    }
}
