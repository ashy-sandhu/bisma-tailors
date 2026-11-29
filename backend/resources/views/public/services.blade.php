@extends('public.layouts.app')

@section('title', 'Bespoke Tailoring Services & Pricing — Bisma Tailors')
@section('meta_description', 'Discover bespoke tailoring services at Bisma Tailors, Bisma Shopping Mall. Shalwar Kameez, Gum Silai, designer Waistcoats, and Kurta Pajama.')

@section('content')
<!-- Header Banner -->
<section class="bg-emerald-950 text-white py-14 px-4 sm:px-6 text-center">
    <div class="max-w-3xl mx-auto space-y-4">
        <span class="text-xs font-bold uppercase tracking-widest text-amber-400">Master Craftsmanship</span>
        <h1 class="serif text-3xl sm:text-5xl font-extrabold text-stone-100">Bespoke Tailoring Services</h1>
        <p class="text-stone-300 text-sm sm:text-base leading-relaxed">
            Every garment crafted at Bisma Tailors is drafted individually to your exact body geometry. No generic pre-cut templates, no corner-cutting.
        </p>
    </div>
</section>

<!-- Detailed Service Cards -->
<section class="max-w-5xl mx-auto px-4 sm:px-6 py-16 space-y-12">

    <!-- 1. Gents Shalwar Kameez -->
    <div class="bg-white rounded-2xl border border-stone-200 p-6 sm:p-8 shadow-sm grid grid-cols-1 md:grid-cols-3 gap-6">
        <div class="space-y-3">
            <span class="px-2.5 py-1 bg-emerald-50 text-emerald-800 text-xs font-bold rounded">Signature Service</span>
            <h2 class="serif text-2xl font-bold text-stone-900">Bespoke Gents Shalwar Kameez</h2>
            <div class="text-xl font-extrabold text-emerald-800">From Rs. 1,200 <span class="text-xs text-stone-500 font-normal">/ suit</span></div>
            <p class="text-stone-600 text-xs leading-relaxed">
                Our classic and most popular service. Perfect for daily wear, office elegance, Jummah prayer, and formal occasions.
            </p>
            <div class="text-xs text-stone-500">Standard Turnaround: <strong>3 – 5 Days</strong></div>
        </div>

        <div class="md:col-span-2 space-y-4 text-xs text-stone-700">
            <h3 class="font-bold text-stone-900 uppercase tracking-wider text-[11px]">Included Specifications</h3>
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div class="bg-stone-50 p-3 rounded-xl border border-stone-200">
                    <strong class="text-stone-900 block mb-1">Collar / Gala Choices:</strong>
                    Traditional Ban, Chinese Band, High-Stand Ban, or Soft Shirt Collar with German fusible interlining.
                </div>
                <div class="bg-stone-50 p-3 rounded-xl border border-stone-200">
                    <strong class="text-stone-900 block mb-1">Cuffs & Sleeves:</strong>
                    Square Cut Cuff, Rounded French Cuff, Classic Sleeve Hem, or Double Button arrangement.
                </div>
                <div class="bg-stone-50 p-3 rounded-xl border border-stone-200">
                    <strong class="text-stone-900 block mb-1">Daman (Ghaer) Styling:</strong>
                    Classic Gol (Round) Daman with hand hem, or Crisp Choras (Square) Daman.
                </div>
                <div class="bg-stone-50 p-3 rounded-xl border border-stone-200">
                    <strong class="text-stone-900 block mb-1">Pockets & Placket:</strong>
                    Choice of 1 Front Pocket + 1 Side Pocket, 2 Side Pockets, or concealed inner security pocket.
                </div>
            </div>
        </div>
    </div>

    <!-- 2. Gum Silai (Concealed Stitching Finish) -->
    <div class="bg-stone-900 text-stone-100 rounded-2xl border border-stone-800 p-6 sm:p-8 shadow-md grid grid-cols-1 md:grid-cols-3 gap-6">
        <div class="space-y-3">
            <span class="px-2.5 py-1 bg-amber-500/20 text-amber-300 border border-amber-500/30 text-xs font-bold rounded">Artisanal Mastercraft</span>
            <h2 class="serif text-2xl font-bold text-white">Gum Silai (Concealed Seams)</h2>
            <div class="text-xl font-extrabold text-amber-400">+ Rs. 300 – 500 <span class="text-xs text-stone-400 font-normal">/ suit add-on</span></div>
            <p class="text-stone-300 text-xs leading-relaxed">
                Concealed seam stitching where raw fabric edges are folded inside and stitched invisibly. Zero raw thread exposure on the inner garment.
            </p>
        </div>

        <div class="md:col-span-2 space-y-4 text-xs text-stone-300">
            <h3 class="font-bold text-amber-400 uppercase tracking-wider text-[11px]">Why Choose Gum Silai?</h3>
            <ul class="space-y-2 text-stone-300">
                <li class="flex items-start gap-2">
                    <span class="text-amber-400 font-bold">✦</span>
                    <span><strong>Unrivaled Inner Comfort:</strong> No rough edges rub against the skin, especially essential for luxury cotton and sensitive summer fabrics.</span>
                </li>
                <li class="flex items-start gap-2">
                    <span class="text-amber-400 font-bold">✦</span>
                    <span><strong>Superior Seam Longevity:</strong> Prevents fabric fraying in high-friction washing and tumble drying cycles.</span>
                </li>
                <li class="flex items-start gap-2">
                    <span class="text-amber-400 font-bold">✦</span>
                    <span><strong>Crisp, Tailored Silhouette:</strong> Gives collars, plackets, and side slits a rigid, sharp architectural line that maintains its press longer.</span>
                </li>
            </ul>
        </div>
    </div>

    <!-- 3. Formal Waistcoats & Kurta -->
    <div class="bg-white rounded-2xl border border-stone-200 p-6 sm:p-8 shadow-sm grid grid-cols-1 md:grid-cols-3 gap-6">
        <div class="space-y-3">
            <span class="px-2.5 py-1 bg-amber-50 text-amber-800 text-xs font-bold rounded">Executive & Festive</span>
            <h2 class="serif text-2xl font-bold text-stone-900">Designer Waistcoats (Waskat)</h2>
            <div class="text-xl font-extrabold text-stone-900">From Rs. 1,800 <span class="text-xs text-stone-500 font-normal">/ piece</span></div>
            <p class="text-stone-600 text-xs leading-relaxed">
                Hand-cut, fully lined waistcoats tailored to hug your upper torso and chest without bunching or wrinkling when standing or seated.
            </p>
        </div>

        <div class="md:col-span-2 space-y-3 text-xs text-stone-700">
            <h3 class="font-bold text-stone-900 uppercase tracking-wider text-[11px]">Finishing Details</h3>
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div class="border border-stone-200 p-3 rounded-lg">
                    <span class="font-bold block text-stone-900 mb-1">Inner Canvassing:</span>
                    Reinforced breast chest piece providing structured body and chest definition.
                </div>
                <div class="border border-stone-200 p-3 rounded-lg">
                    <span class="font-bold block text-stone-900 mb-1">Pocket Styling:</span>
                    Double jet pockets, single breast welt pocket with pocket-square depth.
                </div>
                <div class="border border-stone-200 p-3 rounded-lg">
                    <span class="font-bold block text-stone-900 mb-1">Linings & Back Strap:</span>
                    Breathable silk/satin lining with adjustable brass back cinch buckle.
                </div>
                <div class="border border-stone-200 p-3 rounded-lg">
                    <span class="font-bold block text-stone-900 mb-1">Buttons:</span>
                    Choice of metallic engraved buttons, matte bone buttons, or fabric-covered buttons.
                </div>
            </div>
        </div>
    </div>

    <!-- 4. Express Turnaround Option -->
    <div class="bg-emerald-50 border border-emerald-200 rounded-2xl p-6 text-center space-y-3">
        <h3 class="serif text-xl font-bold text-emerald-950">Urgent Wedding or Travel Delivery?</h3>
        <p class="text-stone-700 text-xs max-w-xl mx-auto leading-relaxed">
            We provide a dedicated <strong>24-Hour Express Stitching Service</strong> for clients with urgent travel dates or sudden wedding invitations. Handled directly by our senior cutter.
        </p>
        <div>
            <a href="https://wa.me/923064571000?text=Hello%20Bisma%20Tailors,%20I%20need%20urgent%20express%20stitching." target="_blank"
               class="inline-flex items-center gap-2 px-5 py-2.5 bg-emerald-800 hover:bg-emerald-700 text-white rounded-xl font-bold text-xs shadow-sm transition">
                Inquire About Express Delivery
            </a>
        </div>
    </div>

</section>
@endsection
