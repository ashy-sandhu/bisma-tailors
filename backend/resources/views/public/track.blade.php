@extends('public.layouts.app')

@section('title', 'Track Your Suit Order — Bisma Tailors')
@section('meta_description', 'Track the real-time stitching status of your suit order at Bisma Tailors. Check cutting, stitching, and collection readiness.')

@section('content')
<!-- Header Banner -->
<section class="bg-emerald-950 text-white py-14 px-4 sm:px-6 text-center">
    <div class="max-w-3xl mx-auto space-y-4">
        <span class="text-xs font-bold uppercase tracking-widest text-amber-400">Live Workshop Tracker</span>
        <h1 class="serif text-3xl sm:text-5xl font-extrabold text-stone-100">Track Your Suit Order</h1>
        <p class="text-stone-300 text-sm sm:text-base leading-relaxed">
            Check the real-time progress of your bespoke garments from cutting table to pressing and collection.
        </p>
    </div>
</section>

<section class="max-w-3xl mx-auto px-4 sm:px-6 py-12 space-y-8">

    <!-- Search Form -->
    <div class="bg-white rounded-2xl border border-stone-200 p-6 sm:p-8 shadow-sm space-y-4">
        <form action="{{ route('public.track') }}" method="GET" class="flex flex-col sm:flex-row gap-3">
            <input type="text" name="slip_number" value="{{ $slip }}" placeholder="Enter Slip # (e.g. BT-1001 or 1001)" required
                   class="flex-1 bg-stone-50 border border-stone-300 rounded-xl px-4 py-3 text-xs sm:text-sm text-stone-900 focus:outline-none focus:border-amber-500 font-mono">
            <button type="submit" class="px-7 py-3 bg-emerald-800 hover:bg-emerald-700 text-white font-bold rounded-xl text-xs sm:text-sm transition shadow-sm">
                Track Order
            </button>
        </form>
        <span class="text-[11px] text-stone-400 block">Your slip number is printed at the top of your paper receipt or provided in your booking confirmation.</span>
    </div>

    @if(!empty($slip) && $order)
    <!-- Order Result Card -->
    <div class="bg-white rounded-3xl border border-stone-200 overflow-hidden shadow-md space-y-6">
        <!-- Top Slip Info -->
        <div class="bg-emerald-900 text-white p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
                <span class="text-xs text-amber-300 uppercase tracking-widest font-mono font-bold block mb-1">Official Slip Number</span>
                <span class="text-2xl font-black font-mono tracking-wider">{{ $order->order_number }}</span>
            </div>
            <div class="text-left sm:text-right text-xs space-y-1">
                <div>Order Booked: <strong class="text-stone-200">{{ \Carbon\Carbon::parse($order->order_date)->format('d M Y') }}</strong></div>
                <div>Promised Delivery: <strong class="text-amber-300 font-semibold">{{ \Carbon\Carbon::parse($order->promised_delivery_date)->format('d M Y') }}</strong></div>
                <div>Quantity: <strong class="text-stone-200">{{ $order->suit_quantity }} Suit(s)</strong></div>
            </div>
        </div>

        <!-- Visual Progress Stepper -->
        <div class="p-6 sm:p-8 space-y-6">
            <h3 class="text-xs font-bold uppercase tracking-wider text-stone-500">Live Stitching Progression</h3>

            @php
                $stages = [
                    'received' => ['label' => 'Order Booked', 'desc' => 'Logged into workroom queue'],
                    'cutting' => ['label' => 'Master Cutting', 'desc' => 'Pattern drafting & fabric cutting'],
                    'stitching' => ['label' => 'On Stitching Floor', 'desc' => 'Needlework, assembly & gum silai'],
                    'ready' => ['label' => 'Ready for Pickup', 'desc' => 'Hand-pressed & inspected on rack'],
                    'delivered' => ['label' => 'Collected / Handed Over', 'desc' => 'Delivered to customer'],
                ];

                $orderStatus = strtolower($order->status);
                $stageKeys = array_keys($stages);
                $currentIndex = array_search($orderStatus, $stageKeys);
                if ($currentIndex === false) $currentIndex = 0;
            @endphp

            <div class="grid grid-cols-1 sm:grid-cols-5 gap-3">
                @foreach($stages as $key => $stage)
                    @php
                        $stageIdx = array_search($key, $stageKeys);
                        $isPast = $stageIdx < $currentIndex;
                        $isCurrent = $stageIdx === $currentIndex;
                    @endphp
                    <div class="p-3.5 rounded-xl border text-center transition {{ $isCurrent ? 'bg-amber-50 border-amber-400 ring-2 ring-amber-400/20' : ($isPast ? 'bg-emerald-50/60 border-emerald-300' : 'bg-stone-50 border-stone-200 opacity-60') }}">
                        <div class="w-7 h-7 mx-auto rounded-full flex items-center justify-center text-xs font-bold mb-2 {{ $isCurrent ? 'bg-amber-500 text-white' : ($isPast ? 'bg-emerald-600 text-white' : 'bg-stone-200 text-stone-500') }}">
                            @if($isPast) ✓ @else {{ $stageIdx + 1 }} @endif
                        </div>
                        <span class="block text-xs font-bold {{ $isCurrent ? 'text-amber-900' : ($isPast ? 'text-emerald-950' : 'text-stone-600') }}">{{ $stage['label'] }}</span>
                        <span class="text-[10px] text-stone-500 block mt-1 leading-tight">{{ $stage['desc'] }}</span>
                    </div>
                @endforeach
            </div>

            <!-- Ready for Pickup Alert -->
            @if($orderStatus === 'ready')
            <div class="bg-amber-50 border border-amber-300 rounded-2xl p-4 flex items-center gap-3 text-xs text-amber-950">
                <span class="text-2xl">🎉</span>
                <div>
                    <strong>Your suits are ready for trial & collection!</strong>
                    <div class="text-[11px] text-amber-800">Please visit our counter at Bisma Shopping Mall with your slip number for your trial fitting.</div>
                </div>
            </div>
            @endif

            <!-- Collection Instructions -->
            <div class="bg-stone-50 p-4 rounded-xl border border-stone-200 text-xs text-stone-600 space-y-1">
                <strong>Collection Location:</strong>
                <p>Bisma Tailors &bull; Bisma Shopping Mall &bull; Open 11:00 AM &ndash; 10:30 PM Daily.</p>
                <p>Questions? Call our master tailor at <strong>0306-4571000</strong>.</p>
            </div>
        </div>
    </div>
    @elseif(!empty($slip) && !$order)
    <!-- Not Found Card -->
    <div class="bg-white rounded-2xl border border-rose-200 p-8 text-center space-y-3">
        <div class="w-12 h-12 mx-auto rounded-full bg-rose-50 text-rose-600 flex items-center justify-center font-bold text-xl">
            ✕
        </div>
        <h3 class="serif text-xl font-bold text-stone-900">Order Slip Not Found</h3>
        <p class="text-stone-600 text-xs sm:text-sm max-w-md mx-auto">
            We could not find an active suit order matching <strong>"{{ $slip }}"</strong>. Please check the slip number on your receipt or message us on WhatsApp.
        </p>
        <div class="pt-2">
            <a href="https://wa.me/923064571000?text=Hello%20Bisma%20Tailors,%20I%20am%20trying%20to%20track%20my%20order%20{{ urlencode($slip) }}" target="_blank"
               class="inline-flex items-center gap-2 px-5 py-2.5 bg-emerald-800 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold transition">
                Inquire via WhatsApp &rarr;
            </a>
        </div>
    </div>
    @endif

</section>
@endsection

