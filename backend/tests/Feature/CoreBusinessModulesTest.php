<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\Order;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Support\Str;
use Tests\TestCase;

class CoreBusinessModulesTest extends TestCase
{
    protected User $tailor;
    protected string $token;

    protected function setUp(): void
    {
        parent::setUp();

        // Retrieve seeded tailor staff
        $this->tailor = User::where('phone', '03089120018')->first();
        $this->token = $this->tailor->createToken('test-mobile-token', ['*'])->plainTextToken;
    }

    protected function authHeaders(): array
    {
        return ['Authorization' => 'Bearer ' . $this->token];
    }

    public function test_customer_creation_and_phone_deduplication(): void
    {
        $uniquePhone = '0300' . rand(1000000, 9999999);

        // 1. Create Customer
        $response = $this->withHeaders($this->authHeaders())->postJson('/api/v1/customers', [
            'name' => 'Usman Ali',
            'phone' => $uniquePhone,
            'notes' => 'Prefers ban collar and tight cuffs.',
            'measurements' => [
                'lambaai' => '40',
                'tera' => '18',
                'chaati' => '44',
                'kamar' => '38',
                'ghaer' => '24',
                'baazu' => '24.5',
                'gala' => '16',
                'shalwar_length' => '39',
                'paoncha' => '8.5',
                'asan' => '16.5',
            ],
        ]);

        $response->assertStatus(201)
            ->assertJson([
                'customer' => [
                    'name' => 'Usman Ali',
                    'phone' => $uniquePhone,
                ],
            ]);

        $customerId = $response->json('customer.id');

        // 2. Duplicate Phone Check (should return 409)
        $dupResponse = $this->withHeaders($this->authHeaders())->postJson('/api/v1/customers', [
            'name' => 'Usman Ali Clone',
            'phone' => $uniquePhone,
        ]);

        $dupResponse->assertStatus(409)
            ->assertJson(['duplicate' => true]);

        // 3. Search Customer
        $searchResponse = $this->withHeaders($this->authHeaders())->getJson('/api/v1/customers?query=Usman');
        $searchResponse->assertStatus(200);
        $this->assertTrue(collect($searchResponse->json('data'))->contains('id', $customerId));
    }

    public function test_order_intake_creates_snapshot_and_payment_ledger(): void
    {
        $clientUuid = (string) Str::uuid();

        $payload = [
            'client_order_uuid' => $clientUuid,
            'customer_data' => [
                'name' => 'Tariq Mahmood',
                'phone' => '0321' . rand(1000000, 9999999),
            ],
            'suit_quantity' => 2,
            'unit_price' => 1200,
            'promised_delivery_date' => now()->addDays(3)->toDateString(),
            'special_instructions' => 'Gum silai and double stitches on pockets.',
            'measurements' => [
                'lambaai' => '41',
                'tera' => '18.5',
                'chaati' => '42',
                'kamar' => '36',
                'ghaer' => '23.5',
                'baazu' => '24',
                'gala' => '15.5',
                'shalwar_length' => '39.5',
                'paoncha' => '8',
                'asan' => '16',
                'collar_type' => 'Ban',
                'cuff_style' => 'Cut Cuff',
            ],
            'advance_payment' => 1000,
            'payment_method' => 'cash',
        ];

        $response = $this->withHeaders($this->authHeaders())->postJson('/api/v1/orders', $payload);

        $response->assertStatus(201)
            ->assertJson([
                'message' => 'Order slip saved successfully.',
                'order' => [
                    'suit_quantity' => 2,
                    'unit_price' => '1200.00',
                    'total_amount' => '2400.00',
                    'total_paid' => '1000.00',
                    'balance_due' => '1400.00',
                    'status' => 'received',
                ],
            ]);

        $orderData = $response->json('order');
        $orderId = $orderData['id'];

        // Verify Order Number prefix
        $this->assertStringStartsWith('BT-', $orderData['order_number']);

        // Verify Immutable Measurement Snapshot
        $this->assertEquals('41', $orderData['measurement_snapshot']['lambaai']);
        $this->assertEquals('Ban', $orderData['measurement_snapshot']['collar_type']);

        // Verify Append-Only Payment Ledger
        $this->assertCount(1, $orderData['payments']);
        $this->assertEquals('1000.00', $orderData['payments'][0]['amount']);
        $this->assertEquals('advance', $orderData['payments'][0]['payment_type']);

        // Idempotency: re-submitting with identical client_order_uuid returns existing order without creating duplicate
        $retryResponse = $this->withHeaders($this->authHeaders())->postJson('/api/v1/orders', $payload);
        $retryResponse->assertStatus(200);
        $this->assertEquals($orderId, $retryResponse->json('order.id'));

        // 4. Status Progression
        $statusResp = $this->withHeaders($this->authHeaders())
            ->patchJson("/api/v1/orders/{$orderId}/status", [
                'status' => 'cutting',
                'notes' => 'Cloth cut by Master Tailor.',
            ]);
        $statusResp->assertStatus(200);

        // 5. Additional Interim Payment
        $payResp = $this->withHeaders($this->authHeaders())
            ->postJson("/api/v1/orders/{$orderId}/payments", [
                'amount' => 1400,
                'payment_method' => 'cash',
                'payment_type' => 'final_settlement',
            ]);
        $payResp->assertStatus(201);
        $this->assertEquals('0.00', $payResp->json('order.balance_due'));

        // 6. Delivery
        $delivResp = $this->withHeaders($this->authHeaders())
            ->postJson("/api/v1/orders/{$orderId}/deliver", [
                'notes' => 'Handed over to customer Tariq.',
            ]);
        $delivResp->assertStatus(200)
            ->assertJson([
                'order' => [
                    'status' => 'delivered',
                ],
            ]);
    }

    public function test_dashboard_kpi_summary(): void
    {
        $response = $this->withHeaders($this->authHeaders())->getJson('/api/v1/dashboard/summary');

        $response->assertStatus(200)
            ->assertJsonStructure([
                'date',
                'kpis' => [
                    'today_due',
                    'urgent_overdue',
                    'in_stitching',
                    'delivered_month',
                    'uncollected_balances',
                ],
                'upcoming_deliveries',
            ]);
    }

    public function test_batch_sync_offline_drafts(): void
    {
        $draft1Uuid = (string) Str::uuid();
        $draft2Uuid = (string) Str::uuid();

        $payload = [
            'drafts' => [
                [
                    'client_order_uuid' => $draft1Uuid,
                    'customer_name' => 'Offline Customer 1',
                    'customer_phone' => '03331112233',
                    'suit_quantity' => 1,
                    'unit_price' => 1200,
                    'advance_payment' => 500,
                    'promised_delivery_date' => now()->addDays(4)->toDateString(),
                    'measurements' => ['lambaai' => '39', 'tera' => '17'],
                ],
                [
                    'client_order_uuid' => $draft2Uuid,
                    'customer_name' => 'Offline Customer 2',
                    'customer_phone' => '03334445566',
                    'suit_quantity' => 2,
                    'unit_price' => 1300,
                    'advance_payment' => 0,
                    'promised_delivery_date' => now()->addDays(5)->toDateString(),
                    'measurements' => ['lambaai' => '42', 'tera' => '19'],
                ],
            ],
        ];

        $response = $this->withHeaders($this->authHeaders())->postJson('/api/v1/sync/batch-intake', $payload);

        $response->assertStatus(200)
            ->assertJsonCount(2, 'results');

        $this->assertEquals('synced', $response->json('results.0.status'));
        $this->assertEquals('synced', $response->json('results.1.status'));

        // Re-sync should report 'already_synced'
        $resyncResponse = $this->withHeaders($this->authHeaders())->postJson('/api/v1/sync/batch-intake', $payload);
        $resyncResponse->assertStatus(200);
        $this->assertEquals('already_synced', $resyncResponse->json('results.0.status'));
    }
}
