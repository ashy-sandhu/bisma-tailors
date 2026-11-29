<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AppNotification;
use App\Models\AuditLog;
use App\Models\Customer;
use App\Models\CustomerMeasurement;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CustomerController extends Controller
{
    /**
     * Helper to locate customer by numeric ID, customer_number (e.g. CUST-0001), or phone.
     */
    protected function findCustomerByIdentifier(string $identifier): Customer
    {
        if (is_numeric($identifier)) {
            $customer = Customer::find((int) $identifier);
            if ($customer) return $customer;
        }

        $normalized = Customer::normalizePhone($identifier);
        if ($normalized) {
            $customer = Customer::where('phone', $normalized)->first();
            if ($customer) return $customer;
        }

        $customer = Customer::where('customer_number', $identifier)->first();
        if ($customer) return $customer;

        $customer = Customer::where('phone', $identifier)->first();
        if ($customer) return $customer;

        abort(404, 'Customer not found.');
    }

    /**
     * List customers with optional name/phone query and dynamic pagination.
     */
    public function index(Request $request): JsonResponse
    {
        $query = Customer::with(['measurements']);

        if ($search = $request->query('query')) {
            $normalized = Customer::normalizePhone($search);
            $query->where(function ($q) use ($search, $normalized) {
                $q->where('name', 'LIKE', "%{$search}%")
                  ->orWhere('phone', 'LIKE', "%{$search}%");
                if ($normalized) {
                    $q->orWhere('phone', 'LIKE', "%{$normalized}%");
                }
            });
        }

        $perPage = min((int) ($request->query('per_page', 500)), 1000);
        $customers = $query->orderBy('name', 'asc')->paginate($perPage);

        return response()->json($customers);
    }

    /**
     * Create customer with phone deduplication check and real-time sync notification.
     */
    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => 'required|string|max:150',
            'phone' => 'required|string|max:30',
            'alternate_phone' => 'nullable|string|max:30',
            'notes' => 'nullable|string|max:500',
            'measurements' => 'nullable|array',
        ]);

        $normalizedPhone = Customer::normalizePhone($validated['phone']);

        // Check if customer with same phone exists
        $existing = Customer::where('phone', $normalizedPhone)->first();
        if ($existing && !$request->boolean('allow_duplicate')) {
            return response()->json([
                'warning' => 'Customer with this phone number already exists.',
                'duplicate' => true,
                'existing_customer' => $existing->load('measurements'),
            ], 409);
        }

        $customer = Customer::create([
            'customer_number' => Customer::generateNextNumber(),
            'name' => $validated['name'],
            'phone' => $normalizedPhone,
            'alternate_phone' => $validated['alternate_phone'] ?? null,
            'notes' => $validated['notes'] ?? null,
            'created_by' => $request->user()->id,
        ]);

        // If initial measurements provided, create default profile
        if (!empty($validated['measurements'])) {
            $customer->measurements()->create(array_merge(
                ['profile_name' => 'Default Shalwar Kameez'],
                $validated['measurements']
            ));
        }

        AuditLog::record(
            action: 'customer.created',
            entityType: 'Customer',
            entityId: $customer->id,
            newValues: ['name' => $customer->name, 'phone' => $customer->phone],
            userId: $request->user()->id
        );

        $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');

        // Broadcast real-time notification to all other staff devices
        AppNotification::create([
            'type' => 'customer_created',
            'title' => 'New Customer Added',
            'body' => "{$customer->name} ({$customer->phone}) registered.",
            'payload' => [
                'customer_id' => $customer->id,
                'customer_number' => $customer->customer_number,
                'name' => $customer->name,
                'phone' => $customer->phone,
            ],
            'device_identifier' => $deviceIdentifier,
        ]);

        return response()->json([
            'message' => 'Customer registered successfully.',
            'customer' => $customer->load('measurements'),
        ], 201);
    }

    /**
     * Show single customer with profile and past orders.
     */
    public function show($identifier): JsonResponse
    {
        $customer = $this->findCustomerByIdentifier((string) $identifier);
        $customer->load(['measurements', 'orders.measurementSnapshot', 'orders.payments']);

        return response()->json([
            'customer' => $customer,
        ]);
    }

    /**
     * Update customer contact info.
     */
    public function update(Request $request, $identifier): JsonResponse
    {
        $customer = $this->findCustomerByIdentifier((string) $identifier);

        $validated = $request->validate([
            'name' => 'sometimes|required|string|max:150',
            'phone' => 'sometimes|required|string|max:30',
            'alternate_phone' => 'nullable|string|max:30',
            'notes' => 'nullable|string|max:500',
        ]);

        if (isset($validated['phone'])) {
            $validated['phone'] = Customer::normalizePhone($validated['phone']);
        }

        $oldValues = $customer->toArray();
        $customer->update($validated);

        AuditLog::record(
            action: 'customer.updated',
            entityType: 'Customer',
            entityId: $customer->id,
            oldValues: $oldValues,
            newValues: $customer->toArray(),
            userId: $request->user()->id
        );

        $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');

        AppNotification::create([
            'type' => 'customer_updated',
            'title' => 'Customer Updated',
            'body' => "Profile updated for {$customer->name}.",
            'payload' => [
                'customer_id' => $customer->id,
                'customer_number' => $customer->customer_number,
                'name' => $customer->name,
                'phone' => $customer->phone,
            ],
            'device_identifier' => $deviceIdentifier,
        ]);

        return response()->json([
            'message' => 'Customer profile updated.',
            'customer' => $customer->fresh('measurements'),
        ]);
    }

    /**
     * Update customer reusable measurement profile with instant multi-device notification.
     */
    public function updateMeasurements(Request $request, $identifier): JsonResponse
    {
        $customer = $this->findCustomerByIdentifier((string) $identifier);

        $validated = $request->validate([
            'profile_name' => 'nullable|string',
            'garment_type' => 'nullable|string',
            'lambaai' => 'nullable|string',
            'tera' => 'nullable|string',
            'chaati' => 'nullable|string',
            'kamar' => 'nullable|string',
            'ghaer' => 'nullable|string',
            'baazu' => 'nullable|string',
            'gala' => 'nullable|string',
            'cuff_width' => 'nullable|string',
            'cuff_length' => 'nullable|string',
            'shalwar_length' => 'nullable|string',
            'shalwar_width' => 'nullable|string',
            'paoncha' => 'nullable|string',
            'asan' => 'nullable|string',
            'ban_patti' => 'nullable|string',
            'extra_measurement' => 'nullable|string',
            'suit_type' => 'nullable|string',
            'collar_type' => 'nullable|string',
            'cuff_style' => 'nullable|string',
            'pocket_style' => 'nullable|string',
            'daman_style' => 'nullable|string',
            'stitch_type' => 'nullable|string',
            'special_instructions' => 'nullable|string',
        ]);

        $measurement = $customer->measurements()->first();
        if ($measurement) {
            $measurement->update($validated);
        } else {
            $measurement = $customer->measurements()->create(array_merge(
                ['profile_name' => 'Standard Gents'],
                $validated
            ));
        }

        AuditLog::record(
            action: 'customer.measurements_updated',
            entityType: 'CustomerMeasurement',
            entityId: $measurement->id,
            newValues: $validated,
            userId: $request->user()->id
        );

        $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');

        AppNotification::create([
            'type' => 'customer_updated',
            'title' => 'Measurements Updated',
            'body' => "Measurements updated for {$customer->name}.",
            'payload' => [
                'customer_id' => $customer->id,
                'customer_number' => $customer->customer_number,
                'phone' => $customer->phone,
            ],
            'device_identifier' => $deviceIdentifier,
        ]);

        return response()->json([
            'message' => 'Measurement profile updated.',
            'measurements' => $measurement,
        ]);
    }

    /**
     * Soft-delete customer, remove their measurement profile, and broadcast deletion to all devices.
     */
    public function destroy(Request $request, $identifier): JsonResponse
    {
        $customer = $this->findCustomerByIdentifier((string) $identifier);

        $oldValues = $customer->toArray();
        $phone = $customer->phone;
        $custNumber = $customer->customer_number;
        $custId = $customer->id;

        // Cascade delete measurements
        $customer->measurements()->delete();
        $customer->delete(); // Soft delete

        AuditLog::record(
            action: 'customer.deleted',
            entityType: 'Customer',
            entityId: $custId,
            oldValues: $oldValues,
            newValues: null,
            userId: $request->user()->id
        );

        $deviceIdentifier = $request->header('X-Device-Identifier') ?? $request->input('device_identifier');

        AppNotification::create([
            'type' => 'customer_deleted',
            'title' => 'Customer Deleted',
            'body' => "Customer #{$custNumber} deleted.",
            'payload' => [
                'customer_id' => $custId,
                'customer_number' => $custNumber,
                'phone' => $phone,
            ],
            'device_identifier' => $deviceIdentifier,
        ]);

        return response()->json([
            'message' => 'Customer deleted successfully.',
            'customer_id' => $custId,
            'phone' => $phone,
        ]);
    }
}
