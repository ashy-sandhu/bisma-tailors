@extends('workroom.layouts.app')

@section('title', 'Customer: ' . $customer->name)

@section('content')
    <div class="flex items-center gap-3 pb-2 border-b border-stone-800">
        <a href="{{ route('workroom.customers.index') }}" class="text-stone-400 hover:text-stone-200 text-xs font-semibold">&larr; Back to Directory</a>
        <span class="text-stone-700">|</span>
        <h1 class="text-lg font-bold text-stone-100">{{ $customer->name }}</h1>
        <span class="mono text-xs text-stone-500 font-semibold">{{ $customer->customer_number }}</span>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <!-- Left: Edit Contact & Measurement Profile Form -->
        <div class="lg:col-span-2 space-y-6">
            @php $m = $customer->measurements->first(); @endphp
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-5 space-y-4">
                <div class="flex items-center justify-between border-b border-stone-800 pb-3">
                    <div>
                        <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Reusable Master Measurements (Inches)</h2>
                        <p class="text-[11px] text-stone-400">These measurements are pre-filled when this customer books new orders.</p>
                    </div>
                    <span class="px-2 py-0.5 bg-amber-500/10 text-amber-400 text-[10px] font-bold rounded border border-amber-500/30">
                        Default Profile
                    </span>
                </div>

                <form action="{{ route('workroom.customers.measurements', $customer->id) }}" method="POST" class="space-y-4 text-xs">
                    @csrf
                    <div class="grid grid-cols-2 sm:grid-cols-5 gap-3">
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Lambaai (Length)</label>
                            <input type="text" name="lambaai" value="{{ $m->lambaai ?? '' }}" placeholder="40"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Tera (Shoulder)</label>
                            <input type="text" name="tera" value="{{ $m->tera ?? '' }}" placeholder="18"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Chaati (Chest)</label>
                            <input type="text" name="chaati" value="{{ $m->chaati ?? '' }}" placeholder="44"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Kamar (Waist)</label>
                            <input type="text" name="kamar" value="{{ $m->kamar ?? '' }}" placeholder="38"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Ghaer (Daman)</label>
                            <input type="text" name="ghaer" value="{{ $m->ghaer ?? '' }}" placeholder="24"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Baazu (Sleeve)</label>
                            <input type="text" name="baazu" value="{{ $m->baazu ?? '' }}" placeholder="24.5"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Gala / Ban</label>
                            <input type="text" name="gala" value="{{ $m->gala ?? '' }}" placeholder="16"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Cuff Width</label>
                            <input type="text" name="cuff_width" value="{{ $m->cuff_width ?? '' }}" placeholder="9.5"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Shalwar Length</label>
                            <input type="text" name="shalwar_length" value="{{ $m->shalwar_length ?? '' }}" placeholder="39"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Paoncha</label>
                            <input type="text" name="paoncha" value="{{ $m->paoncha ?? '' }}" placeholder="8.5"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Asan (Crotch)</label>
                            <input type="text" name="asan" value="{{ $m->asan ?? '' }}" placeholder="16"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2.5 py-1.5 text-stone-100 font-mono font-bold text-xs focus:outline-none focus:border-amber-500">
                        </div>
                    </div>

                    <div class="grid grid-cols-2 sm:grid-cols-5 gap-3 pt-2">
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Collar</label>
                            <select name="collar_type" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs">
                                <option value="Ban" {{ ($m->collar_type ?? '') === 'Ban' ? 'selected' : '' }}>Ban</option>
                                <option value="Shirt Collar" {{ ($m->collar_type ?? '') === 'Shirt Collar' ? 'selected' : '' }}>Shirt Collar</option>
                                <option value="Half Ban" {{ ($m->collar_type ?? '') === 'Half Ban' ? 'selected' : '' }}>Half Ban</option>
                            </select>
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Cuffs</label>
                            <select name="cuff_style" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs">
                                <option value="Cut Cuff" {{ ($m->cuff_style ?? '') === 'Cut Cuff' ? 'selected' : '' }}>Cut Cuff</option>
                                <option value="Straight Cuff" {{ ($m->cuff_style ?? '') === 'Straight Cuff' ? 'selected' : '' }}>Straight Cuff</option>
                                <option value="Double Cuff" {{ ($m->cuff_style ?? '') === 'Double Cuff' ? 'selected' : '' }}>Double Cuff</option>
                            </select>
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Pockets</label>
                            <input type="text" name="pocket_style" value="{{ $m->pocket_style ?? '1 Front, 1 Side' }}" placeholder="e.g. 1 Front, 2 Side, Shalwar"
                                class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs">
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Daman</label>
                            <select name="daman_style" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs">
                                <option value="Gol (Round)" {{ ($m->daman_style ?? '') === 'Gol (Round)' ? 'selected' : '' }}>Gol (Round)</option>
                                <option value="Choras (Square)" {{ ($m->daman_style ?? '') === 'Choras (Square)' ? 'selected' : '' }}>Choras (Square)</option>
                            </select>
                        </div>
                        <div>
                            <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Stitch Type</label>
                            <select name="stitch_type" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs">
                                <option value="Single Silai" {{ ($m->stitch_type ?? '') === 'Single Silai' ? 'selected' : '' }}>Single Silai</option>
                                <option value="Double Silai" {{ ($m->stitch_type ?? '') === 'Double Silai' ? 'selected' : '' }}>Double Silai</option>
                                <option value="Tirpai" {{ ($m->stitch_type ?? '') === 'Tirpai' ? 'selected' : '' }}>Tirpai</option>
                                <option value="Gum Silai" {{ ($m->stitch_type ?? '') === 'Gum Silai' ? 'selected' : '' }}>Gum Silai</option>
                            </select>
                        </div>
                    </div>

                    <div>
                        <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Customer Preferences & Notes</label>
                        <textarea name="special_instructions" rows="2" placeholder="e.g. gum silai, loose armholes..."
                            class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-200 text-xs focus:outline-none focus:border-amber-500">{{ $m->special_instructions ?? '' }}</textarea>
                    </div>

                    <div class="text-right">
                        <button type="submit" class="px-4 py-2 bg-amber-600 hover:bg-amber-500 text-white font-bold rounded-lg transition text-xs">
                            Save Measurement Profile
                        </button>
                    </div>
                </form>
            </div>

            <!-- Past Order History Table -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800">
                    <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Past Order Slips ({{ $customer->orders->count() }})</h2>
                </div>
                <div class="divide-y divide-stone-800 text-xs">
                    @forelse($customer->orders as $ord)
                        <div class="p-3.5 flex items-center justify-between hover:bg-stone-800/30 transition">
                            <div class="flex items-center gap-3">
                                <span class="mono font-bold text-stone-100">{{ $ord->order_number }}</span>
                                <span class="text-stone-400">{{ $ord->suit_quantity }} Suit(s) &bull; Rs. {{ number_format($ord->total_amount) }}</span>
                            </div>
                            <div class="flex items-center gap-4">
                                <span class="text-[11px] font-bold {{ $ord->balance_due > 0 ? 'text-amber-400' : 'text-emerald-400' }}">
                                    {{ $ord->balance_due > 0 ? 'Due: Rs. ' . number_format($ord->balance_due) : 'Paid' }}
                                </span>
                                <span class="text-[10px] uppercase font-bold px-2 py-0.5 bg-stone-800 rounded text-stone-300">
                                    {{ $ord->status }}
                                </span>
                                <a href="{{ route('workroom.orders.show', $ord->id) }}" class="text-amber-400 hover:underline text-xs">
                                    View Slip &rarr;
                                </a>
                            </div>
                        </div>
                    @empty
                        <div class="p-6 text-center text-xs text-stone-500">No orders recorded for this customer yet.</div>
                    @endforelse
                </div>
            </div>
        </div>

        <!-- Right: Customer Contact Information -->
        <div class="space-y-6">
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-5 space-y-4 text-xs">
                <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Customer Profile Details</h3>
                <form action="{{ route('workroom.customers.update', $customer->id) }}" method="POST" class="space-y-3">
                    @csrf
                    @method('PUT')
                    <div>
                        <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Full Name</label>
                        <input type="text" name="name" value="{{ $customer->name }}" required
                            class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-100 font-bold focus:outline-none focus:border-amber-500">
                    </div>
                    <div>
                        <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Primary Phone</label>
                        <input type="text" name="phone" value="{{ $customer->phone }}" required
                            class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-100 font-mono focus:outline-none focus:border-amber-500">
                    </div>
                    <div>
                        <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Alternate Phone</label>
                        <input type="text" name="alternate_phone" value="{{ $customer->alternate_phone ?? '' }}"
                            class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-300 font-mono focus:outline-none focus:border-amber-500">
                    </div>
                    <div>
                        <label class="text-[10px] text-stone-400 uppercase font-bold block mb-1">Customer Address / City</label>
                        <textarea name="notes" rows="2" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-300 focus:outline-none focus:border-amber-500">{{ $customer->notes ?? '' }}</textarea>
                    </div>
                    <button type="submit" class="w-full py-2 bg-stone-800 hover:bg-stone-700 text-stone-200 font-bold rounded-lg transition">
                        Update Contact Info
                    </button>
                </form>

                <div class="pt-2 border-t border-stone-800">
                    @if($customer->phone)
                        <a href="https://wa.me/{{ preg_replace('/\D+/', '', $customer->phone) }}" target="_blank"
                           class="w-full py-2 bg-emerald-950 border border-emerald-800 text-emerald-300 font-bold rounded-lg text-center block transition hover:bg-emerald-900">
                            Open Customer WhatsApp
                        </a>
                    @endif
                </div>
            </div>
        </div>
    </div>
@endsection

