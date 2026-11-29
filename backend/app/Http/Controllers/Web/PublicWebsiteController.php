<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\Enquiry;
use App\Models\Order;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class PublicWebsiteController extends Controller
{
    /**
     * Customer Homepage: Brand story, 10-point fit guarantee, popular cuts, order tracking.
     */
    public function home(): View
    {
        return view('public.home');
    }

    /**
     * Bespoke Tailoring Services: Gents Shalwar Kameez, Kurta, Waistcoats, Gum Silai.
     */
    public function services(): View
    {
        return view('public.services');
    }

    /**
     * Premium Cloth & Fabric Collection: Wash & Wear, Egyptian Cotton, Latha, Karandi.
     */
    public function cloth(): View
    {
        return view('public.cloth');
    }

    /**
     * Contact, Bisma Shopping Mall Location, Opening Hours, Consultation Form.
     */
    public function contact(): View
    {
        return view('public.contact');
    }

    /**
     * Handle Customer Consultation & Booking Enquiry.
     */
    public function storeEnquiry(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'name' => 'required|string|max:120',
            'phone' => 'required|string|max:30',
            'email' => 'nullable|email|max:120',
            'suit_count' => 'required|integer|min:1|max:50',
            'message' => 'nullable|string|max:1000',
        ]);

        $enquiry = Enquiry::create([
            'name' => $validated['name'],
            'phone' => $validated['phone'],
            'email' => $validated['email'] ?? null,
            'suit_count' => $validated['suit_count'],
            'message' => $validated['message'] ?? null,
            'status' => 'new',
        ]);

        AuditLog::record(
            action: 'public.enquiry_submitted',
            entityType: 'Enquiry',
            entityId: $enquiry->id,
            newValues: [
                'name' => $enquiry->name,
                'phone' => $enquiry->phone,
                'suit_count' => $enquiry->suit_count,
            ],
            userId: null
        );

        return back()->with('success', 'Thank you! Your enquiry has been received. Our master tailor will contact you shortly via WhatsApp or call.');
    }

    /**
     * Public Order Tracking Lookup (by slip number e.g. BT-2026-00001 or 1001).
     */
    public function trackOrder(Request $request): View
    {
        $slip = trim((string) $request->input('slip_number', ''));
        $order = null;

        if (!empty($slip)) {
            // Match full slip BT-2026-XXXXX or numeric partial 1001
            $order = Order::with('items')
                ->where('order_number', $slip)
                ->orWhere('order_number', 'LIKE', "%{$slip}")
                ->first();
        }

        return view('public.track', [
            'slip' => $slip,
            'order' => $order,
        ]);
    }
}

