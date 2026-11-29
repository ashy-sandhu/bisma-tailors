<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Str;
use Tests\TestCase;

class WorkroomPortalTest extends TestCase
{
    protected User $owner;
    protected string $workroomDomain;

    protected function setUp(): void
    {
        parent::setUp();
        $this->owner = User::where('phone', '0308910018')->first();
        $this->workroomDomain = config('domains.workroom', 'workroom.tailors.bismamall.com');
    }

    public function test_guest_is_redirected_to_login(): void
    {
        $response = $this->get("http://{$this->workroomDomain}/");
        $response->assertRedirect("http://{$this->workroomDomain}/login");
    }

    public function test_staff_login_and_session_authentication(): void
    {
        $response = $this->post("http://{$this->workroomDomain}/login", [
            'login' => '0308910018',
            'password' => 'bisma123',
        ]);

        $response->assertRedirect("http://{$this->workroomDomain}");
        $this->assertAuthenticatedAs($this->owner);
    }

    public function test_dashboard_renders_with_noindex_and_kpis(): void
    {
        $response = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/");

        $response->assertStatus(200);
        $response->assertSee('<meta name="robots" content="noindex, nofollow">', false);
        $response->assertSee('WORKROOM');
        $response->assertSee('Due Today');
        $response->assertSee('In Stitching');
    }

    public function test_orders_directory_and_detail_management(): void
    {
        // 1. Create a test customer and order
        $customer = Customer::create([
            'customer_number' => Customer::generateNextNumber(),
            'name' => 'Workroom Test Customer ' . rand(100, 999),
            'phone' => '0345' . rand(1000000, 9999999),
            'created_by' => $this->owner->id,
        ]);

        $order = Order::create([
            'order_number' => Order::generateNextOrderNumber(),
            'client_order_uuid' => (string) Str::uuid(),
            'customer_id' => $customer->id,
            'user_id' => $this->owner->id,
            'suit_quantity' => 2,
            'unit_price' => 1400.00,
            'total_amount' => 2800.00,
            'total_paid' => 1000.00,
            'balance_due' => 1800.00,
            'status' => 'received',
            'order_date' => now()->toDateString(),
            'promised_delivery_date' => now()->addDays(2)->toDateString(),
            'version' => 1,
        ]);

        $order->payments()->create([
            'amount' => 1000.00,
            'payment_method' => 'cash',
            'payment_type' => 'advance',
            'received_by' => $this->owner->id,
        ]);

        $order->measurementSnapshot()->create([
            'lambaai' => '40',
            'tera' => '18',
            'chaati' => '42',
            'collar_type' => 'Ban',
        ]);

        // 2. View Orders directory
        $indexResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/orders");
        $indexResp->assertStatus(200);
        $indexResp->assertSee($order->order_number);
        $indexResp->assertSee($customer->name);

        // 3. View Order Details
        $showResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/orders/{$order->id}");
        $showResp->assertStatus(200);
        $showResp->assertSee($order->order_number);
        $showResp->assertSee('Order Measurements Snapshot (Inches)');
        $showResp->assertSee('40"', false);

        // 4. Update Status to Stitching
        $statusResp = $this->actingAs($this->owner)->patch("http://{$this->workroomDomain}/orders/{$order->id}/status", [
            'status' => 'stitching',
            'notes' => 'On sewing floor.',
        ]);
        $statusResp->assertRedirect();
        $this->assertEquals('stitching', $order->fresh()->status);

        // 5. Record Payment of Rs. 800
        $payResp = $this->actingAs($this->owner)->post("http://{$this->workroomDomain}/orders/{$order->id}/payment", [
            'amount' => 800,
            'payment_method' => 'cash',
            'payment_type' => 'interim',
            'reference_note' => 'Floor counter payment',
        ]);
        $payResp->assertRedirect();
        $this->assertEquals(1000.00, (float) $order->fresh()->balance_due);

        // 6. Thermal Print View
        $printResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/orders/{$order->id}/print");
        $printResp->assertStatus(200);
        $printResp->assertSee('BISMA TAILORS');
        $printResp->assertSee($order->order_number);
        $printResp->assertSee('window.print()', false);
    }

    public function test_customer_measurements_update(): void
    {
        $customer = Customer::create([
            'customer_number' => Customer::generateNextNumber(),
            'name' => 'Profile Customer ' . rand(100, 999),
            'phone' => '0312' . rand(1000000, 9999999),
            'created_by' => $this->owner->id,
        ]);

        $response = $this->actingAs($this->owner)->post("http://{$this->workroomDomain}/customers/{$customer->id}/measurements", [
            'lambaai' => '42.5',
            'tera' => '19',
            'chaati' => '46',
            'collar_type' => 'Ban',
        ]);

        $response->assertRedirect();
        $this->assertEquals('42.5', $customer->measurements()->first()->lambaai);
    }

    public function test_financial_ledger_and_device_screens(): void
    {
        $payResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/payments");
        $payResp->assertStatus(200);
        $payResp->assertSee('Financial Payment Ledger');

        $devResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/devices");
        $devResp->assertStatus(200);
        $devResp->assertSee('Authorized Mobile Terminals & Devices', false);

        $auditResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/audit-logs");
        $auditResp->assertStatus(200);
        $auditResp->assertSee('Security & Operational Audit Trail', false);
    }
}
