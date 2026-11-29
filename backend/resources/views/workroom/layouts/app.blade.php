<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="robots" content="noindex, nofollow">
    <title>@yield('title', 'Workroom Operations') — Bisma Tailors</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&family=JetBrains+Mono:wght@500;600&display=swap" rel="stylesheet">
    <style>
        body { font-family: 'Plus Jakarta Sans', sans-serif; }
        .mono { font-family: 'JetBrains Mono', monospace; }
    </style>
</head>
<body class="bg-stone-950 text-stone-100 min-h-screen flex flex-col antialiased">
    <!-- Top System Header Bar -->
    <header class="bg-stone-900 border-b border-stone-800 px-6 py-2.5 flex items-center justify-between text-xs sticky top-0 z-50">
        <div class="flex items-center gap-3">
            <img src="{{ asset('images/logo.png') }}" alt="Bisma Shopping Mall" class="h-6 w-auto object-contain rounded" onerror="this.style.display='none';">
            <span class="px-2 py-0.5 bg-amber-500/10 text-amber-400 border border-amber-500/30 rounded font-bold tracking-wider text-[11px]">
                WORKROOM
            </span>
            <span class="font-bold tracking-wide text-stone-200 uppercase text-xs">Bisma Tailors Management Portal</span>
            <span class="text-stone-600">|</span>
            <span class="text-stone-400 hidden sm:inline">Bisma Shopping Mall Ecosystem</span>
        </div>
        <div class="flex items-center gap-4">
            <div class="flex items-center gap-2">
                <span class="w-2 h-2 rounded-full bg-emerald-500 animate-pulse"></span>
                <span class="text-stone-300 font-medium text-[11px]">Server Live</span>
            </div>
            <span class="text-stone-700">|</span>
            <div class="flex items-center gap-2">
                <span class="text-stone-400">Terminal:</span>
                <span class="font-semibold text-stone-200">{{ Auth::user()->name ?? 'Ahsan Malik (Owner)' }}</span>
            </div>
            <form action="{{ route('workroom.logout') }}" method="POST" class="inline">
                @csrf
                <button type="submit" class="text-rose-400 hover:text-rose-300 transition text-[11px] font-semibold underline underline-offset-2">
                    Sign Out
                </button>
            </form>
        </div>
    </header>

    <!-- Sub-Navigation Navigation Bar -->
    <nav class="bg-stone-900/60 border-b border-stone-800/80 px-6 py-2 flex items-center justify-between text-xs font-semibold">
        <div class="flex items-center gap-6">
            <a href="{{ route('workroom.home') }}" class="{{ request()->routeIs('workroom.home') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Floor Overview
            </a>
            <a href="{{ route('workroom.orders.index') }}" class="{{ request()->routeIs('workroom.orders.*') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Orders & Slips
            </a>
            <a href="{{ route('workroom.customers.index') }}" class="{{ request()->routeIs('workroom.customers.*') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Customer Directory
            </a>
            <a href="{{ route('workroom.finance.payments') }}" class="{{ request()->routeIs('workroom.finance.payments') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Payment Ledger
            </a>
            <a href="{{ route('workroom.settings.devices') }}" class="{{ request()->routeIs('workroom.settings.devices') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Mobile Devices
            </a>
            <a href="{{ route('workroom.settings.enquiries') }}" class="{{ request()->routeIs('workroom.settings.enquiries*') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Web Enquiries
            </a>
            <a href="{{ route('workroom.settings.audit_logs') }}" class="{{ request()->routeIs('workroom.settings.audit_logs') ? 'text-amber-400 border-b-2 border-amber-400 pb-1' : 'text-stone-400 hover:text-stone-200' }} transition">
                Audit Trail
            </a>
        </div>
        <div class="flex items-center gap-4 text-[11px] text-stone-500">
            <a href="{{ url('/api/v1/health') }}" target="_blank" class="hover:text-amber-400 transition">
                API Status &rarr;
            </a>
        </div>
    </nav>

    <!-- Flash Notifications -->
    @if(session('success'))
        <div class="max-w-7xl mx-auto w-full px-6 pt-4">
            <div class="bg-emerald-950/80 border border-emerald-600/40 text-emerald-300 px-4 py-2.5 rounded-lg text-xs font-semibold flex items-center justify-between">
                <span>{{ session('success') }}</span>
                <span class="text-stone-400">&times;</span>
            </div>
        </div>
    @endif

    @if($errors->any())
        <div class="max-w-7xl mx-auto w-full px-6 pt-4">
            <div class="bg-rose-950/80 border border-rose-600/40 text-rose-300 px-4 py-2.5 rounded-lg text-xs font-semibold">
                {{ $errors->first() }}
            </div>
        </div>
    @endif

    <!-- Main Workspace Content -->
    <main class="max-w-7xl mx-auto w-full p-6 flex-1 space-y-6">
        @yield('content')
    </main>

    <!-- Footer -->
    <footer class="bg-stone-900/40 border-t border-stone-900 py-4 px-6 text-center text-[11px] text-stone-600">
        Bisma Tailors &bull; Integrated Management Workroom &bull; Version 1.0.0
    </footer>
</body>
</html>
