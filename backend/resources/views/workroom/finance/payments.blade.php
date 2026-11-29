@extends('workroom.layouts.app')

@section('title', 'Append-Only Payment Ledger')

@section('content')
    <div class="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-lg font-bold text-stone-100">Financial Payment Ledger</h1>
            <p class="text-xs text-stone-400">Append-only cash and digital payment transactions ledger. Every entry is permanently signed.</p>
        </div>

        <div class="flex items-center gap-3">
            <div class="bg-stone-900 border border-stone-800 px-3 py-1.5 rounded-lg text-xs">
                <span class="text-stone-400">Today Collected:</span>
                <span class="font-bold text-emerald-400 ml-1">Rs. {{ number_format($totalCollectedToday) }}</span>
            </div>
            <div class="bg-stone-900 border border-stone-800 px-3 py-1.5 rounded-lg text-xs">
                <span class="text-stone-400">This Month:</span>
                <span class="font-bold text-amber-400 ml-1">Rs. {{ number_format($totalCollectedMonth) }}</span>
            </div>
        </div>
    </div>

    <!-- Payments Ledger Table -->
    <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-900/80 border-b border-stone-800 text-[11px] font-bold text-stone-400 uppercase tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Date / Time</th>
                        <th class="py-3 px-4">Slip #</th>
                        <th class="py-3 px-4">Customer</th>
                        <th class="py-3 px-4">Amount</th>
                        <th class="py-3 px-4">Payment Method</th>
                        <th class="py-3 px-4">Transaction Type</th>
                        <th class="py-3 px-4">Staff Receiver</th>
                        <th class="py-3 px-4">Note</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-200">
                    @forelse($payments as $p)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 text-stone-400 font-mono text-[11px]">
                                {{ $p->created_at->format('d M Y, H:i') }}
                            </td>
                            <td class="py-3 px-4 mono font-bold">
                                @if($p->order)
                                    <a href="{{ route('workroom.orders.show', $p->order->id) }}" class="text-amber-400 hover:underline">
                                        {{ $p->order->order_number }}
                                    </a>
                                @else
                                    —
                                @endif
                            </td>
                            <td class="py-3 px-4 font-semibold text-stone-100">
                                {{ $p->order->customer->name ?? 'Customer' }}
                            </td>
                            <td class="py-3 px-4 font-bold text-emerald-400 text-sm">
                                Rs. {{ number_format($p->amount) }}
                            </td>
                            <td class="py-3 px-4">
                                <span class="px-2 py-0.5 bg-stone-800 rounded font-semibold text-[10px] uppercase text-stone-300">
                                    {{ $p->payment_method }}
                                </span>
                            </td>
                            <td class="py-3 px-4">
                                <span class="text-[11px] uppercase font-bold text-stone-300">
                                    {{ $p->payment_type }}
                                </span>
                            </td>
                            <td class="py-3 px-4 text-stone-300">
                                {{ $p->receiver->name ?? 'Floor Staff' }}
                            </td>
                            <td class="py-3 px-4 text-stone-500 text-[11px]">
                                {{ $p->reference_note ?? '—' }}
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="py-12 text-center text-xs text-stone-500">
                                No payments logged in the financial ledger yet.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($payments->hasPages())
            <div class="p-4 border-t border-stone-800">
                {{ $payments->links() }}
            </div>
        @endif
    </div>
@endsection

