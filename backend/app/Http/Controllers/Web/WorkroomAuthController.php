<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Illuminate\View\View;

class WorkroomAuthController extends Controller
{
    /**
     * Display the Workroom private login view.
     */
    public function showLoginForm(): View|RedirectResponse
    {
        if (Auth::check()) {
            return redirect()->route('workroom.home');
        }

        return view('workroom.auth.login');
    }

    /**
     * Process staff session login.
     */
    public function login(Request $request): RedirectResponse
    {
        $credentials = $request->validate([
            'login' => 'required|string',
            'password' => 'required|string',
        ]);

        $login = trim($credentials['login']);
        $remember = $request->boolean('remember');

        // Look up user by phone or email
        $user = User::where('phone', $login)
            ->orWhere('email', $login)
            ->first();

        if (!$user || !Hash::check($credentials['password'], $user->password)) {
            return back()->withInput()->withErrors([
                'login' => 'Invalid staff phone number or password.',
            ]);
        }

        if (!$user->is_active) {
            return back()->withInput()->withErrors([
                'login' => 'Account is deactivated. Please contact the administrator.',
            ]);
        }

        Auth::login($user, $remember);
        $request->session()->regenerate();

        $user->forceFill(['last_login_at' => now()])->save();

        AuditLog::record(
            action: 'workroom.web_login',
            entityType: 'User',
            entityId: $user->id,
            userId: $user->id
        );

        $redirectUrl = ($request->getHost() === config('domains.workroom'))
            ? route('workroom.home')
            : url('/workroom');

        return redirect()->intended($redirectUrl);
    }

    /**
     * Log the staff user out.
     */
    public function logout(Request $request): RedirectResponse
    {
        if ($user = Auth::user()) {
            AuditLog::record(
                action: 'workroom.web_logout',
                entityType: 'User',
                entityId: $user->id,
                userId: $user->id
            );
        }

        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        $logoutRedirect = ($request->getHost() === config('domains.workroom'))
            ? route('workroom.login')
            : url('/workroom/login');

        return redirect($logoutRedirect);
    }
}

