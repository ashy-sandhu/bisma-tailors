<?php

namespace Tests\Feature;

use Tests\TestCase;

class DomainRoutingTest extends TestCase
{
    public function test_public_website_domains(): void
    {
        $domain = config('domains.public', 'tailors.bismamall.com');

        $homeResponse = $this->get("http://{$domain}/");
        $homeResponse->assertStatus(200);
        $homeResponse->assertSee('BISMA TAILORS');

        $servicesResponse = $this->get("http://{$domain}/services");
        $servicesResponse->assertStatus(200);
        $servicesResponse->assertSee('Bespoke Tailoring Services');

        $clothResponse = $this->get("http://{$domain}/cloth-collection");
        $clothResponse->assertStatus(200);
        $clothResponse->assertSee('Fine Cloth & Fabrics', false);

        $contactResponse = $this->get("http://{$domain}/contact");
        $contactResponse->assertStatus(200);
        $contactResponse->assertSee('Visit Bisma Tailors', false);
    }

    public function test_workroom_portal_has_noindex(): void
    {
        $domain = config('domains.workroom', 'workroom.tailors.bismamall.com');
        $owner = \App\Models\User::where('phone', '0308910018')->first();

        // 1. Unauthenticated guest visiting login page gets 200 with noindex
        $loginResponse = $this->get("http://{$domain}/login");
        $loginResponse->assertStatus(200);
        $loginResponse->assertSee('<meta name="robots" content="noindex, nofollow">', false);
        $loginResponse->assertSee('Workroom Portal');

        // 2. Unauthenticated guest visiting root redirects to /login
        $guestResponse = $this->get("http://{$domain}/");
        $guestResponse->assertRedirect("http://{$domain}/login");

        // 3. Authenticated workroom portal renders with noindex
        $workroomResponse = $this->actingAs($owner)->get("http://{$domain}/");
        $workroomResponse->assertStatus(200);
        $workroomResponse->assertSee('<meta name="robots" content="noindex, nofollow">', false);
        $workroomResponse->assertSee('Bisma Tailors Management Portal');
    }

    public function test_local_fallback_routes(): void
    {
        $owner = \App\Models\User::where('phone', '0308910018')->first();

        $localHome = $this->get('http://localhost:8000/');
        $localHome->assertStatus(200);
        $localHome->assertSee('BISMA TAILORS');

        $localWorkroom = $this->actingAs($owner)->get('http://localhost:8000/workroom');
        $localWorkroom->assertStatus(200);
        $localWorkroom->assertSee('Bisma Tailors Management Portal');
    }
}
