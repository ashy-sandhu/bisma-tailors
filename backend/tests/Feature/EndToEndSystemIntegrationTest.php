<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Customer;
use App\Models\Order;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Support\Str;
use Tests\TestCase;

class EndToEndSystemIntegrationTest extends TestCase
{
    protected User $tailor;
    protected User $owner;
    protected string $publicDomain;
    protected string $workroomDomain;
    protected string $apiDomain;

    protected function setUp(): void
    {
        parent::setUp();
        $this->tailor = User::where('phone', '03089120018')->first();
        $this->owner = User::where('phone', '0308910018')->first();
        $this->publicDomain = config('domains.public', 'tailors.bismamall.com');
        $this->workroomDomain = config('domains.workroom', 'workroom.tailors.bismamall.com');
        $this->apiDomain = config('domains.api', 'api.tailors.bismamall.com');
    }

    public function test_complete_end_to_end_tailoring_lifecycle(): void
    {
        // -------------------------------------------------------------
        // STEP 1: Mobile App Authenticates & Gets Sanctum Bearer Token
        // -------------------------------------------------------------
        $deviceUuid = (string) Str::uuid();
        $loginResp = $this->postJson("http://{$this->apiDomain}/api/v1/auth/login", [
            'login' => '03089120018',
            'password' => 'bisma123',
            'device_uuid' => $deviceUuid,
            'device_name' => 'Floor Tailor Samsung A52',
            'app_version' => '1.0.0',
        ]);

        $loginResp->assertStatus(200);
        $token = $loginResp->json('token');
        $this->assertNotEmpty($token);

        // -------------------------------------------------------------
        // STEP 2: Mobile App Syncs Offline Intake Draft (Batch Sync)
        // -------------------------------------------------------------
        $draftUuid = (string) Str::uuid();
        $customerPhone = '0345' . rand(1000000, 9999999);

        $intakePayload = [
            'drafts' => [
                [
                    'client_order_uuid' => $draftUuid,
                    'customer_name' => 'E2E Test Gentleman',
                    'customer_phone' => $customerPhone,
                    'suit_quantity' => 2,
                    'unit_price' => 1500.00,
                    'advance_payment' => 1000.00,
                    'promised_delivery_date' => now()->addDays(3)->toDateString(),
                    'special_instructions' => 'Gum silai double pocket ban collar.',
                    'measurements' => [
                        'lambaai' => '42',
                        'tera' => '18.5',
                        'chaati' => '44',
                        'kamar' => '38',
                        'ghaer' => '24',
                        'baazu' => '24.5',
                        'gala' => '16',
                        'shalwar_length' => '39',
                        'paoncha' => '8.5',
                        'asan' => '16.5',
                        'suit_type' => 'Shalwar Kameez',
                        'collar_type' => 'Ban',
                        'cuff_style' => 'Cut Cuff',
                        'daman_style' => 'Gol',
                        'pocket_style' => '1 Front, 1 Side',
                    ],
                ],
            ],
        ];

        $syncResp = $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson("http://{$this->apiDomain}/api/v1/sync/batch-intake", $intakePayload);

        $syncResp->assertStatus(200);

        $assignedSlip = $syncResp->json('results.0.order.order_number');
        $this->assertStringStartsWith('BT-2026-', $assignedSlip);

        $order = Order::where('order_number', $assignedSlip)->firstOrFail();
        $this->assertEquals(3000.00, (float) $order->total_amount);
        $this->assertEquals(1000.00, (float) $order->total_paid);
        $this->assertEquals(2000.00, (float) $order->balance_due);
        $this->assertEquals('received', $order->status);

        // Verify immutable snapshot captured
        $snapshot = $order->measurementSnapshot;
        $this->assertNotNull($snapshot);
        $this->assertEquals('42', $snapshot->lambaai);
        $this->assertEquals('Ban', $snapshot->collar_type);

        // Verify initial ledger entry
        $this->assertDatabaseHas('payments', [
            'order_id' => $order->id,
            'amount' => 1000.00,
            'payment_type' => 'advance',
        ]);

        // -------------------------------------------------------------
        // STEP 3: Workroom Portal Operator Manages Order on Floor
        // -------------------------------------------------------------
        // 3a. View order in workroom orders directory
        $portalOrderResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/orders/{$order->id}");
        $portalOrderResp->assertStatus(200);
        $portalOrderResp->assertSee($assignedSlip);
        $portalOrderResp->assertSee('Order Measurements Snapshot (Inches)');
        $portalOrderResp->assertSee('42"', false);

        // 3b. Transition status to STITCHING
        $stitchingResp = $this->actingAs($this->owner)->patch("http://{$this->workroomDomain}/orders/{$order->id}/status", [
            'status' => 'stitching',
            'notes' => 'Fabric cut on table 2, moved to sewing machine.',
        ]);
        $stitchingResp->assertRedirect();
        $this->assertEquals('stitching', $order->fresh()->status);

        // 3c. Customer visits counter and pays remaining Rs. 2,000 balance
        $paymentResp = $this->actingAs($this->owner)->post("http://{$this->workroomDomain}/orders/{$order->id}/payment", [
            'amount' => 2000.00,
            'payment_method' => 'cash',
            'payment_type' => 'final_settlement',
            'reference_note' => 'Floor cash counter settlement',
        ]);
        $paymentResp->assertRedirect();

        $freshOrder = $order->fresh();
        $this->assertEquals(3000.00, (float) $freshOrder->total_paid);
        $this->assertEquals(0.00, (float) $freshOrder->balance_due);

        // 3d. Master presser finishes suits & marks READY
        $readyResp = $this->actingAs($this->owner)->patch("http://{$this->workroomDomain}/orders/{$order->id}/status", [
            'status' => 'ready',
            'notes' => 'Steam pressed, hanging on rack #4.',
        ]);
        $readyResp->assertRedirect();
        $this->assertEquals('ready', $freshOrder->fresh()->status);

        // 3e. Workroom prints 80mm thermal slip
        $printResp = $this->actingAs($this->owner)->get("http://{$this->workroomDomain}/orders/{$order->id}/print");
        $printResp->assertStatus(200);
        $printResp->assertSee('BISMA TAILORS');
        $printResp->assertSee($assignedSlip);
        $printResp->assertSee('Rs. 0'); // Remaining balance is 0

        // -------------------------------------------------------------
        // STEP 4: Customer Tracks Order on Public Website
        // -------------------------------------------------------------
        $trackResp = $this->get("http://{$this->publicDomain}/track?slip_number={$assignedSlip}");
        $trackResp->assertStatus(200);
        $trackResp->assertSee($assignedSlip);
        $trackResp->assertSee('Ready for Pickup');
        $trackResp->assertSee('ready for trial & collection', false);

        // -------------------------------------------------------------
        // STEP 5: Mobile Tailor Refreshes Mobile App
        // -------------------------------------------------------------
        $mobileFetchResp = $this->withHeader('Authorization', "Bearer {$token}")
            ->getJson("http://{$this->apiDomain}/api/v1/orders/{$order->id}");

        $mobileFetchResp->assertStatus(200);
        $mobileFetchResp->assertJsonPath('order.status', 'ready');
        $this->assertEquals(0.00, (float) $mobileFetchResp->json('order.balance_due'));

        // -------------------------------------------------------------
        // STEP 6: Customer Collects Suits & Handover is Completed
        // -------------------------------------------------------------
        $deliverResp = $this->actingAs($this->owner)->post("http://{$this->workroomDomain}/orders/{$order->id}/deliver", [
            'notes' => 'Fitted perfectly. Customer very satisfied with Ban collar.',
        ]);
        $deliverResp->assertRedirect();

        $deliveredOrder = $order->fresh();
        $this->assertEquals('delivered', $deliveredOrder->status);
        $this->assertNotNull($deliveredOrder->delivered_at);

        // Verify delivery record stored in deliveries table
        $this->assertDatabaseHas('deliveries', [
            'order_id' => $order->id,
            'delivered_by' => $this->owner->id,
            'customer_acknowledged' => true,
        ]);

        // Verify complete audit trail exists
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'workroom.order_delivered',
            'entity_id' => $order->id,
        ]);
    }
}
