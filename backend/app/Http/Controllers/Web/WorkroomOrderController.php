<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Delivery;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\View\View;

class WorkroomOrderController extends Controller
{
    /**
     * Display filtered order directory.
     */
    public function index(Request $request): View
    {
        $query = Order::with(['customer', 'measurementSnapshot', 'payments'])
            ->orderBy('id', 'desc');

        $tab = $request->query('tab', 'all');
        $today = now()->toDateString();

        if ($tab === 'today') {
            $query->where('promised_delivery_date', $today)->where('status', '!=', 'delivered');
        } elseif ($tab === 'overdue') {
            $query->where('promised_delivery_date', '<', $today)->where('status', '!=', 'delivered');
        } elseif ($tab === 'stitching') {
            $query->whereIn('status', ['received', 'cutting', 'stitching']);
        } elseif ($tab === 'ready') {
            $query->where('status', 'ready');
        } elseif ($tab === 'delivered') {
            $query->where('status', 'delivered');
        }

        if ($search = $request->query('search')) {
            $query->where(function ($q) use ($search) {
                $q->where('order_number', 'LIKE', "%{$search}%")
                  ->orWhereHas('customer', function ($cq) use ($search) {
                      $cq->where('name', 'LIKE', "%{$search}%")
                         ->orWhere('phone', 'LIKE', "%{$search}%");
                  });
            });
        }

        $orders = $query->paginate(20)->withQueryString();

        return view('workroom.orders.index', [
            'orders' => $orders,
            'currentTab' => $tab,
            'search' => $search,
        ]);
    }

    /**
     * Show detailed order view with measurement snapshot and payment ledger.
     */
    public function show($id): View
    {
        $order = Order::with([
            'customer.measurements',
            'items',
            'measurementSnapshot',
            'statusHistory.changer',
            'payments.receiver',
            'deliveries.deliverer',
            'fabricPhotos',
            'extras',
        ])->findOrFail($id);

        return view('workroom.orders.show', compact('order'));
    }

    /**
     * Transition order workflow status.
     */
    public function updateStatus(Request $request, $id): RedirectResponse
    {
        $order = Order::findOrFail($id);
        $validated = $request->validate([
            'status' => 'required|in:received,cutting,stitching,ready,delivered,cancelled',
            'notes' => 'nullable|string|max:500',
        ]);

        $order->transitionStatus($validated['status'], Auth::id(), $validated['notes'] ?? null);
        $order->increment('version');

        AuditLog::record(
            action: 'workroom.order_status_update',
            entityType: 'Order',
            entityId: $order->id,
            newValues: ['status' => $validated['status']],
            userId: Auth::id()
        );

        return back()->with('success', "Order status transitioned to {$validated['status']}.");
    }

    /**
     * Record a payment transaction in append-only ledger.
     */
    public function recordPayment(Request $request, $id): RedirectResponse
    {
        $order = Order::findOrFail($id);
        $validated = $request->validate([
            'amount' => 'required|numeric|min:1',
            'payment_method' => 'required|in:cash,bank_transfer,jazzcash,easypaisa,card',
            'payment_type' => 'required|in:advance,interim,final_settlement,reversal',
            'reference_note' => 'nullable|string|max:255',
        ]);

        $payment = Payment::create([
            'uuid' => (string) Str::uuid(),
            'order_id' => $order->id,
            'amount' => $validated['amount'],
            'payment_method' => $validated['payment_method'],
            'payment_type' => $validated['payment_type'],
            'reference_note' => $validated['reference_note'] ?? null,
            'received_by' => Auth::id(),
        ]);

        AuditLog::record(
            action: 'workroom.payment_received',
            entityType: 'Payment',
            entityId: $payment->id,
            newValues: [
                'order_id' => $order->id,
                'amount' => $payment->amount,
                'method' => $payment->payment_method,
            ],
            userId: Auth::id()
        );

        return back()->with('success', 'Payment of Rs. ' . number_format($validated['amount']) . ' recorded successfully.');
    }

    /**
     * Mark order as delivered.
     */
    public function deliver(Request $request, $id): RedirectResponse
    {
        $order = Order::findOrFail($id);
        $settleBalance = $request->boolean('settle_balance');

        DB::transaction(function () use ($order, $settleBalance, $request) {
            if ($settleBalance && (float) $order->balance_due > 0) {
                Payment::create([
                    'uuid' => (string) Str::uuid(),
                    'order_id' => $order->id,
                    'amount' => $order->balance_due,
                    'payment_method' => $request->input('payment_method', 'cash'),
                    'payment_type' => 'final_settlement',
                    'reference_note' => 'Balance settlement upon customer handover',
                    'received_by' => Auth::id(),
                ]);
            }

            Delivery::create([
                'order_id' => $order->id,
                'delivered_by' => Auth::id(),
                'customer_acknowledged' => true,
                'notes' => $request->input('notes'),
                'delivered_at' => now(),
            ]);

            $order->transitionStatus('delivered', Auth::id(), 'Garment handed over to customer.');
            $order->increment('version');

            AuditLog::record(
                action: 'workroom.order_delivered',
                entityType: 'Order',
                entityId: $order->id,
                newValues: ['status' => 'delivered'],
                userId: Auth::id()
            );
        });

        return back()->with('success', 'Garment successfully marked as delivered.');
    }

    /**
     * Thermal printable order slip.
     */
    public function printSlip($id): View
    {
        $order = Order::with(['customer', 'measurementSnapshot', 'payments', 'extras'])->findOrFail($id);
        return view('workroom.orders.print_slip', compact('order'));
    }
}
