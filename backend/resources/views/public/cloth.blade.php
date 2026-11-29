@extends('public.layouts.app')

@section('title', 'Fine Cloth & Fabrics Collection — Bisma Tailors')
@section('meta_description', 'Explore premium tailoring fabrics at Bisma Tailors, Bisma Shopping Mall. Wash & Wear, Egyptian Cotton, Pure Latha, Karandi, and Tropical Wool.')

@section('content')
<!-- Header Banner -->
<section class="bg-emerald-950 text-white py-14 px-4 sm:px-6 text-center">
    <div class="max-w-3xl mx-auto space-y-4">
        <span class="text-xs font-bold uppercase tracking-widest text-amber-400">In-Store Collection</span>
        <h1 class="serif text-3xl sm:text-5xl font-extrabold text-stone-100">Fine Cloth & Fabrics</h1>
        <p class="text-stone-300 text-sm sm:text-base leading-relaxed">
            A bespoke suit is only as majestic as the cloth it is cut from. We curate Pakistan's finest mill-finished fabrics and imported cottons directly at Bisma Shopping Mall.
        </p>
    </div>
</section>

<!-- Fabric Showcase Cards -->
<section class="max-w-6xl mx-auto px-4 sm:px-6 py-16 space-y-16">

    <!-- Categories Grid -->
    <div class="grid grid-cols-1 md:grid-cols-3 gap-8">
        
        <!-- Fabric 1: Wash & Wear -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="h-2 bg-gradient-to-r from-emerald-500 to-amber-500 rounded -mt-2 -mx-2 mb-4"></div>
            <div class="flex items-center justify-between">
                <span class="text-[11px] font-bold uppercase tracking-wider text-emerald-800 bg-emerald-50 px-2 py-0.5 rounded">All-Season Favorite</span>
                <span class="text-xs text-stone-400 font-mono">180 – 220 GSM</span>
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Premium Wash & Wear</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Silky drape, wrinkle recovery, and vibrant colorfast shades. Perfect for professionals who need an impeccable look from morning meetings to evening dinners without ironing.
            </p>
            <div class="space-y-2 pt-2 border-t border-stone-100 text-xs text-stone-600">
                <div><strong>Popular Brands:</strong> Grace, Pasha, Dynasty, Ahmad Jamal</div>
                <div><strong>Weave Type:</strong> Micro-filament poly-viscose blend</div>
                <div><strong>Maintenance:</strong> Easy hand or machine wash, effortless steam iron</div>
            </div>
        </div>

        <!-- Fabric 2: Egyptian Cotton -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="h-2 bg-gradient-to-r from-amber-500 to-amber-700 rounded -mt-2 -mx-2 mb-4"></div>
            <div class="flex items-center justify-between">
                <span class="text-[11px] font-bold uppercase tracking-wider text-amber-800 bg-amber-50 px-2 py-0.5 rounded">Summer Luxury</span>
                <span class="text-xs text-stone-400 font-mono">100% Cotton</span>
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Egyptian & Giza Cotton</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Extra-long staple natural cotton with silky liquid lustre and supreme breathability. Keeps you exceptionally cool during scorching summer temperatures.
            </p>
            <div class="space-y-2 pt-2 border-t border-stone-100 text-xs text-stone-600">
                <div><strong>Popular Brands:</strong> Swiss Cotton, Egyptian Long-Staple</div>
                <div><strong>Weave Type:</strong> Fine sateen & poplin weave</div>
                <div><strong>Maintenance:</strong> Cold wash, medium starch for crispness</div>
            </div>
        </div>

        <!-- Fabric 3: Pure Latha -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="h-2 bg-gradient-to-r from-emerald-600 to-teal-700 rounded -mt-2 -mx-2 mb-4"></div>
            <div class="flex items-center justify-between">
                <span class="text-[11px] font-bold uppercase tracking-wider text-teal-800 bg-teal-50 px-2 py-0.5 rounded">Traditional Heritage</span>
                <span class="text-xs text-stone-400 font-mono">160 – 190 GSM</span>
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Pure Cotton Latha</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                The undisputed king of traditional Pakistani festive wear. Pure white, off-white, and ivory lathas that accept kalaf (starch) beautifully for an authoritative silhouette.
            </p>
            <div class="space-y-2 pt-2 border-t border-stone-100 text-xs text-stone-600">
                <div><strong>Popular Brands:</strong> Kohinoor 10000, Gul Ahmed Gold Latha</div>
                <div><strong>Weave Type:</strong> 100% Combed ring-spun cotton</div>
                <div><strong>Maintenance:</strong> Traditional light/medium starching</div>
            </div>
        </div>

        <!-- Fabric 4: Karandi -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="h-2 bg-gradient-to-r from-amber-600 to-amber-800 rounded -mt-2 -mx-2 mb-4"></div>
            <div class="flex items-center justify-between">
                <span class="text-[11px] font-bold uppercase tracking-wider text-amber-900 bg-amber-50 px-2 py-0.5 rounded">Winter & Mid-Season</span>
                <span class="text-xs text-stone-400 font-mono">Textured Weave</span>
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Handloom & Mill Karandi</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Rich textured slub weave offering natural warmth and subtle aristocratic texture. Highly favored for winter gatherings, Eid, and evening functions.
            </p>
            <div class="space-y-2 pt-2 border-t border-stone-100 text-xs text-stone-600">
                <div><strong>Popular Brands:</strong> Bareeze, Nishat Linen Karandi</div>
                <div><strong>Weave Type:</strong> Cotton-silk blend or combed cotton slub</div>
                <div><strong>Maintenance:</strong> Dry clean or gentle hand wash</div>
            </div>
        </div>

        <!-- Fabric 5: Tropical Wool -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="h-2 bg-gradient-to-r from-stone-600 to-stone-900 rounded -mt-2 -mx-2 mb-4"></div>
            <div class="flex items-center justify-between">
                <span class="text-[11px] font-bold uppercase tracking-wider text-stone-800 bg-stone-100 px-2 py-0.5 rounded">Formal Executive</span>
                <span class="text-xs text-stone-400 font-mono">240 – 280 GSM</span>
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Tropical Wool Blends</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                The preferred choice for formal waistcoats, Prince coats, and structured winter suits. Offers a crisp fall that remains unwrinkled throughout high-profile events.
            </p>
            <div class="space-y-2 pt-2 border-t border-stone-100 text-xs text-stone-600">
                <div><strong>Usage:</strong> Formal Waistcoats, Winter Shalwar Kameez</div>
                <div><strong>Weave Type:</strong> Merino wool & micro-polyester twill</div>
                <div><strong>Maintenance:</strong> Professional dry clean recommended</div>
            </div>
        </div>

        <!-- Fabric 6: Bring Your Own Cloth -->
        <div class="bg-emerald-950 text-stone-100 rounded-2xl border border-emerald-900 overflow-hidden shadow-md space-y-4 p-6 flex flex-col justify-between">
            <div class="space-y-3">
                <span class="text-[11px] font-bold uppercase tracking-wider text-amber-400 bg-emerald-900/80 px-2 py-0.5 rounded inline-block">Client Material Welcome</span>
                <h3 class="serif text-xl font-bold text-white">Already Have Your Own Fabric?</h3>
                <p class="text-stone-300 text-xs leading-relaxed">
                    Bring your unstitched suits from any brand or market directly to our counter at Bisma Shopping Mall. We provide free fabric shrinkage pre-inspection and cut verification.
                </p>
            </div>
            <div class="pt-4">
                <a href="{{ route('public.contact') }}" class="w-full inline-flex items-center justify-center py-2.5 bg-amber-600 hover:bg-amber-500 text-white rounded-xl text-xs font-bold transition">
                    Visit Our Cutting Counter &rarr;
                </a>
            </div>
        </div>

    </div>

    <!-- Fabric Pre-Shrinkage & Inspection Notice -->
    <div class="bg-stone-100 border border-stone-200 rounded-2xl p-6 sm:p-8 space-y-4">
        <h3 class="serif text-xl font-bold text-emerald-950">Our Fabric Inspection & Pre-Shrinkage Promise</h3>
        <p class="text-stone-700 text-xs sm:text-sm leading-relaxed">
            Every master tailor knows that pure cottons shrink between 3% to 5% after the first wash. If cut without shrinkage allowance, the sleeves will pull short and the collar will tighten uncomfortably around the neck.
        </p>
        <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs text-stone-600 pt-2">
            <div class="bg-white p-3.5 rounded-xl border border-stone-200">
                <strong class="text-stone-900 block mb-1">1. Shrinkage Allowance:</strong>
                We factor individual mill shrinkage specs into sleeve, lambaai, and chest cuts.
            </div>
            <div class="bg-white p-3.5 rounded-xl border border-stone-200">
                <strong class="text-stone-900 block mb-1">2. Grain Straightening:</strong>
                Fabrics are steam-pressed and squared along true warp and weft threads before cutting.
            </div>
            <div class="bg-white p-3.5 rounded-xl border border-stone-200">
                <strong class="text-stone-900 block mb-1">3. Interlining Matching:</strong>
                Fusible canvas weight is strictly matched to fabric thickness to prevent bubbling.
            </div>
        </div>
    </div>

</section>
@endsection
