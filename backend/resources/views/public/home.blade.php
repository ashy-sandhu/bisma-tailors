@extends('public.layouts.app')

@section('title', 'Bisma Tailors — Master Tailoring & Bespoke Gents Wear')
@section('meta_description', 'Experience premier bespoke gents tailoring at Bisma Tailors, Bisma Shopping Mall. Flawless Shalwar Kameez, Waistcoats, Kurta, and fine fabrics.')

@section('content')
<!-- Hero Section -->
<section class="relative bg-gradient-to-b from-emerald-900 to-emerald-950 text-white py-20 px-4 sm:px-6 overflow-hidden">
    <div class="max-w-5xl mx-auto text-center space-y-6 relative z-10">
        <div class="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-emerald-800/90 border border-emerald-700/80 text-xs font-semibold text-amber-300 shadow-sm">
            <span>✦ 10-Point Master Fit Guarantee</span>
            <span class="text-emerald-500">•</span>
            <span>Bisma Shopping Mall</span>
        </div>

        <h1 class="serif text-4xl sm:text-6xl font-extrabold tracking-tight leading-tight text-stone-100">
            Impeccable Fit. <br class="hidden sm:inline">
            <span class="text-amber-400 italic">Timeless Traditional</span> Craftsmanship.
        </h1>

        <p class="text-stone-300 text-base sm:text-xl max-w-2xl mx-auto font-normal leading-relaxed">
            Specialized bespoke gents tailoring in Shalwar Kameez, designer Waistcoats, and traditional Kurta. Every cut calculated, every stitch double-finished with artisanal gum silai.
        </p>

        <div class="flex flex-wrap items-center justify-center gap-4 pt-4">
            <a href="{{ route('public.contact') }}" class="px-7 py-3.5 bg-amber-600 hover:bg-amber-500 text-white font-bold rounded-xl shadow-lg hover:shadow-amber-600/30 transition transform hover:-translate-y-0.5 text-sm sm:text-base">
                Book Tailoring Consultation
            </a>
            <a href="{{ route('public.cloth') }}" class="px-7 py-3.5 bg-emerald-800/80 hover:bg-emerald-800 text-emerald-100 font-bold rounded-xl border border-emerald-700 transition text-sm sm:text-base">
                Explore Premium Fabrics
            </a>
        </div>

        <!-- Quick Slip Tracker Card on Hero -->
        <div class="max-w-xl mx-auto mt-12 bg-stone-900/90 border border-stone-800 rounded-2xl p-5 shadow-2xl backdrop-blur-sm text-left">
            <span class="text-xs font-bold uppercase tracking-wider text-amber-400 block mb-2">Track Your Suit Order</span>
            <form action="{{ route('public.track') }}" method="GET" class="flex gap-2">
                <input type="text" name="slip_number" placeholder="Enter Slip # (e.g. BT-1001 or 1001)" required
                       class="flex-1 bg-stone-950 border border-stone-700 rounded-xl px-4 py-2.5 text-xs sm:text-sm text-stone-100 placeholder-stone-500 focus:outline-none focus:border-amber-500">
                <button type="submit" class="px-5 py-2.5 bg-emerald-600 hover:bg-emerald-500 text-white font-bold rounded-xl text-xs sm:text-sm transition">
                    Check Status
                </button>
            </form>
            <span class="text-[11px] text-stone-400 block mt-2">Instant status check for suits currently in cutting, stitching, or ready for pickup.</span>
        </div>
    </div>
</section>

<!-- 4 Core Pillars Strip -->
<section class="bg-stone-100 border-b border-stone-200 py-10 px-4 sm:px-6">
    <div class="max-w-6xl mx-auto grid grid-cols-2 md:grid-cols-4 gap-6 text-center">
        <div class="space-y-1">
            <div class="text-2xl font-black text-emerald-950 serif">10-Point</div>
            <div class="text-xs font-bold text-stone-700 uppercase tracking-wider">Precision Measurement</div>
            <p class="text-[11px] text-stone-500">Individual fit profile saved permanently.</p>
        </div>
        <div class="space-y-1">
            <div class="text-2xl font-black text-amber-600 serif">Gum Silai</div>
            <div class="text-xs font-bold text-stone-700 uppercase tracking-wider">Artisanal Finishing</div>
            <p class="text-[11px] text-stone-500">Concealed stitching seams & crisp edges.</p>
        </div>
        <div class="space-y-1">
            <div class="text-2xl font-black text-emerald-950 serif">24h Express</div>
            <div class="text-xs font-bold text-stone-700 uppercase tracking-wider">Turnaround Available</div>
            <p class="text-[11px] text-stone-500">Fast delivery for weddings and urgent events.</p>
        </div>
        <div class="space-y-1">
            <div class="text-2xl font-black text-amber-600 serif">100% Fit</div>
            <div class="text-xs font-bold text-stone-700 uppercase tracking-wider">Trial Guarantee</div>
            <p class="text-[11px] text-stone-500">Complimentary trial alterations on collection.</p>
        </div>
    </div>
</section>

<!-- Craftsmanship & Services Showcase -->
<section class="py-16 sm:py-24 px-4 sm:px-6 max-w-6xl mx-auto space-y-16">
    <div class="text-center space-y-3 max-w-2xl mx-auto">
        <span class="text-xs font-bold uppercase tracking-wider text-amber-600">Master Tailoring Services</span>
        <h2 class="serif text-3xl sm:text-4xl font-extrabold text-stone-900">Tailored Specifically For Your Body</h2>
        <p class="text-stone-600 text-sm leading-relaxed">
            We merge traditional Pakistani craftsmanship with modern comfort. Every customer's shoulder slope, chest drape, and posture is carefully accounted for.
        </p>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-3 gap-8">
        <!-- Card 1 -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="w-12 h-12 rounded-xl bg-emerald-50 text-emerald-800 flex items-center justify-center font-bold text-xl">
                ✂
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Bespoke Shalwar Kameez</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Traditional cut with custom collar (Ban, Chinese, or Soft shirt collar), tailored cuffs, side pockets, and choice of Gol (round) or Choras (square) daman.
            </p>
            <ul class="text-xs text-stone-500 space-y-1.5 pt-2 border-t border-stone-100">
                <li>• Hand-pressed fusible interlinings</li>
                <li>• Reinforced buttonholes & anchor stitching</li>
                <li>• Standard & Gum Silai options</li>
            </ul>
        </div>

        <!-- Card 2 -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="w-12 h-12 rounded-xl bg-amber-50 text-amber-800 flex items-center justify-center font-bold text-xl">
                👔
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Waistcoats & Prince Suits</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Structured formal waistcoats for Eid, weddings, and executive wear. Shaped to your chest with full inner canvassing and metallic or horn buttons.
            </p>
            <ul class="text-xs text-stone-500 space-y-1.5 pt-2 border-t border-stone-100">
                <li>• Jamawar, Velvet, Tropical Wool cuts</li>
                <li>• Satin lining with inner slip pockets</li>
                <li>• Contoured side shaping</li>
            </ul>
        </div>

        <!-- Card 3 -->
        <div class="bg-white rounded-2xl border border-stone-200 overflow-hidden shadow-sm hover:shadow-md transition space-y-4 p-6">
            <div class="w-12 h-12 rounded-xl bg-emerald-50 text-emerald-800 flex items-center justify-center font-bold text-xl">
                📐
            </div>
            <h3 class="serif text-xl font-bold text-stone-900">Bespoke Kurta Pajama</h3>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Effortless elegance with tailored straight or loose-cut Kurtas paired with Chooridar or Pajama trousers in premium cotton and wash-and-wear.
            </p>
            <ul class="text-xs text-stone-500 space-y-1.5 pt-2 border-t border-stone-100">
                <li>• Delicate front placket stitching</li>
                <li>• Lightweight breathable armhole drafting</li>
                <li>• Perfect ankle circumference</li>
            </ul>
        </div>
    </div>
</section>

<!-- Fine Cloth & Fabric Teaser -->
<section class="bg-emerald-950 text-white py-16 sm:py-24 px-4 sm:px-6">
    <div class="max-w-6xl mx-auto grid grid-cols-1 md:grid-cols-2 gap-12 items-center">
        <div class="space-y-6">
            <span class="text-xs font-bold uppercase tracking-wider text-amber-400">Available In-Store at Bisma Shopping Mall</span>
            <h2 class="serif text-3xl sm:text-5xl font-extrabold leading-tight text-stone-100">
                Premium Fabrics Hand-Selected for Durability & Drape
            </h2>
            <p class="text-stone-300 text-sm sm:text-base leading-relaxed">
                Whether you bring your own unstitched cloth or select from our verified in-house fabric bolts, our cutters inspect fabric grain, shrinkage allowance, and weight before making the first cut.
            </p>
            <div class="grid grid-cols-2 gap-4 pt-2 text-xs">
                <div class="bg-emerald-900/60 p-4 rounded-xl border border-emerald-800">
                    <span class="font-bold text-amber-300 block mb-1">Wash & Wear Blends</span>
                    <span class="text-stone-300">Wrinkle-resistant everyday luxury with all-day fall and crease recovery.</span>
                </div>
                <div class="bg-emerald-900/60 p-4 rounded-xl border border-emerald-800">
                    <span class="font-bold text-amber-300 block mb-1">Egyptian & Giza Cotton</span>
                    <span class="text-stone-300">Ultra-long staple 100% cotton for unbeatable summer coolness and softness.</span>
                </div>
            </div>
            <div class="pt-4">
                <a href="{{ route('public.cloth') }}" class="inline-flex items-center gap-2 px-6 py-3 bg-amber-600 hover:bg-amber-500 text-white font-bold rounded-xl transition text-sm">
                    Browse Fabric Collection &rarr;
                </a>
            </div>
        </div>

        <div class="bg-stone-900 border border-stone-800 rounded-3xl p-8 space-y-6 shadow-2xl">
            <h3 class="serif text-xl font-bold text-amber-300">The 10-Point Fitting Method</h3>
            <p class="text-stone-400 text-xs sm:text-sm">
                Every customer order slip records 10 dedicated measurements that ensure consistency across every order:
            </p>
            <div class="grid grid-cols-2 gap-3 text-xs font-mono">
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">1. Lambaai (Length)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">2. Tera (Shoulder)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">3. Chaati (Chest)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">4. Kamar (Waist)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">5. Ghaer (Daman)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">6. Baazu (Sleeve)</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">7. Gala / Ban Size</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">8. Shalwar Length</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">9. Paoncha Width</div>
                <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800 text-stone-300">10. Asan (Crotch)</div>
            </div>
        </div>
    </div>
</section>

<!-- Direct Consultation Enquiry CTA -->
<section class="py-16 sm:py-20 px-4 sm:px-6 bg-stone-50">
    <div class="max-w-4xl mx-auto bg-white border border-stone-200 rounded-3xl p-8 sm:p-12 shadow-sm grid grid-cols-1 md:grid-cols-2 gap-8 items-center">
        <div class="space-y-4">
            <span class="text-xs font-bold uppercase tracking-wider text-amber-600">Quick Consultation</span>
            <h2 class="serif text-3xl font-extrabold text-stone-900 leading-tight">Ready to Experience the Perfect Fit?</h2>
            <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                Send your details and required suit count. Our master tailor will contact you via WhatsApp with fabric suggestions and schedule your fitting at Bisma Shopping Mall.
            </p>
            <div class="space-y-2 text-xs text-stone-700">
                <div class="flex items-center gap-2">
                    <span class="text-emerald-700 font-bold">✓</span>
                    <span>No obligation consultation</span>
                </div>
                <div class="flex items-center gap-2">
                    <span class="text-emerald-700 font-bold">✓</span>
                    <span>Free fabric shrinkage & inspection</span>
                </div>
                <div class="flex items-center gap-2">
                    <span class="text-emerald-700 font-bold">✓</span>
                    <span>Personal measurement profile saved</span>
                </div>
            </div>
        </div>

        <form action="{{ route('public.enquire') }}" method="POST" class="space-y-3.5 bg-stone-50 p-6 rounded-2xl border border-stone-200">
            @csrf
            <div>
                <label class="block text-xs font-bold text-stone-700 uppercase mb-1">Your Full Name</label>
                <input type="text" name="name" required placeholder="e.g. Tariq Mehmood"
                       class="w-full bg-white border border-stone-300 rounded-lg px-3 py-2 text-xs text-stone-900 focus:outline-none focus:border-amber-500">
            </div>

            <div>
                <label class="block text-xs font-bold text-stone-700 uppercase mb-1">WhatsApp / Phone Number</label>
                <input type="tel" name="phone" required placeholder="0306-4571000"
                       class="w-full bg-white border border-stone-300 rounded-lg px-3 py-2 text-xs text-stone-900 focus:outline-none focus:border-amber-500">
            </div>

            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-bold text-stone-700 uppercase mb-1">Suit Count</label>
                    <input type="number" name="suit_count" value="1" min="1" max="20" required
                           class="w-full bg-white border border-stone-300 rounded-lg px-3 py-2 text-xs text-stone-900 focus:outline-none focus:border-amber-500">
                </div>
                <div>
                    <label class="block text-xs font-bold text-stone-700 uppercase mb-1">Email (Optional)</label>
                    <input type="email" name="email" placeholder="Optional"
                           class="w-full bg-white border border-stone-300 rounded-lg px-3 py-2 text-xs text-stone-900 focus:outline-none focus:border-amber-500">
                </div>
            </div>

            <div>
                <label class="block text-xs font-bold text-stone-700 uppercase mb-1">Requirements / Notes</label>
                <textarea name="message" rows="2" placeholder="e.g. 2 Shalwar Kameez with Ban collar, Eid delivery..."
                          class="w-full bg-white border border-stone-300 rounded-lg px-3 py-2 text-xs text-stone-900 focus:outline-none focus:border-amber-500"></textarea>
            </div>

            <button type="submit" class="w-full py-2.5 bg-emerald-800 hover:bg-emerald-700 text-white font-bold rounded-lg text-xs tracking-wide transition shadow-sm">
                Submit Consultation Request
            </button>
        </form>
    </div>
</section>
@endsection
