<?php

namespace Database\Seeders;

use App\Models\AuditLog;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        // 1. Define Roles
        $rolesData = [
            [
                'slug' => 'owner',
                'name' => 'Owner / Executive Admin',
                'description' => 'Full administrative control over shop operations, staff, financial ledgers, and reporting.',
            ],
            [
                'slug' => 'manager',
                'name' => 'Shop Manager',
                'description' => 'Day-to-day shop floor supervisor. Manages orders, deliveries, and payment settlements.',
            ],
            [
                'slug' => 'tailor',
                'name' => 'Tailor / Floor Staff',
                'description' => 'Mobile app operator. Handles suit intake, takes measurements, and updates garment stage.',
            ],
        ];

        $roles = [];
        foreach ($rolesData as $data) {
            $roles[$data['slug']] = Role::firstOrCreate(['slug' => $data['slug']], $data);
        }

        // 2. Define Granular Permissions
        $permissionsData = [
            // Orders
            ['slug' => 'orders.view', 'name' => 'View Orders', 'group' => 'orders'],
            ['slug' => 'orders.create', 'name' => 'Create New Order', 'group' => 'orders'],
            ['slug' => 'orders.edit', 'name' => 'Edit Order Details', 'group' => 'orders'],
            ['slug' => 'orders.delete', 'name' => 'Cancel / Delete Order', 'group' => 'orders'],
            ['slug' => 'orders.status_update', 'name' => 'Update Garment Status', 'group' => 'orders'],

            // Payments & Financials
            ['slug' => 'payments.view', 'name' => 'View Payment Ledger', 'group' => 'payments'],
            ['slug' => 'payments.record', 'name' => 'Receive Payment / Advance', 'group' => 'payments'],
            ['slug' => 'payments.reverse', 'name' => 'Reverse / Refund Payment', 'group' => 'payments'],

            // Customers
            ['slug' => 'customers.view', 'name' => 'View Customers', 'group' => 'customers'],
            ['slug' => 'customers.create', 'name' => 'Add Customer', 'group' => 'customers'],
            ['slug' => 'customers.edit', 'name' => 'Edit Customer Profile', 'group' => 'customers'],
            ['slug' => 'customers.delete', 'name' => 'Delete Customer', 'group' => 'customers'],

            // Measurements
            ['slug' => 'measurements.view', 'name' => 'View Customer Measurements', 'group' => 'measurements'],
            ['slug' => 'measurements.edit', 'name' => 'Edit Customer Measurements', 'group' => 'measurements'],

            // Reports & Settings
            ['slug' => 'reports.view', 'name' => 'View Financial & Productivity Reports', 'group' => 'reports'],
            ['slug' => 'settings.manage', 'name' => 'Manage Shop & Print Settings', 'group' => 'settings'],
            ['slug' => 'users.manage', 'name' => 'Manage Staff & Devices', 'group' => 'users'],
        ];

        $createdPermissions = [];
        foreach ($permissionsData as $perm) {
            $createdPermissions[$perm['slug']] = Permission::firstOrCreate(['slug' => $perm['slug']], $perm);
        }

        // 3. Attach Permissions to Roles
        // Owner gets everything
        $roles['owner']->permissions()->sync(array_values(array_map(fn($p) => $p->id, $createdPermissions)));

        // Manager permissions
        $managerPermSlugs = [
            'orders.view', 'orders.create', 'orders.edit', 'orders.status_update',
            'payments.view', 'payments.record',
            'customers.view', 'customers.create', 'customers.edit',
            'measurements.view', 'measurements.edit',
            'reports.view',
            'settings.manage',
        ];
        $managerPermIds = array_map(fn($slug) => $createdPermissions[$slug]->id, $managerPermSlugs);
        $roles['manager']->permissions()->sync($managerPermIds);

        // Tailor permissions
        $tailorPermSlugs = [
            'orders.view', 'orders.create', 'orders.status_update',
            'payments.record',
            'customers.view', 'customers.create',
            'measurements.view', 'measurements.edit',
        ];
        $tailorPermIds = array_map(fn($slug) => $createdPermissions[$slug]->id, $tailorPermSlugs);
        $roles['tailor']->permissions()->sync($tailorPermIds);

        // 4. Seed Initial Staff Users
        $owner = User::firstOrCreate(
            ['phone' => '0308910018'],
            [
                'name' => 'Ahsan Malik (Owner)',
                'email' => 'admin@bismamall.com',
                'password' => Hash::make('bisma123'),
                'role_id' => $roles['owner']->id,
                'is_active' => true,
            ]
        );

        $tailor = User::firstOrCreate(
            ['phone' => '03089120018'],
            [
                'name' => 'Bisma Tailor Floor Staff',
                'email' => 'tailor@bismamall.com',
                'password' => Hash::make('bisma123'),
                'role_id' => $roles['tailor']->id,
                'is_active' => true,
            ]
        );

        // 5. Initial Audit Log
        AuditLog::create([
            'user_id' => $owner->id,
            'action' => 'system.initialized',
            'entity_type' => 'System',
            'entity_id' => '1',
            'new_values' => ['message' => 'Bisma Tailors backend database initialized and baseline permissions seeded.'],
            'ip_address' => '127.0.0.1',
            'user_agent' => 'Artisan Seeder',
            'created_at' => now(),
        ]);
    }
}
