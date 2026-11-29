@extends('public.layouts.app')

@section('title', 'Visit Bisma Tailors — Location & Contact Information')
@section('meta_description', 'Visit Bisma Tailors at Bisma Shopping Mall. Book personal fittings, drop off unstitched fabric, or discuss custom gents tailoring with our master tailor.')

@section('content')
<!-- Header Banner -->
<section class="bg-emerald-950 text-white py-14 px-4 sm:px-6 text-center">
    <div class="max-w-3xl mx-auto space-y-4">
        <span class="text-xs font-bold uppercase tracking-widest text-amber-400">Personal Fitting & Drop-Off</span>
        <h1 class="serif text-3xl sm:text-5xl font-extrabold text-stone-100">Visit Bisma Tailors</h1>
        <p class="text-stone-300 text-sm sm:text-base leading-relaxed">
            Drop off your unstitched cloth, explore fabrics in person, or get your 10-point measurement profile recorded by our senior cutter at Bisma Shopping Mall.
        </p>
    </div>
</section>

<!-- Content Section -->
<section class="max-w-5xl mx-auto px-4 sm:px-6 py-16">
    <div class="grid grid-cols-1 md:grid-cols-2 gap-12">
        
        <!-- Left: Shop Details & Contact Info -->
        <div class="space-y-8">
            <div class="space-y-3">
                <span class="text-xs font-bold uppercase tracking-wider text-amber-600">Physical Store</span>
                <h2 class="serif text-3xl font-extrabold text-stone-900">Shop Location & Timings</h2>
                <p class="text-stone-600 text-xs sm:text-sm leading-relaxed">
                    Conveniently located inside Bisma Shopping Mall with full fitting room facilities, fabric displays, and direct master cutter consultation.
                </p>
            </div>

            <div class="bg-white p-6 rounded-2xl border border-stone-200 shadow-sm space-y-5 text-xs text-stone-700">
                <div class="flex items-start gap-3">
                    <span class="text-xl text-emerald-800">📍</span>
                    <div>
                        <strong class="text-stone-900 block text-sm">Bisma Tailors</strong>
                        <span class="text-stone-600">Bisma Shopping Mall Ecosystem</span>
                    </div>
                </div>

                <div class="flex items-start gap-3">
                    <span class="text-xl text-emerald-800">🕒</span>
                    <div>
                        <strong class="text-stone-900 block text-sm">Operating Hours</strong>
                        <span class="text-stone-600">Monday &ndash; Sunday: 11:00 AM &ndash; 10:30 PM (Open 7 Days)</span>
                    </div>
                </div>

                <div class="flex items-start gap-3">
                    <span class="text-xl text-emerald-800">📞</span>
                    <div>
                        <strong class="text-stone-900 block text-sm">Direct Phone & WhatsApp</strong>
                        <span class="text-stone-600">0306-4571000</span>
                    </div>
                </div>
            </div>

            <!-- WhatsApp Action Card -->
            <div class="bg-emerald-900 text-white p-6 rounded-2xl border border-emerald-800 space-y-4">
                <h3 class="serif text-lg font-bold text-amber-300">Need Immediate Advice?</h3>
                <p class="text-stone-300 text-xs leading-relaxed">
                    Have questions about suit yardage requirements, urgent delivery turnaround, or fabric matching? Message our head tailor directly on WhatsApp.
                </p>
                <a href="https://wa.me/923064571000?text=Hello%20Bisma%20Tailors,%20I%20have%20an%20inquiry%20regarding%20stitching." target="_blank"
                   class="inline-flex items-center justify-center gap-2 w-full py-3 bg-amber-600 hover:bg-amber-500 text-white font-bold rounded-xl text-xs shadow-md transition">
                    <span>Chat Directly on WhatsApp &rarr;</span>
                </a>
            </div>
        </div>

        <!-- Right: Consultation / Booking Form -->
        <div class="bg-white p-6 sm:p-8 rounded-3xl border border-stone-200 shadow-sm space-y-6">
            <div class="space-y-2">
                <span class="text-xs font-bold uppercase tracking-wider text-amber-600">Online Consultation</span>
                <h2 class="serif text-2xl font-bold text-stone-900">Send an Enquiry or Booking</h2>
                <p class="text-stone-600 text-xs leading-relaxed">
                    Submit your tailoring requirements below. We will confirm your fitting slot and provide price estimates.
                </p>
            </div>

            <form action="{{ route('public.enquire') }}" method="POST" class="space-y-4 text-xs">
                @csrf
                <div>
                    <label class="block font-bold text-stone-700 uppercase text-[11px] mb-1">Full Name <span class="text-rose-500">*</span></label>
                    <input type="text" name="name" required placeholder="e.g. Ahsan Malik"
                           class="w-full bg-stone-50 border border-stone-300 rounded-xl px-3.5 py-2.5 text-stone-900 focus:outline-none focus:border-amber-500 text-xs">
                </div>

                <div>
                    <label class="block font-bold text-stone-700 uppercase text-[11px] mb-1">Mobile / WhatsApp Number <span class="text-rose-500">*</span></label>
                    <input type="tel" name="phone" required placeholder="0306-4571000"
                           class="w-full bg-stone-50 border border-stone-300 rounded-xl px-3.5 py-2.5 text-stone-900 focus:outline-none focus:border-amber-500 text-xs">
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div>
                        <label class="block font-bold text-stone-700 uppercase text-[11px] mb-1">Quantity of Suits <span class="text-rose-500">*</span></label>
                        <input type="number" name="suit_count" value="1" min="1" max="50" required
                               class="w-full bg-stone-50 border border-stone-300 rounded-xl px-3.5 py-2.5 text-stone-900 focus:outline-none focus:border-amber-500 text-xs">
                    </div>

                    <div>
                        <label class="block font-bold text-stone-700 uppercase text-[11px] mb-1">Email Address (Optional)</label>
                        <input type="email" name="email" placeholder="customer@example.com"
                               class="w-full bg-stone-50 border border-stone-300 rounded-xl px-3.5 py-2.5 text-stone-900 focus:outline-none focus:border-amber-500 text-xs">
                    </div>
                </div>

                <div>
                    <label class="block font-bold text-stone-700 uppercase text-[11px] mb-1">Stitching Details / Special Instructions</label>
                    <textarea name="message" rows="3" placeholder="Tell us about desired styles (Ban collar, gum silai, waistcoat, etc.) or preferred delivery date..."
                              class="w-full bg-stone-50 border border-stone-300 rounded-xl px-3.5 py-2.5 text-stone-900 focus:outline-none focus:border-amber-500 text-xs"></textarea>
                </div>

                <button type="submit" class="w-full py-3 bg-emerald-800 hover:bg-emerald-700 text-white font-bold rounded-xl text-xs tracking-wider uppercase transition shadow-md">
                    Submit Tailoring Enquiry
                </button>
            </form>
        </div>

    </div>
</section>
@endsection
