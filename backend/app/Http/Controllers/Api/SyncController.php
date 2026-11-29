<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Customer;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class SyncController extends Controller
{
    /**
     * Batch sync offline order drafts from mobile devices with idempotency guarantees.
     */
    public function batchIntake(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'drafts' => 'required|array|min:1',
            'drafts.*.client_order_uuid' => 'required|string',
            'drafts.*.customer_name' => 'required|string',
            'drafts.*.customer_phone' => 'required|string',
            'drafts.*.suit_quantity' => 'required|integer|min:1',
            'drafts.*.unit_price' => 'required|numeric',
            'drafts.*.advance_payment' => 'nullable|numeric',
            'drafts.*.promised_delivery_date' => 'required|string',
            'drafts.*.is_urgent' => 'nullable|boolean',
            'drafts.*.order_source' => 'nullable|string',
            'drafts.*.special_instructions' => 'nullable|string',
            'drafts.*.status' => 'nullable|string',
            'drafts.*.measurements' => 'required|array',
        ]);

        $synced = [];

        foreach ($validated['drafts'] as $draft) {
            $clientUuid = $draft['client_order_uuid'];

            // Check if already synced
            $existing = Order::with(['customer', 'measurementSnapshot', 'payments', 'extras'])
                ->where('client_order_uuid', $clientUuid)
                ->first();

            if ($existing) {
                $synced[] = [
                    'client_order_uuid' => $clientUuid,
                    'status' => 'already_synced',
                    'order' => $existing,
                ];
                continue;
            }

            // Sync new draft inside transaction
            $order = DB::transaction(function () use ($request, $draft, $clientUuid) {
                $normalizedPhone = Customer::normalizePhone($draft['customer_phone']);
                $customer = Customer::firstOrCreate(
                    ['phone' => $normalizedPhone],
                    [
                        'customer_number' => Customer::generateNextNumber(),
                        'name' => $draft['customer_name'],
                        'created_by' => $request->user()->id,
                    ]
                );

                $qty = (int) $draft['suit_quantity'];
                $rate = (float) $draft['unit_price'];
                $extraAmount = (float) ($draft['extra_amount'] ?? 0.0);
                $extrasList = $draft['extras'] ?? [];
                if (empty($extraAmount) && !empty($extrasList)) {
                    foreach ($extrasList as $ex) {
                        $extraAmount += (float) ($ex['price'] ?? 0.0);
                    }
                }
                $total = ($qty * $rate) + $extraAmount;
                $advance = (float) ($draft['advance_payment'] ?? 0.0);

                $statusInput = strtolower(trim((string) ($draft['status'] ?? 'received')));
                $statusInput = str_replace([' ', '-'], '_', $statusInput);
                $initialStatus = match ($statusInput) {
                    'cutting' => 'cutting',
                    'stitching', 'in_stitching' => 'stitching',
                    'ready', 'ready_for_pickup' => 'ready',
                    'delivered' => 'delivered',
                    default => 'received',
                };

                $newOrder = Order::create([
                    'order_number' => Order::generateNextOrderNumber(),
                    'client_order_uuid' => $clientUuid,
                    'customer_id' => $customer->id,
                    'user_id' => $request->user()->id,
                    'suit_quantity' => $qty,
                    'unit_price' => $rate,
                    'extra_amount' => $extraAmount,
                    'total_amount' => $total,
                    'total_paid' => $advance,
                    'balance_due' => max(0.0, $total - $advance),
                    'status' => $initialStatus,
                    'stitch_type' => $draft['measurements']['stitch_type'] ?? 'Single Silai',
                    'order_source' => $draft['order_source'] ?? 'mall',
                    'is_urgent' => (bool) ($draft['is_urgent'] ?? false),
                    'order_date' => now()->toDateString(),
                    'promised_delivery_date' => $draft['promised_delivery_date'],
                    'delivered_at' => $initialStatus === 'delivered' ? now() : null,
                    'special_instructions' => $draft['special_instructions'] ?? null,
                    'version' => 1,
                ]);

                // Create itemized extras
                if (!empty($extrasList)) {
                    foreach ($extrasList as $ex) {
                        if (!empty($ex['item_name'])) {
                            $newOrder->extras()->create([
                                'item_name' => $ex['item_name'],
                                'price' => (float) ($ex['price'] ?? 0.0),
                            ]);
                        }
                    }
                }

                // Create items
                for ($i = 1; $i <= $qty; $i++) {
                    $newOrder->items()->create([
                        'item_index' => $i,
                        'item_title' => "Gents Shalwar Kameez #{$i}",
                        'garment_type' => 'shalwar_kameez',
                        'status' => 'received',
                        'unit_price' => $rate,
                    ]);
                }

                // Immutable Snapshot
                $newOrder->measurementSnapshot()->create(array_merge(
                    ['suit_type' => 'Shalwar Kameez'],
                    $draft['measurements']
                ));

                // Also update/seed customer standard profile if customer has none
                if (!empty($draft['measurements']) && $customer->measurements()->count() === 0) {
                    $customer->measurements()->create(array_merge(
                        ['profile_name' => 'Default Profile'],
                        $draft['measurements']
                    ));
                }

                // Advance Payment in Append-Only Ledger
                if ($advance > 0) {
                    Payment::create([
                        'uuid' => (string) Str::uuid(),
                        'order_id' => $newOrder->id,
                        'amount' => $advance,
                        'payment_method' => 'cash',
                        'payment_type' => 'advance',
                        'reference_note' => 'Offline mobile intake advance',
                        'received_by' => $request->user()->id,
                    ]);
                }

                $newOrder->statusHistory()->create([
                    'previous_status' => null,
                    'new_status' => 'received',
                    'changed_by' => $request->user()->id,
                    'notes' => 'Batch synced from offline mobile queue.',
                ]);

                // Record Notification for other staff devices
                $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');
                $delivDateStr = date('d-M-Y', strtotime($newOrder->promised_delivery_date));
                $isUrgent = (bool) $newOrder->is_urgent;
                $notifTitle = $isUrgent 
                    ? "🚨 URGENT Order Booked: Slip #{$newOrder->order_number}" 
                    : "🧵 New Order Booked: Slip #{$newOrder->order_number}";
                $notifBody = "{$customer->name} • {$qty} Suit(s) • Due: {$delivDateStr}" . ($isUrgent ? ' (URGENT)' : '');

                \App\Models\AppNotification::create([
                    'type' => 'order_booked',
                    'title' => $notifTitle,
                    'body' => $notifBody,
                    'payload' => [
                        'order_id' => $newOrder->id,
                        'slip_number' => $newOrder->order_number,
                        'customer_name' => $customer->name,
                        'suit_quantity' => $qty,
                        'delivery_date' => $newOrder->promised_delivery_date,
                        'is_urgent' => $isUrgent,
                    ],
                    'device_identifier' => $deviceIdentifier,
                ]);

                return $newOrder->fresh(['customer', 'measurementSnapshot', 'payments', 'extras']);
            });

            $synced[] = [
                'client_order_uuid' => $clientUuid,
                'status' => 'synced',
                'order' => $order,
            ];
        }

        return response()->json([
            'message' => 'Batch sync completed.',
            'results' => $synced,
        ]);
    }

    /**
     * Authoritative pull endpoint for bidirectional synchronization.
     * Returns all active customers and orders so mobile devices can synchronize state and prune deleted records.
     */
    public function pull(Request $request): JsonResponse
    {
        // 1. All active customers with standard measurement profiles
        $customers = Customer::with(['measurements'])
            ->orderBy('name', 'asc')
            ->get();

        // 2. All orders with relations
        $orders = Order::with(['customer', 'measurementSnapshot', 'payments', 'extras', 'fabricPhotos'])
            ->orderBy('promised_delivery_date', 'asc')
            ->get();

        return response()->json([
            'status' => 'success',
            'server_time' => now()->toIso8601String(),
            'customers' => $customers,
            'orders' => $orders,
        ]);
    }
}

