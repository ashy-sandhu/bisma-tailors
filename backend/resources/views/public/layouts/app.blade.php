<!DOCTYPE html>
<html lang="en" class="scroll-smooth">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Bisma Tailors — Bespoke Gents Tailoring & Fine Fabrics')</title>
    <meta name="description" content="@yield('meta_description', 'Bisma Tailors at Bisma Shopping Mall. Master craftsmanship in Shalwar Kameez, Kurta, Waistcoats, and bespoke gents tailoring.')">
    <link rel="canonical" href="{{ url()->current() }}">
    
    <!-- Open Graph / Meta -->
    <meta property="og:title" content="@yield('title', 'Bisma Tailors — Bespoke Gents Tailoring')">
    <meta property="og:description" content="Master craftsmanship in Shalwar Kameez, Kurta, Waistcoats, and bespoke tailoring at Bisma Shopping Mall.">
    <meta property="og:type" content="website">
    <meta property="og:url" content="{{ url()->current() }}">

    <link rel="icon" type="image/png" href="{{ asset('images/logo.png') }}">

    <script src="https://cdn.tailwindcss.com"></script>
    <script defer src="https://cdn.jsdelivr.net/npm/alpinejs@3.x.x/dist/cdn.min.js"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&family=Playfair+Display:ital,wght@0,600;0,700;0,800;1,600&family=JetBrains+Mono:wght@500;600&display=swap" rel="stylesheet">

    <style>
        body { font-family: 'Plus Jakarta Sans', sans-serif; }
        .serif { font-family: 'Playfair Display', serif; }
        .mono { font-family: 'JetBrains Mono', monospace; }
    </style>
</head>
<body class="bg-stone-50 text-stone-900 antialiased flex flex-col min-h-screen" x-data="{ mobileMenuOpen: false }">

    <!-- Top Announcement Ribbon -->
    <div class="bg-emerald-950 text-emerald-200 border-b border-emerald-900/60 text-xs py-2 px-4">
        <div class="max-w-6xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-2 text-center sm:text-left">
            <div class="flex items-center gap-2">
                <span class="inline-block w-2 h-2 rounded-full bg-amber-400"></span>
                <span>Bisma Shopping Mall • Master Tailor: <strong>0306-4571000</strong></span>
            </div>
            <div class="flex items-center gap-4 text-[11px] text-emerald-300">
                <span>Timings: 11:00 AM – 10:30 PM (Daily)</span>
                <span class="hidden sm:inline text-emerald-700">|</span>
                <a href="{{ route('public.track') }}" class="text-amber-400 hover:underline font-semibold">Track Your Suit &rarr;</a>
            </div>
        </div>
    </div>

    <!-- Main Navigation Header -->
    <header class="bg-emerald-900 text-white sticky top-0 z-50 shadow-md">
        <div class="max-w-6xl mx-auto px-4 sm:px-6 py-3.5 flex items-center justify-between">
            <!-- Brand Logo -->
            <a href="{{ route('public.home') }}" class="flex items-center gap-3 group">
                <img src="{{ asset('images/logo.png') }}" alt="Bisma Shopping Mall" class="h-10 sm:h-11 w-auto object-contain rounded-lg shadow-sm group-hover:scale-105 transition" onerror="this.style.display='none'; document.getElementById('bt-fallback-badge')?.classList.remove('hidden');">
                <div id="bt-fallback-badge" class="hidden w-10 h-10 rounded-xl bg-gradient-to-br from-amber-500 to-amber-700 flex items-center justify-center font-bold text-white shadow-md group-hover:scale-105 transition">
                    BT
                </div>
                <div>
                    <span class="serif text-xl sm:text-2xl font-bold tracking-wide block leading-none text-stone-100">BISMA TAILORS</span>
                    <span class="text-[10px] sm:text-xs text-emerald-300 font-medium tracking-wider uppercase">Bisma Shopping Mall Ecosystem</span>
                </div>
            </a>

            <!-- Desktop Nav Links -->
            <nav class="hidden md:flex items-center gap-7 text-sm font-semibold">
                <a href="{{ route('public.home') }}" class="{{ request()->routeIs('public.home') ? 'text-amber-400 border-b-2 border-amber-400 pb-0.5' : 'text-stone-200 hover:text-white transition' }}">
                    Home
                </a>
                <a href="{{ route('public.services') }}" class="{{ request()->routeIs('public.services') ? 'text-amber-400 border-b-2 border-amber-400 pb-0.5' : 'text-stone-200 hover:text-white transition' }}">
                    Tailoring Services
                </a>
                <a href="{{ route('public.cloth') }}" class="{{ request()->routeIs('public.cloth') ? 'text-amber-400 border-b-2 border-amber-400 pb-0.5' : 'text-stone-200 hover:text-white transition' }}">
                    Fine Cloth & Fabrics
                </a>
                <a href="{{ route('public.track') }}" class="{{ request()->routeIs('public.track') ? 'text-amber-400 border-b-2 border-amber-400 pb-0.5' : 'text-stone-200 hover:text-white transition' }}">
                    Track Order
                </a>
                <a href="{{ route('public.contact') }}" class="{{ request()->routeIs('public.contact') ? 'text-amber-400 border-b-2 border-amber-400 pb-0.5' : 'text-stone-200 hover:text-white transition' }}">
                    Visit Shop & Contact
                </a>
            </nav>

            <!-- CTA Actions -->
            <div class="flex items-center gap-3">
                <a href="https://wa.me/923064571000?text=Hello%20Bisma%20Tailors,%20I%20would%20like%20to%20inquire%20about%20stitching%20services." 
                   target="_blank" 
                   class="hidden sm:inline-flex items-center gap-2 px-4 py-2 bg-amber-600 hover:bg-amber-500 text-white rounded-lg text-xs font-bold transition shadow-sm">
                    <svg class="w-4 h-4 fill-current" viewBox="0 0 24 24"><path d="M12.031 6.172c-3.181 0-5.767 2.586-5.768 5.766-.001 1.298.38 2.27 1.019 3.287l-.582 2.128 2.182-.573c.978.58 1.911.928 3.145.929 3.178 0 5.767-2.587 5.768-5.766.001-3.187-2.575-5.77-5.764-5.771zm3.392 8.244c-.144.405-.837.774-1.17.824-.312.045-.694.074-2.155-.533-1.603-.666-2.613-2.316-2.693-2.423-.079-.106-.65-8.66-.65-1.651 0-.785.405-1.17.55-1.32.144-.15.313-.188.418-.188.104 0 .209.002.299.006.096.004.224-.037.35.267.13.313.447 1.09.486 1.17.04.08.067.172.013.279-.053.106-.08.172-.16.265-.079.094-.167.209-.238.281-.08.079-.163.165-.07.324.093.159.414.684.887 1.107.61.544 1.124.712 1.283.792.16.08.253.067.347-.04.093-.106.398-.464.504-.623.106-.16.213-.133.359-.08.147.053.931.439 1.09.519.16.08.267.12.306.186.04.067.04.386-.104.791z"/></svg>
                    WhatsApp Tailor
                </a>

                <!-- Mobile Hamburger Toggle -->
                <button @click="mobileMenuOpen = !mobileMenuOpen" class="md:hidden p-2 rounded-lg bg-emerald-800 text-stone-200 hover:text-white">
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 6h16M4 12h16m-7 6h7"></path>
                    </svg>
                </button>
            </div>
        </div>

        <!-- Mobile Drawer Navigation -->
        <div x-show="mobileMenuOpen" @click.away="mobileMenuOpen = false" class="md:hidden bg-emerald-950 border-t border-emerald-800 px-4 py-4 space-y-3 text-sm font-semibold">
            <a href="{{ route('public.home') }}" class="block py-2 text-stone-200 hover:text-amber-400">Home</a>
            <a href="{{ route('public.services') }}" class="block py-2 text-stone-200 hover:text-amber-400">Tailoring Services</a>
            <a href="{{ route('public.cloth') }}" class="block py-2 text-stone-200 hover:text-amber-400">Fine Cloth & Fabrics</a>
            <a href="{{ route('public.track') }}" class="block py-2 text-amber-400 hover:underline">Track Suit Order</a>
            <a href="{{ route('public.contact') }}" class="block py-2 text-stone-200 hover:text-amber-400">Visit Shop & Contact</a>
            <a href="https://wa.me/923064571000" target="_blank" class="block w-full text-center py-2.5 bg-amber-600 text-white rounded-lg font-bold">
                Direct WhatsApp Consultation
            </a>
        </div>
    </header>

    <!-- Global Flash Notification -->
    @if(session('success'))
    <div class="bg-emerald-600 text-white py-3 px-4 text-center text-xs sm:text-sm font-semibold shadow-inner">
        {{ session('success') }}
    </div>
    @endif

    <!-- Content Slot -->
    <main class="flex-1">
        @yield('content')
    </main>

    <!-- Footer -->
    <footer class="bg-emerald-950 text-stone-300 border-t border-emerald-900 mt-16 pt-12 pb-8 text-xs">
        <div class="max-w-6xl mx-auto px-4 sm:px-6 grid grid-cols-1 md:grid-cols-4 gap-8 mb-8">
            <div class="space-y-3">
                <div class="flex items-center gap-3">
                    <img src="{{ asset('images/logo.png') }}" alt="Bisma Shopping Mall" class="h-9 w-auto object-contain rounded" onerror="this.style.display='none';">
                    <div class="serif text-xl font-bold text-white tracking-wide">BISMA TAILORS</div>
                </div>
                <p class="text-stone-400 text-xs leading-relaxed">
                    Premium custom gents tailoring and fine cloth retail. Located at Bisma Shopping Mall. Every stitch crafted with precision, traditional gum silai, and personal measurement records.
                </p>
                <div class="text-[11px] text-amber-400 font-medium">Part of Bisma Shopping Mall Ecosystem</div>
            </div>

            <div>
                <h4 class="font-bold text-stone-100 uppercase text-[11px] tracking-wider mb-3">Tailoring Specialities</h4>
                <ul class="space-y-2 text-stone-400 text-xs">
                    <li><a href="{{ route('public.services') }}" class="hover:text-amber-400 transition">Bespoke Shalwar Kameez</a></li>
                    <li><a href="{{ route('public.services') }}" class="hover:text-amber-400 transition">Designer Ban & Soft Collar</a></li>
                    <li><a href="{{ route('public.services') }}" class="hover:text-amber-400 transition">Traditional Gum Silai Finish</a></li>
                    <li><a href="{{ route('public.services') }}" class="hover:text-amber-400 transition">Formal Waistcoats & Kurta</a></li>
                </ul>
            </div>

            <div>
                <h4 class="font-bold text-stone-100 uppercase text-[11px] tracking-wider mb-3">Quick Navigation</h4>
                <ul class="space-y-2 text-stone-400 text-xs">
                    <li><a href="{{ route('public.cloth') }}" class="hover:text-amber-400 transition">Cloth & Fabric Guide</a></li>
                    <li><a href="{{ route('public.track') }}" class="hover:text-amber-400 transition">Live Slip Order Tracking</a></li>
                    <li><a href="{{ route('public.contact') }}" class="hover:text-amber-400 transition">Shop Location & Timings</a></li>
                    <li><a href="{{ url('/workroom') }}" target="_blank" class="hover:text-stone-200 transition text-[11px]">Staff Workroom Portal &rarr;</a></li>
                </ul>
            </div>

            <div class="space-y-3">
                <h4 class="font-bold text-stone-100 uppercase text-[11px] tracking-wider mb-3">Visit Bisma Tailors</h4>
                <p class="text-stone-400 text-xs leading-relaxed">
                    Bisma Shopping Mall<br>
                    Daily: 11:00 AM – 10:30 PM<br>
                    Phone: 0306-4571000
                </p>
                <div class="pt-1">
                    <a href="https://wa.me/923064571000" target="_blank" class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-emerald-800 hover:bg-emerald-700 text-emerald-100 rounded-md font-semibold text-[11px] transition">
                        <span>💬 Quick WhatsApp Consultation</span>
                    </a>
                </div>
            </div>
        </div>

        <div class="max-w-6xl mx-auto px-4 sm:px-6 pt-6 border-t border-emerald-900/60 flex flex-col sm:flex-row items-center justify-between gap-3 text-stone-500 text-[11px]">
            <div>&copy; {{ date('Y') }} Bisma Tailors • All rights reserved.</div>
            <div class="flex items-center gap-4">
                <span>Precision Gents Tailoring</span>
                <span>•</span>
                <span>Bisma Shopping Mall</span>
            </div>
        </div>
    </footer>

</body>
</html>

