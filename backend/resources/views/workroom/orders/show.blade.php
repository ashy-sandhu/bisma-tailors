@extends('workroom.layouts.app')

@section('title', 'Slip ' . $order->order_number)

@section('content')
    <!-- Top Action Header -->
    <div class="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 pb-2 border-b border-stone-800">
        <div class="flex items-center gap-3">
            <a href="{{ route('workroom.orders.index') }}" class="text-stone-400 hover:text-stone-200 text-xs font-semibold">&larr; Back to Orders</a>
            <span class="text-stone-700">|</span>
            <span class="mono text-lg font-bold text-amber-400">{{ $order->order_number }}</span>
            <span class="px-2.5 py-0.5 rounded text-[11px] font-bold uppercase tracking-wider
                {{ $order->status === 'delivered' ? 'bg-emerald-950 text-emerald-400 border border-emerald-800' :
                   ($order->status === 'ready' ? 'bg-teal-950 text-teal-300 border border-teal-800' :
                   ($order->status === 'stitching' ? 'bg-amber-950 text-amber-400 border border-amber-800' :
                   ($order->status === 'cutting' ? 'bg-sky-950 text-sky-400 border border-sky-800' : 'bg-stone-800 text-stone-300'))) }}">
                {{ $order->status }}
            </span>
        </div>

        <div class="flex items-center gap-2">
            <a href="{{ route('workroom.orders.print', $order->id) }}" target="_blank"
               class="px-3 py-1.5 bg-stone-800 hover:bg-stone-700 text-stone-200 rounded-lg text-xs font-semibold transition">
                Print Thermal Slip
            </a>
            @if($order->customer && $order->customer->phone)
                <a href="https://wa.me/{{ preg_replace('/\D+/', '', $order->customer->phone) }}?text={{ urlencode('Salam ' . $order->customer->name . ', update on your Bisma Tailors order slip ' . $order->order_number . ': ' . strtoupper($order->status) . '. Total: Rs. ' . number_format($order->total_amount) . ', Balance Due: Rs. ' . number_format($order->balance_due) . '.') }}"
                   target="_blank" class="px-3 py-1.5 bg-emerald-800 hover:bg-emerald-700 text-white rounded-lg text-xs font-semibold transition">
                    WhatsApp Customer
                </a>
            @endif
        </div>
    </div>

    <!-- 2-Column Detailed Layout -->
    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <!-- Left 2 Cols: Customer & Measurements Snapshot -->
        <div class="lg:col-span-2 space-y-6">
            <!-- Customer Card -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-4 space-y-3">
                <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Customer Details</h3>
                <div class="grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs">
                    <div>
                        <div class="text-[11px] text-stone-500">Name</div>
                        <div class="font-bold text-stone-100 text-sm mt-0.5">{{ $order->customer->name ?? 'Walk-in Customer' }}</div>
                    </div>
                    <div>
                        <div class="text-[11px] text-stone-500">Primary Phone</div>
                        <div class="font-mono text-stone-200 mt-0.5">{{ $order->customer->phone ?? '—' }}</div>
                    </div>
                    <div>
                        <div class="text-[11px] text-stone-500">Promised Handover Date</div>
                        <div class="font-bold text-amber-400 mt-0.5">{{ $order->promised_delivery_date->format('l, d M Y') }}</div>
                    </div>
                </div>
            </div>

            <!-- 10-Point Measurement Snapshot Sheet -->
            @php $m = $order->measurementSnapshot; @endphp
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800 flex items-center justify-between">
                    <div>
                        <h3 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Order Measurements Snapshot (Inches)</h3>
                        <p class="text-[11px] text-stone-500">Immutable record captured at time of intake.</p>
                    </div>
                    <span class="px-2 py-0.5 bg-amber-500/10 text-amber-400 text-[10px] font-bold rounded border border-amber-500/20">
                        Snapshot Locked
                    </span>
                </div>
                <div class="p-4">
                    <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3 text-xs">
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Lambaai (Length)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->lambaai ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Tera (Shoulder)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->tera ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Chaati (Chest)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->chaati ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Kamar (Waist)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->kamar ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Ghaer (Daman)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->ghaer ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Baazu (Sleeve)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->baazu ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Gala / Ban</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->gala ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Cuff Width</span>
                            <span class="font-mono font-bold text-amber-300 text-sm">{{ $m->cuff_width ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Shalwar Length</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->shalwar_length ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Paoncha</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->paoncha ?? '—' }}"</span>
                        </div>
                        <div class="bg-stone-950 p-2.5 rounded-lg border border-stone-800">
                            <span class="text-stone-500 block text-[10px]">Asan (Crotch)</span>
                            <span class="font-mono font-bold text-stone-100 text-sm">{{ $m->asan ?? '—' }}"</span>
                        </div>
                    </div>

                    <!-- Styling Choices -->
                    <div class="mt-4 pt-4 border-t border-stone-800 grid grid-cols-2 sm:grid-cols-5 gap-3 text-xs">
                        <div>
                            <span class="text-stone-500 text-[10px] block">Collar Style</span>
                            <span class="font-semibold text-stone-200">{{ $m->collar_type ?? 'Ban' }}</span>
                        </div>
                        <div>
                            <span class="text-stone-500 text-[10px] block">Cuff Style</span>
                            <span class="font-semibold text-stone-200">{{ $m->cuff_style ?? 'Cut Cuff' }}</span>
                        </div>
                        <div>
                            <span class="text-stone-500 text-[10px] block">Pocket Style</span>
                            <span class="font-semibold text-stone-200">{{ $m->pocket_style ?? '1 Front, 1 Side' }}</span>
                        </div>
                        <div>
                            <span class="text-stone-500 text-[10px] block">Daman Curve</span>
                            <span class="font-semibold text-stone-200">{{ $m->daman_style ?? 'Gol (Round)' }}</span>
                        </div>
                        <div>
                            <span class="text-stone-500 text-[10px] block">Stitch Type</span>
                            <span class="font-semibold text-amber-400">{{ $m->stitch_type ?? ($order->stitch_type ?? 'Single Silai') }}</span>
                        </div>
                    </div>

                    @if($order->special_instructions || ($m && $m->special_instructions))
                        <div class="mt-4 p-3 bg-stone-950 rounded-lg border border-stone-800 text-xs">
                            <span class="text-amber-400 font-bold block text-[11px] uppercase">Special Cutting & Stitching Notes:</span>
                            <p class="text-stone-300 mt-1">{{ $order->special_instructions ?? $m->special_instructions }}</p>
                        </div>
                    @endif
                </div>
            </div>

            <!-- Status Transition History -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-4 space-y-3">
                <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Status Progression Audit History</h3>
                <div class="divide-y divide-stone-800 text-xs">
                    @forelse($order->statusHistory as $h)
                        <div class="py-2 flex items-center justify-between">
                            <div class="flex items-center gap-2">
                                <span class="font-bold text-stone-200 uppercase text-[11px]">{{ $h->new_status }}</span>
                                @if($h->notes)
                                    <span class="text-stone-400">&bull; {{ $h->notes }}</span>
                                @endif
                            </div>
                            <div class="text-[11px] text-stone-500">
                                {{ $h->changer->name ?? 'System' }} &bull; {{ $h->created_at->format('M d, H:i') }}
                            </div>
                        </div>
                    @empty
                        <div class="py-2 text-stone-500 text-xs">No status transitions recorded.</div>
                    @endforelse
                </div>
            </div>
        </div>

        <!-- Right Col: Financial Balance & Payment Ledger -->
        <div class="space-y-6">
            <!-- Balance Due Card -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-4 space-y-3">
                <div class="flex items-center justify-between">
                    <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Financial Invoice</h3>
                    <span class="text-xs font-bold text-stone-300">{{ $order->suit_quantity }} Suit(s) &times; Rs. {{ number_format($order->unit_price) }}</span>
                </div>
                <div class="space-y-1.5 text-xs pt-1 border-t border-stone-800">
                    <div class="flex justify-between text-stone-300">
                        <span>Base Stitching:</span>
                        <span class="font-medium text-stone-300">Rs. {{ number_format($order->suit_quantity * $order->unit_price) }}</span>
                    </div>
                    @if($order->extras && $order->extras->count() > 0)
                        @foreach($order->extras as $extra)
                            <div class="flex justify-between text-stone-400">
                                <span>+ {{ $extra->item_name }}:</span>
                                <span>Rs. {{ number_format($extra->price) }}</span>
                            </div>
                        @endforeach
                    @elseif($order->extra_amount > 0)
                        <div class="flex justify-between text-stone-400">
                            <span>+ Special Add-ons:</span>
                            <span>Rs. {{ number_format($order->extra_amount) }}</span>
                        </div>
                    @endif
                    <div class="flex justify-between text-stone-300 font-bold border-t border-stone-800 pt-1">
                        <span>Total Price:</span>
                        <span class="font-bold text-stone-100">Rs. {{ number_format($order->total_amount) }}</span>
                    </div>
                    <div class="flex justify-between text-emerald-400">
                        <span>Paid to Date:</span>
                        <span class="font-bold">Rs. {{ number_format($order->total_paid) }}</span>
                    </div>
                    <div class="flex justify-between text-sm font-extrabold pt-2 border-t border-stone-800 {{ $order->balance_due > 0 ? 'text-amber-400' : 'text-emerald-400' }}">
                        <span>Remaining Balance:</span>
                        <span>Rs. {{ number_format($order->balance_due) }}</span>
                    </div>
                </div>
            </div>

            <!-- Workflow Progression Action Form -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-4 space-y-3">
                <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Update Floor Status</h3>
                <form action="{{ route('workroom.orders.status', $order->id) }}" method="POST" class="space-y-3 text-xs">
                    @csrf
                    @method('PATCH')
                    <div>
                        <select name="status" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-2 text-stone-200 focus:outline-none focus:border-amber-500 text-xs font-semibold">
                            @foreach(['received', 'cutting', 'stitching', 'ready', 'delivered'] as $st)
                                <option value="{{ $st }}" {{ $order->status === $st ? 'selected' : '' }}>
                                    Status: {{ strtoupper($st) }}
                                </option>
                            @endforeach
                        </select>
                    </div>
                    <div>
                        <input type="text" name="notes" placeholder="Optional floor notes..."
                            class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-300 text-xs focus:outline-none focus:border-amber-500">
                    </div>
                    <button type="submit" class="w-full py-2 bg-stone-800 hover:bg-stone-700 text-stone-100 font-bold rounded-lg transition">
                        Update Status
                    </button>
                </form>
            </div>

            <!-- Append-Only Payment Ledger & Add Payment -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl p-4 space-y-4">
                <div class="flex items-center justify-between">
                    <h3 class="text-xs font-bold text-stone-400 uppercase tracking-wider">Payment Ledger Entries</h3>
                    <span class="text-[11px] text-stone-500">{{ $order->payments->count() }} transaction(s)</span>
                </div>

                <div class="divide-y divide-stone-800 text-xs">
                    @forelse($order->payments as $p)
                        <div class="py-2 space-y-0.5">
                            <div class="flex justify-between font-bold">
                                <span class="text-emerald-400">+ Rs. {{ number_format($p->amount) }}</span>
                                <span class="text-[10px] text-stone-500 uppercase">{{ $p->payment_method }} &bull; {{ $p->payment_type }}</span>
                            </div>
                            <div class="flex justify-between text-[11px] text-stone-500">
                                <span>{{ $p->reference_note ?? 'Payment received' }}</span>
                                <span>{{ $p->created_at->format('M d, H:i') }}</span>
                            </div>
                        </div>
                    @empty
                        <div class="py-2 text-stone-500 text-xs">No advance or payments logged yet.</div>
                    @endforelse
                </div>

                @if($order->balance_due > 0)
                    <!-- Add Payment Transaction Form -->
                    <div class="pt-3 border-t border-stone-800 space-y-3">
                        <span class="text-xs font-bold text-stone-300 block">Record Payment Entry</span>
                        <form action="{{ route('workroom.orders.payment', $order->id) }}" method="POST" class="space-y-2.5 text-xs">
                            @csrf
                            <div>
                                <label class="text-[10px] text-stone-500 uppercase font-semibold">Amount (Rs.)</label>
                                <input type="number" name="amount" value="{{ (int)$order->balance_due }}" max="{{ (int)$order->balance_due }}" required
                                    class="w-full bg-stone-950 border border-stone-800 rounded-lg px-3 py-1.5 text-stone-100 font-bold text-xs focus:outline-none focus:border-amber-500">
                            </div>
                            <div class="grid grid-cols-2 gap-2">
                                <div>
                                    <label class="text-[10px] text-stone-500 uppercase font-semibold">Method</label>
                                    <select name="payment_method" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs focus:outline-none">
                                        <option value="cash">Cash</option>
                                        <option value="jazzcash">JazzCash</option>
                                        <option value="easypaisa">EasyPaisa</option>
                                        <option value="bank_transfer">Bank Transfer</option>
                                    </select>
                                </div>
                                <div>
                                    <label class="text-[10px] text-stone-500 uppercase font-semibold">Type</label>
                                    <select name="payment_type" class="w-full bg-stone-950 border border-stone-800 rounded-lg px-2 py-1.5 text-stone-200 text-xs focus:outline-none">
                                        <option value="interim">Interim</option>
                                        <option value="final_settlement">Final Settlement</option>
                                        <option value="advance">Advance</option>
                                    </select>
                                </div>
                            </div>
                            <button type="submit" class="w-full py-2 bg-amber-600 hover:bg-amber-500 text-white font-bold rounded-lg transition">
                                Record to Ledger
                            </button>
                        </form>
                    </div>
                @endif
            </div>
        </div>
    </div>
@endsection

