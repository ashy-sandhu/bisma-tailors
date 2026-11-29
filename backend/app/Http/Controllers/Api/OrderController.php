<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Customer;
use App\Models\Delivery;
use App\Models\FabricPhoto;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class OrderController extends Controller
{
    /**
     * List orders with filtering and search.
     */
    public function index(Request $request): JsonResponse
    {
        $query = Order::with(['customer', 'measurementSnapshot', 'payments', 'extras', 'fabricPhotos'])
            ->orderBy('promised_delivery_date', 'asc');

        // Status Filter
        if ($status = $request->query('status')) {
            $query->where('status', $status);
        }

        // Date / Workflow Filter
        $today = now()->toDateString();
        $filter = $request->query('filter');

        if ($filter === 'today') {
            $query->where('promised_delivery_date', $today)
                  ->where('status', '!=', 'delivered');
        } elseif ($filter === 'overdue') {
            $query->where('promised_delivery_date', '<', $today)
                  ->where('status', '!=', 'delivered');
        } elseif ($filter === 'upcoming') {
            $query->where('promised_delivery_date', '>', $today)
                  ->where('promised_delivery_date', '<=', now()->addDays(7)->toDateString())
                  ->where('status', '!=', 'delivered');
        } elseif ($filter === 'delivered') {
            $query->where('status', 'delivered');
        }

        // Search query
        if ($search = $request->query('query')) {
            $query->where(function ($q) use ($search) {
                $q->where('order_number', 'LIKE', "%{$search}%")
                  ->orWhereHas('customer', function ($cq) use ($search) {
                      $cq->where('name', 'LIKE', "%{$search}%")
                         ->orWhere('phone', 'LIKE', "%{$search}%");
                  });
            });
        }

        $perPage = min((int) $request->query('per_page', 25), 500);
        $orders = $query->paginate($perPage);

        return response()->json($orders);
    }

    /**
     * Store new order intake with atomic measurement snapshot and advance payment.
     */
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'client_order_uuid' => 'nullable|string|max:100',
            'customer_id' => 'nullable|exists:customers,id',
            'customer_data' => 'nullable|array',
            'suit_quantity' => 'required|integer|min:1',
            'unit_price' => 'required|numeric|min:0',
            'order_date' => 'nullable|date',
            'promised_delivery_date' => 'required|date',
            'special_instructions' => 'nullable|string|max:1000',
            'is_urgent' => 'nullable|boolean',
            'order_source' => 'nullable|string|in:mall,outside',
            'extra_amount' => 'nullable|numeric|min:0',
            'extras' => 'nullable|array',
            'measurements' => 'required|array',
            'advance_payment' => 'nullable|numeric|min:0',
            'payment_method' => 'nullable|string|max:50',
            'payment_uuid' => 'nullable|string|max:100',
        ]);

        // Idempotency check: if client UUID already registered, return existing record
        if (!empty($validated['client_order_uuid'])) {
            $existing = Order::with(['customer', 'measurementSnapshot', 'payments', 'extras'])
                ->where('client_order_uuid', $validated['client_order_uuid'])
                ->first();
            if ($existing) {
                return response()->json([
                    'message' => 'Order already processed (idempotent submission).',
                    'order' => $existing,
                ], 200);
            }
        }

        return DB::transaction(function () use ($request, $validated) {
            // 1. Resolve Customer
            $customer = null;
            if (!empty($validated['customer_id'])) {
                $customer = Customer::findOrFail($validated['customer_id']);
            } elseif (!empty($validated['customer_data'])) {
                $phone = Customer::normalizePhone($validated['customer_data']['phone'] ?? '');
                $customer = Customer::firstOrCreate(
                    ['phone' => $phone],
                    [
                        'customer_number' => Customer::generateNextNumber(),
                        'name' => $validated['customer_data']['name'] ?? 'Walk-in Customer',
                        'alternate_phone' => $validated['customer_data']['alternate_phone'] ?? null,
                        'created_by' => $request->user()->id,
                    ]
                );
            } else {
                return response()->json(['error' => 'A customer must be specified or created.'], 422);
            }

            // 2. Compute Financial Totals
            $qty = (int) $validated['suit_quantity'];
            $rate = (float) $validated['unit_price'];
            $extraAmount = (float) ($validated['extra_amount'] ?? 0.0);
            $extrasList = $validated['extras'] ?? [];
            if (empty($extraAmount) && !empty($extrasList)) {
                foreach ($extrasList as $ex) {
                    $extraAmount += (float) ($ex['price'] ?? 0.0);
                }
            }
            $totalAmount = ($rate * $qty) + $extraAmount;
            $advance = (float) ($validated['advance_payment'] ?? 0.0);
            $initialBalance = max(0.0, $totalAmount - $advance);

            // 3. Create Server Order
            $order = Order::create([
                'order_number' => Order::generateNextOrderNumber(),
                'client_order_uuid' => $validated['client_order_uuid'] ?? (string) Str::uuid(),
                'customer_id' => $customer->id,
                'user_id' => $request->user()->id,
                'suit_quantity' => $qty,
                'unit_price' => $rate,
                'extra_amount' => $extraAmount,
                'total_amount' => $totalAmount,
                'total_paid' => $advance,
                'balance_due' => $initialBalance,
                'status' => 'received',
                'stitch_type' => $validated['measurements']['stitch_type'] ?? 'Single Silai',
                'order_source' => $validated['order_source'] ?? 'mall',
                'is_urgent' => (bool) ($validated['is_urgent'] ?? false),
                'order_date' => $validated['order_date'] ?? now()->toDateString(),
                'promised_delivery_date' => $validated['promised_delivery_date'],
                'special_instructions' => $validated['special_instructions'] ?? null,
                'version' => 1,
            ]);

            // Save itemized extras if provided
            if (!empty($extrasList)) {
                foreach ($extrasList as $ex) {
                    if (!empty($ex['item_name'])) {
                        $order->extras()->create([
                            'item_name' => $ex['item_name'],
                            'price' => (float) ($ex['price'] ?? 0.0),
                        ]);
                    }
                }
            }

            // 4. Create Individual Garment Items
            for ($i = 1; $i <= $qty; $i++) {
                $order->items()->create([
                    'item_index' => $i,
                    'item_title' => "Gents Shalwar Kameez #{$i}",
                    'garment_type' => 'shalwar_kameez',
                    'status' => 'received',
                    'unit_price' => $rate,
                ]);
            }

            // 5. Store Immutable Measurement Snapshot
            $order->measurementSnapshot()->create(array_merge(
                ['suit_type' => 'Shalwar Kameez'],
                $validated['measurements']
            ));

            // Also update/seed customer standard profile if customer has none
            if ($customer->measurements()->count() === 0) {
                $customer->measurements()->create(array_merge(
                    ['profile_name' => 'Default Profile'],
                    $validated['measurements']
                ));
            }

            // 6. Record Initial Advance Payment in Append-Only Ledger
            if ($advance > 0) {
                Payment::create([
                    'uuid' => $validated['payment_uuid'] ?? (string) Str::uuid(),
                    'order_id' => $order->id,
                    'amount' => $advance,
                    'payment_method' => $validated['payment_method'] ?? 'cash',
                    'payment_type' => 'advance',
                    'reference_note' => 'Initial booking advance',
                    'received_by' => $request->user()->id,
                ]);
            }

            // 7. Initial Status History
            $order->statusHistory()->create([
                'previous_status' => null,
                'new_status' => 'received',
                'changed_by' => $request->user()->id,
                'notes' => 'New suit intake registered.',
            ]);

            // 8. Audit Log
            AuditLog::record(
                action: 'order.created',
                entityType: 'Order',
                entityId: $order->id,
                newValues: [
                    'order_number' => $order->order_number,
                    'total_amount' => $order->total_amount,
                    'advance' => $advance,
                ],
                userId: $request->user()->id
            );

            // 9. Dispatch Multi-Device Notification
            $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');
            $delivDateStr = date('d-M-Y', strtotime($order->promised_delivery_date));
            $isUrgent = (bool) $order->is_urgent;
            $notifTitle = $isUrgent 
                ? "🚨 URGENT Order Booked: Slip #{$order->order_number}" 
                : "🧵 New Order Booked: Slip #{$order->order_number}";
            $notifBody = "{$customer->name} • {$qty} Suit(s) • Due: {$delivDateStr}" . ($isUrgent ? ' (URGENT)' : '');

            \App\Models\AppNotification::create([
                'type' => 'order_booked',
                'title' => $notifTitle,
                'body' => $notifBody,
                'payload' => [
                    'order_id' => $order->id,
                    'slip_number' => $order->order_number,
                    'customer_name' => $customer->name,
                    'suit_quantity' => $qty,
                    'delivery_date' => $order->promised_delivery_date,
                    'is_urgent' => $isUrgent,
                ],
                'device_identifier' => $deviceIdentifier,
            ]);

            return response()->json([
                'message' => 'Order slip saved successfully.',
                'order' => $order->fresh(['customer', 'measurementSnapshot', 'items', 'payments', 'statusHistory', 'extras']),
            ], 201);
        });
    }

    /**
     * Resolve order by UUID, order_number (slip number), or integer ID.
     */
    protected function resolveOrder(Request $request, $id): ?Order
    {
        $uuid = $request->input('client_order_uuid') ?? $request->input('uuid');
        $slip = $request->input('slip_number') ?? $request->input('order_number');

        if ($uuid) {
            $order = Order::where('client_order_uuid', $uuid)->first();
            if ($order) return $order;
        }

        if ($slip) {
            $cleanInputSlip = trim((string) $slip);
            $digitsOnly = preg_replace('/[^0-9]/', '', $cleanInputSlip);
            $order = Order::where('order_number', $cleanInputSlip)
                ->orWhere('order_number', 'BT-' . $cleanInputSlip)
                ->orWhere('order_number', 'BT-' . $digitsOnly)
                ->first();
            if ($order) return $order;
        }

        // Try route parameter $id as UUID or slip number
        $rawId = trim((string) $id);
        $cleanId = str_ireplace('BT-', '', $rawId);
        $digits = preg_replace('/[^0-9]/', '', $rawId);

        $order = Order::where('client_order_uuid', $rawId)
            ->orWhere('order_number', $rawId)
            ->orWhere('order_number', 'BT-' . $cleanId)
            ->orWhere('order_number', $cleanId)
            ->orWhere('order_number', 'BT-' . $digits)
            ->first();

        if ($order) return $order;

        if (is_numeric($rawId) && (int) $rawId > 0) {
            return Order::find((int) $rawId);
        }

        return null;
    }

    /**
     * Show single order with all relationships.
     */
    public function show(Request $request, $id): JsonResponse
    {
        $order = $this->resolveOrder($request, $id);
        if (!$order) {
            return response()->json(['error' => "Order not found for identifier: {$id}"], 404);
        }

        $order->loadMissing([
            'customer.measurements',
            'items',
            'measurementSnapshot',
            'statusHistory.changer',
            'payments.receiver',
            'deliveries.deliverer',
            'fabricPhotos',
            'extras',
        ]);

        return response()->json(['order' => $order]);
    }

    /**
     * Transition order workflow status.
     */
    public function updateStatus(Request $request, $id): JsonResponse
    {
        $order = $this->resolveOrder($request, $id);
        if (!$order) {
            return response()->json(['error' => "Order not found for identifier: {$id}"], 404);
        }

        // Normalize raw status string
        $rawStatus = strtolower(trim((string) $request->input('status', '')));
        $rawStatus = str_replace([' ', '-'], '_', $rawStatus);

        $normalizedStatus = match ($rawStatus) {
            'in_stitching', 'stitching' => 'stitching',
            'ready_for_pickup', 'ready' => 'ready',
            'cutting' => 'cutting',
            'delivered' => 'delivered',
            'cancelled' => 'cancelled',
            'received' => 'received',
            default => null,
        };

        if (!$normalizedStatus) {
            return response()->json([
                'error' => "Invalid status: {$request->input('status')}. Supported: received, cutting, stitching, ready, delivered, cancelled",
            ], 422);
        }

        $validated = $request->validate([
            'notes' => 'nullable|string|max:500',
            'version' => 'nullable|integer',
        ]);

        // Optimistic Concurrency Check
        if (isset($validated['version']) && $order->version !== (int) $validated['version']) {
            return response()->json([
                'error' => 'Conflict: This order has been updated by another user. Please refresh and try again.',
                'current_version' => $order->version,
            ], 409);
        }

        $userId = $request->user()?->id;
        $order->transitionStatus($normalizedStatus, $userId, $validated['notes'] ?? null);
        $order->increment('version');

        if ($userId) {
            AuditLog::record(
                action: 'order.status_changed',
                entityType: 'Order',
                entityId: $order->id,
                newValues: ['status' => $normalizedStatus, 'notes' => $validated['notes'] ?? null],
                userId: $userId
            );
        }

        return response()->json([
            'message' => "Order status updated to {$normalizedStatus}.",
            'order' => $order->fresh(['statusHistory']),
        ]);
    }

    /**
     * Append a payment entry to the financial ledger.
     */
    public function recordPayment(Request $request, $id): JsonResponse
    {
        $order = $this->resolveOrder($request, $id) ?? Order::findOrFail($id);

        $validated = $request->validate([
            'amount' => 'required|numeric|min:0.01',
            'payment_method' => 'nullable|in:cash,bank_transfer,jazzcash,easypaisa,card',
            'payment_type' => 'nullable|in:advance,interim,final_settlement,reversal',
            'reference_note' => 'nullable|string|max:255',
            'uuid' => 'nullable|string|max:100',
        ]);

        $payment = Payment::create([
            'uuid' => $validated['uuid'] ?? (string) Str::uuid(),
            'order_id' => $order->id,
            'amount' => $validated['amount'],
            'payment_method' => $validated['payment_method'] ?? 'cash',
            'payment_type' => $validated['payment_type'] ?? 'interim',
            'reference_note' => $validated['reference_note'] ?? null,
            'received_by' => $request->user()->id,
        ]);

        AuditLog::record(
            action: 'payment.received',
            entityType: 'Payment',
            entityId: $payment->id,
            newValues: [
                'order_id' => $order->id,
                'amount' => $payment->amount,
                'method' => $payment->payment_method,
            ],
            userId: $request->user()->id
        );

        return response()->json([
            'message' => 'Payment recorded successfully.',
            'payment' => $payment,
            'order' => $order->fresh(['payments']),
        ], 201);
    }

    /**
     * Mark order as delivered.
     */
    public function markDelivered(Request $request, $id): JsonResponse
    {
        $order = $this->resolveOrder($request, $id) ?? Order::findOrFail($id);

        $validated = $request->validate([
            'notes' => 'nullable|string|max:500',
            'settle_balance' => 'nullable|boolean',
            'payment_method' => 'nullable|string|max:50',
        ]);

        return DB::transaction(function () use ($request, $order, $validated) {
            // If outstanding balance is being settled at delivery time
            if (!empty($validated['settle_balance']) && (float) $order->balance_due > 0) {
                Payment::create([
                    'uuid' => (string) Str::uuid(),
                    'order_id' => $order->id,
                    'amount' => $order->balance_due,
                    'payment_method' => $validated['payment_method'] ?? 'cash',
                    'payment_type' => 'final_settlement',
                    'reference_note' => 'Full balance settlement upon delivery',
                    'received_by' => $request->user()->id,
                ]);
            }

            Delivery::create([
                'order_id' => $order->id,
                'delivered_by' => $request->user()->id,
                'customer_acknowledged' => true,
                'notes' => $validated['notes'] ?? null,
                'delivered_at' => now(),
            ]);

            $order->transitionStatus('delivered', $request->user()->id, 'Garment delivered to customer.');
            $order->increment('version');

            AuditLog::record(
                action: 'order.delivered',
                entityType: 'Order',
                entityId: $order->id,
                newValues: ['delivered_at' => now()->toIso8601String()],
                userId: $request->user()->id
            );

            return response()->json([
                'message' => 'Order marked as delivered.',
                'order' => $order->fresh(['deliveries', 'payments', 'statusHistory']),
            ]);
        });
    }

    /**
     * Update order details (Super User / Manager / Owner).
     */
    public function update(Request $request, $id): JsonResponse
    {
        if (!$request->user()->isOwner() && !$request->user()->isManager() && !$request->user()->hasPermission('orders.edit')) {
            return response()->json(['message' => 'Unauthorized. Super user access or orders.edit permission required.'], 403);
        }

        $order = $this->resolveOrder($request, $id);
        if (!$order) {
            return response()->json(['error' => "Order not found for identifier: {$id}"], 404);
        }

        $validated = $request->validate([
            'customer_name' => 'nullable|string|max:150',
            'customer_phone' => 'nullable|string|max:50',
            'suit_quantity' => 'nullable|integer|min:1',
            'unit_price' => 'nullable|numeric|min:0',
            'extra_amount' => 'nullable|numeric|min:0',
            'extras' => 'nullable|array',
            'order_source' => 'nullable|string|in:mall,outside',
            'is_urgent' => 'nullable|boolean',
            'promised_delivery_date' => 'nullable|date',
            'special_instructions' => 'nullable|string|max:1000',
            'stitch_type' => 'nullable|string|max:50',
            'status' => 'nullable|string',
            'measurements' => 'nullable|array',
        ]);

        return DB::transaction(function () use ($request, $order, $validated) {
            // Update customer name/phone if changed
            if (!empty($validated['customer_name']) || !empty($validated['customer_phone'])) {
                $cust = $order->customer;
                if ($cust) {
                    if (!empty($validated['customer_name'])) {
                        $cust->name = trim($validated['customer_name']);
                    }
                    if (!empty($validated['customer_phone'])) {
                        $cust->phone = Customer::normalizePhone($validated['customer_phone']);
                    }
                    $cust->save();
                }
            }

            // Recalculate totals
            $qty = isset($validated['suit_quantity']) ? (int) $validated['suit_quantity'] : $order->suit_quantity;
            $rate = isset($validated['unit_price']) ? (float) $validated['unit_price'] : (float) $order->unit_price;
            
            $extrasList = $validated['extras'] ?? null;
            $extraAmount = isset($validated['extra_amount']) ? (float) $validated['extra_amount'] : (float) $order->extra_amount;
            if ($extrasList !== null) {
                $calcExtra = 0.0;
                foreach ($extrasList as $ex) {
                    $calcExtra += (float) ($ex['price'] ?? 0.0);
                }
                $extraAmount = $calcExtra;
            }

            $total = ($qty * $rate) + $extraAmount;
            $totalPaid = (float) $order->total_paid;
            $balance = max(0.0, $total - $totalPaid);

            // Update main order record
            $order->suit_quantity = $qty;
            $order->unit_price = $rate;
            $order->extra_amount = $extraAmount;
            $order->total_amount = $total;
            $order->balance_due = $balance;

            if (isset($validated['order_source'])) {
                $order->order_source = $validated['order_source'];
            }
            if (isset($validated['is_urgent'])) {
                $order->is_urgent = (bool) $validated['is_urgent'];
            }
            if (!empty($validated['promised_delivery_date'])) {
                $order->promised_delivery_date = $validated['promised_delivery_date'];
            }
            if (array_key_exists('special_instructions', $validated)) {
                $order->special_instructions = $validated['special_instructions'];
            }
            if (!empty($validated['stitch_type'])) {
                $order->stitch_type = $validated['stitch_type'];
            }
            if (!empty($validated['status'])) {
                $statusInput = strtolower(trim((string) $validated['status']));
                $statusInput = str_replace([' ', '-'], '_', $statusInput);
                $order->status = match ($statusInput) {
                    'cutting' => 'cutting',
                    'stitching', 'in_stitching' => 'stitching',
                    'ready', 'ready_for_pickup' => 'ready',
                    'delivered' => 'delivered',
                    default => 'received',
                };
            }
            $order->increment('version');
            $order->save();

            // Replace itemized extras if passed
            if ($extrasList !== null) {
                $order->extras()->delete();
                foreach ($extrasList as $ex) {
                    if (!empty($ex['item_name'])) {
                        $order->extras()->create([
                            'item_name' => $ex['item_name'],
                            'price' => (float) ($ex['price'] ?? 0.0),
                        ]);
                    }
                }
            }

            // Update measurement snapshot if passed
            if (!empty($validated['measurements'])) {
                $snapshot = $order->measurementSnapshot;
                if ($snapshot) {
                    $snapshot->update($validated['measurements']);
                } else {
                    $order->measurementSnapshot()->create(array_merge(
                        ['suit_type' => 'Shalwar Kameez'],
                        $validated['measurements']
                    ));
                }
            }

            AuditLog::record(
                action: 'order.updated',
                entityType: 'Order',
                entityId: $order->id,
                newValues: [
                    'order_number' => $order->order_number,
                    'total_amount' => $order->total_amount,
                    'suit_quantity' => $order->suit_quantity,
                    'updated_by' => $request->user()->name,
                ],
                userId: $request->user()->id
            );

            // Broadcast real-time update notification
            $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');
            \App\Models\AppNotification::create([
                'type' => 'order_updated',
                'title' => "Order #{$order->order_number} Updated",
                'body' => "Order details for {$order->customer?->name} updated by {$request->user()->name}.",
                'payload' => [
                    'order_id' => $order->id,
                    'client_order_uuid' => $order->client_order_uuid,
                    'slip_number' => $order->order_number,
                ],
                'device_identifier' => $deviceIdentifier,
            ]);

            return response()->json([
                'message' => 'Order updated successfully.',
                'order' => $order->fresh(['customer', 'measurementSnapshot', 'payments', 'extras', 'fabricPhotos']),
            ]);
        });
    }

    /**
     * Delete order (Super User / Owner / Admin only).
     */
    public function destroy(Request $request, $id): JsonResponse
    {
        if (!$request->user()->isOwner() && !$request->user()->isManager() && !$request->user()->hasPermission('orders.delete')) {
            return response()->json(['message' => 'Unauthorized. Super user access or orders.delete permission required.'], 403);
        }

        $order = $this->resolveOrder($request, $id);
        if (!$order) {
            return response()->json(['error' => "Order not found for identifier: {$id}"], 404);
        }

        return DB::transaction(function () use ($request, $order) {
            $orderId = $order->id;
            $uuid = $order->client_order_uuid;
            $slip = $order->order_number;

            AuditLog::record(
                action: 'order.deleted',
                entityType: 'Order',
                entityId: $orderId,
                newValues: [
                    'order_number' => $slip,
                    'client_order_uuid' => $uuid,
                    'deleted_by' => $request->user()->name,
                ],
                userId: $request->user()->id
            );

            // Broadcast real-time deletion notification to all other staff devices
            $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');
            \App\Models\AppNotification::create([
                'type' => 'order_deleted',
                'title' => "Order #{$slip} Deleted",
                'body' => "Order slip #{$slip} has been deleted by {$request->user()->name}.",
                'payload' => [
                    'order_id' => $orderId,
                    'client_order_uuid' => $uuid,
                    'slip_number' => $slip,
                ],
                'device_identifier' => $deviceIdentifier,
            ]);

            // Delete fabric photo files if any
            foreach ($order->fabricPhotos as $photo) {
                if (!empty($photo->file_path)) {
                    \Illuminate\Support\Facades\Storage::disk('public')->delete($photo->file_path);
                }
            }

            // Delete order relations and record
            $order->extras()->delete();
            $order->measurementSnapshot()?->delete();
            $order->fabricPhotos()->delete();
            $order->statusHistory()->delete();
            $order->payments()->delete();
            $order->forceDelete();

            return response()->json([
                'message' => "Order #{$slip} deleted successfully.",
                'order_id' => $orderId,
                'client_order_uuid' => $uuid,
                'slip_number' => $slip,
            ]);
        });
    }

    /**
     * Upload fabric sample photo for an order.
     */
    public function uploadPhoto(Request $request, $id): JsonResponse
    {
        $order = $this->resolveOrder($request, $id);
        if (!$order) {
            return response()->json(['error' => "Order not found for identifier: {$id}"], 404);
        }

        $request->validate([
            'photo' => 'required|file|max:15360',
        ]);

        $file = $request->file('photo');
        $extension = $file->getClientOriginalExtension() ?: 'jpg';
        $filename = sprintf('order_%d_%s.%s', $order->id, Str::uuid(), $extension);
        $path = $file->storeAs('fabric_photos', $filename, 'public');

        $fabricPhoto = FabricPhoto::create([
            'order_id' => $order->id,
            'file_path' => $path,
            'file_name' => $file->getClientOriginalName(),
            'mime_type' => $file->getMimeType() ?: 'image/jpeg',
            'file_size' => $file->getSize() ?: 0,
            'created_at' => now(),
        ]);

        // Broadcast real-time photo upload notification to other staff devices
        $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');
        \App\Models\AppNotification::create([
            'type' => 'order_updated',
            'title' => '📷 Fabric Sample Added',
            'body' => "Photo added to Slip #{$order->order_number} ({$order->customer?->name})",
            'payload' => [
                'order_id' => $order->id,
                'slip_number' => $order->order_number,
                'photo_url' => $fabricPhoto->url,
            ],
            'device_identifier' => $deviceIdentifier,
        ]);

        return response()->json([
            'message' => 'Fabric sample photo uploaded successfully.',
            'photo' => $fabricPhoto,
            'order' => $order->fresh(['fabricPhotos']),
        ], 201);
    }
}

