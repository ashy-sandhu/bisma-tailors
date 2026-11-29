<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\Enquiry;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Str;
use Tests\TestCase;

class PublicWebsiteTest extends TestCase
{
    protected string $publicDomain;
    protected string $workroomDomain;
    protected User $owner;

    protected function setUp(): void
    {
        parent::setUp();
        $this->publicDomain = config('domains.public', 'tailors.bismamall.com');
        $this->workroomDomain = config('domains.workroom', 'workroom.tailors.bismamall.com');
        $this->owner = User::where('phone', '0308910018')->first();
    }

    public function test_public_website_pages_render_successfully(): void
    {
        // 1. Home
        $homeResp = $this->get("http://{$this->publicDomain}/");
        $homeResp->assertStatus(200);
        $homeResp->assertSee('BISMA TAILORS');
        $homeResp->assertSee('10-Point Master Fit Guarantee');
        $homeResp->assertSee('Bisma Shopping Mall');

        // 2. Services
        $servicesResp = $this->get("http://{$this->publicDomain}/services");
        $servicesResp->assertStatus(200);
        $servicesResp->assertSee('Bespoke Tailoring Services');
        $servicesResp->assertSee('Gum Silai');

        // 3. Cloth & Fabrics
        $clothResp = $this->get("http://{$this->publicDomain}/cloth-collection");
        $clothResp->assertStatus(200);
        $clothResp->assertSee('Fine Cloth & Fabrics', false);
        $clothResp->assertSee('Egyptian & Giza Cotton', false);

        // 4. Contact & Location
        $contactResp = $this->get("http://{$this->publicDomain}/contact");
        $contactResp->assertStatus(200);
        $contactResp->assertSee('Visit Bisma Tailors');
        $contactResp->assertSee('0308-910018');
    }

    public function test_customer_enquiry_submission_and_storage(): void
    {
        $payload = [
            'name' => 'Waqas Ahmed',
            'phone' => '03215551234',
            'email' => 'waqas@example.com',
            'suit_count' => 3,
            'message' => 'Need 3 Shalwar Kameez stitched for wedding next week.',
        ];

        $response = $this->post("http://{$this->publicDomain}/enquire", $payload);

        $response->assertSessionHas('success');
        $response->assertRedirect();

        $this->assertDatabaseHas('enquiries', [
            'name' => 'Waqas Ahmed',
            'phone' => '03215551234',
            'suit_count' => 3,
            'status' => 'new',
        ]);

        $this->assertDatabaseHas('audit_logs', [
            'action' => 'public.enquiry_submitted',
            'entity_type' => 'Enquiry',
        ]);
    }

    public function test_order_tracking_with_valid_and_invalid_slip(): void
    {
        // 1. Seed a test order
        $customer = Customer::create([
            'customer_number' => Customer::generateNextNumber(),
            'name' => 'Tracking Test Customer',
            'phone' => '0333' . rand(1000000, 9999999),
            'created_by' => $this->owner->id,
        ]);

        $order = Order::create([
            'order_number' => Order::generateNextOrderNumber(),
            'client_order_uuid' => (string) Str::uuid(),
            'customer_id' => $customer->id,
            'user_id' => $this->owner->id,
            'suit_quantity' => 2,
            'unit_price' => 1200.00,
            'total_amount' => 2400.00,
            'total_paid' => 1200.00,
            'balance_due' => 1200.00,
            'status' => 'ready',
            'order_date' => now()->toDateString(),
            'promised_delivery_date' => now()->addDay()->toDateString(),
            'version' => 1,
        ]);

        // 2. Query valid slip number
        $trackResp = $this->get("http://{$this->publicDomain}/track?slip_number={$order->order_number}");
        $trackResp->assertStatus(200);
        $trackResp->assertSee($order->order_number);
        $trackResp->assertSee('Ready for Pickup');
        $trackResp->assertSee('ready for trial & collection', false);

        // 3. Query invalid slip number
        $invalidResp = $this->get("http://{$this->publicDomain}/track?slip_number=BT-NONEXISTENT");
        $invalidResp->assertStatus(200);
        $invalidResp->assertSee('Order Slip Not Found');
    }

    public function test_workroom_operator_can_view_and_manage_enquiry(): void
    {
        $enquiry = Enquiry::create([
            'name' => 'Khurram Shehzad',
            'phone' => '03019876543',
            'suit_count' => 2,
            'message' => 'Looking for wash & wear suits.',
            'status' => 'new',
        ]);

        // 1. Operator views web enquiries in workroom portal
        $listResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/enquiries");
        $listResp->assertStatus(200);
        $listResp->assertSee('Website Consultation Enquiries');
        $listResp->assertSee('Khurram Shehzad');
        $listResp->assertSee('03019876543');

        // 2. Operator updates status to contacted
        $updateResp = $this->actingAs($this->owner)->patch("http://{$this->workroomDomain}/enquiries/{$enquiry->id}/status", [
            'status' => 'contacted',
        ]);
        $updateResp->assertRedirect();

        $this->assertEquals('contacted', $enquiry->fresh()->status);
    }
}

