<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Customer;
use App\Models\CustomerMeasurement;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class WorkroomCustomerController extends Controller
{
    /**
     * Display customer directory with search and order history counts.
     */
    public function index(Request $request): View
    {
        $query = Customer::withCount('orders')
            ->with(['measurements'])
            ->orderBy('name', 'asc');

        if ($search = $request->query('search')) {
            $normalized = Customer::normalizePhone($search);
            $query->where(function ($q) use ($search, $normalized) {
                $q->where('name', 'LIKE', "%{$search}%")
                  ->orWhere('phone', 'LIKE', "%{$search}%");
                if ($normalized) {
                    $q->orWhere('phone', 'LIKE', "%{$normalized}%");
                }
            });
        }

        $customers = $query->paginate(25)->withQueryString();

        return view('workroom.customers.index', compact('customers', 'search'));
    }

    /**
     * Show customer profile and their standard measurements.
     */
    public function show($id): View
    {
        $customer = Customer::with(['measurements', 'orders.measurementSnapshot', 'orders.payments'])->findOrFail($id);
        return view('workroom.customers.show', compact('customer'));
    }

    /**
     * Update customer contact info.
     */
    public function update(Request $request, $id): RedirectResponse
    {
        $customer = Customer::findOrFail($id);
        $validated = $request->validate([
            'name' => 'required|string|max:150',
            'phone' => 'required|string|max:30',
            'alternate_phone' => 'nullable|string|max:30',
            'notes' => 'nullable|string|max:500',
        ]);

        $validated['phone'] = Customer::normalizePhone($validated['phone']);
        $oldValues = $customer->toArray();
        $customer->update($validated);

        AuditLog::record(
            action: 'workroom.customer_update',
            entityType: 'Customer',
            entityId: $customer->id,
            oldValues: $oldValues,
            newValues: $customer->toArray(),
            userId: Auth::id()
        );

        return back()->with('success', 'Customer profile updated.');
    }

    /**
     * Update customer reusable measurement profile.
     */
    public function updateMeasurements(Request $request, $id): RedirectResponse
    {
        $customer = Customer::findOrFail($id);
        $validated = $request->validate([
            'lambaai' => 'nullable|string',
            'tera' => 'nullable|string',
            'chaati' => 'nullable|string',
            'kamar' => 'nullable|string',
            'ghaer' => 'nullable|string',
            'baazu' => 'nullable|string',
            'gala' => 'nullable|string',
            'cuff_width' => 'nullable|string',
            'shalwar_length' => 'nullable|string',
            'paoncha' => 'nullable|string',
            'asan' => 'nullable|string',
            'suit_type' => 'nullable|string',
            'collar_type' => 'nullable|string',
            'cuff_style' => 'nullable|string',
            'pocket_style' => 'nullable|string',
            'daman_style' => 'nullable|string',
            'stitch_type' => 'nullable|string',
            'special_instructions' => 'nullable|string',
        ]);

        $meas = $customer->measurements()->first();
        if ($meas) {
            $meas->update($validated);
        } else {
            $customer->measurements()->create(array_merge(['profile_name' => 'Default'], $validated));
        }

        AuditLog::record(
            action: 'workroom.measurements_update',
            entityType: 'Customer',
            entityId: $customer->id,
            newValues: $validated,
            userId: Auth::id()
        );

        return back()->with('success', 'Measurement profile saved.');
    }
}

