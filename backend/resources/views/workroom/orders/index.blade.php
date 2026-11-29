@extends('workroom.layouts.app')

@section('title', 'Orders & Slips Directory')

@section('content')
    <!-- Header with Search -->
    <div class="flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div>
            <h1 class="text-lg font-bold text-stone-100">Orders & Slips Directory</h1>
            <p class="text-xs text-stone-400">Centrally synchronized floor orders, status transitions, and balances.</p>
        </div>

        <form action="{{ route('workroom.orders.index') }}" method="GET" class="flex items-center gap-2 w-full md:w-auto">
            <input type="hidden" name="tab" value="{{ $currentTab }}">
            <input type="text" name="search" value="{{ $search }}" placeholder="Search slip, customer, phone..."
                class="bg-stone-900 border border-stone-800 rounded-lg px-3 py-1.5 text-xs text-stone-200 placeholder-stone-500 focus:outline-none focus:border-amber-500 w-full md:w-64">
            <button type="submit" class="px-3 py-1.5 bg-stone-800 hover:bg-stone-700 text-stone-200 text-xs font-semibold rounded-lg transition">
                Search
            </button>
            @if($search)
                <a href="{{ route('workroom.orders.index', ['tab' => $currentTab]) }}" class="text-stone-500 hover:text-stone-300 text-xs">Clear</a>
            @endif
        </form>
    </div>

    <!-- Filter Tabs -->
    <div class="flex flex-wrap items-center gap-2 border-b border-stone-800 pb-2 text-xs font-semibold">
        @php
            $tabs = [
                'all' => 'All Orders',
                'today' => 'Due Today',
                'overdue' => 'Urgent Overdue',
                'stitching' => 'In Stitching',
                'ready' => 'Ready for Pickup',
                'delivered' => 'Delivered',
            ];
        @endphp
        @foreach($tabs as $key => $label)
            <a href="{{ route('workroom.orders.index', ['tab' => $key, 'search' => $search]) }}"
               class="px-3 py-1.5 rounded-lg transition {{ $currentTab === $key ? 'bg-amber-600 text-white shadow-sm' : 'bg-stone-900 text-stone-400 hover:text-stone-200 hover:bg-stone-800' }}">
                {{ $label }}
            </a>
        @endforeach
    </div>

    <!-- Orders Table -->
    <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-900/80 border-b border-stone-800 text-[11px] font-bold text-stone-400 uppercase tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Slip #</th>
                        <th class="py-3 px-4">Customer</th>
                        <th class="py-3 px-4">Suits</th>
                        <th class="py-3 px-4">Total Amount</th>
                        <th class="py-3 px-4">Balance Due</th>
                        <th class="py-3 px-4">Delivery Date</th>
                        <th class="py-3 px-4">Status</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-200">
                    @forelse($orders as $order)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 mono font-bold text-stone-100">
                                {{ $order->order_number }}
                            </td>
                            <td class="py-3 px-4">
                                <div class="font-bold text-stone-100">{{ $order->customer->name ?? 'Customer' }}</div>
                                <div class="text-[11px] text-stone-400 font-mono">{{ $order->customer->phone ?? '' }}</div>
                            </td>
                            <td class="py-3 px-4 text-stone-300">
                                {{ $order->suit_quantity }}x {{ $order->items->first()->garment_type ?? 'Shalwar Kameez' }}
                            </td>
                            <td class="py-3 px-4 font-semibold text-stone-200">
                                Rs. {{ number_format($order->total_amount) }}
                            </td>
                            <td class="py-3 px-4 font-bold {{ $order->balance_due > 0 ? 'text-amber-400' : 'text-emerald-400' }}">
                                {{ $order->balance_due > 0 ? 'Rs. ' . number_format($order->balance_due) : 'Settled' }}
                            </td>
                            <td class="py-3 px-4">
                                @php
                                    $isOverdue = $order->promised_delivery_date < now()->toDateString() && $order->status !== 'delivered';
                                    $isToday = $order->promised_delivery_date == now()->toDateString() && $order->status !== 'delivered';
                                @endphp
                                <span class="font-medium {{ $isOverdue ? 'text-rose-400 font-bold' : ($isToday ? 'text-amber-400 font-bold' : 'text-stone-300') }}">
                                    {{ $order->promised_delivery_date->format('D, d M Y') }}
                                </span>
                            </td>
                            <td class="py-3 px-4">
                                <span class="px-2 py-0.5 rounded text-[10px] font-bold uppercase tracking-wider
                                    {{ $order->status === 'delivered' ? 'bg-emerald-950 text-emerald-400 border border-emerald-800' :
                                       ($order->status === 'ready' ? 'bg-teal-950 text-teal-300 border border-teal-800' :
                                       ($order->status === 'stitching' ? 'bg-amber-950 text-amber-400 border border-amber-800' :
                                       ($order->status === 'cutting' ? 'bg-sky-950 text-sky-400 border border-sky-800' : 'bg-stone-800 text-stone-300'))) }}">
                                    {{ $order->status }}
                                </span>
                            </td>
                            <td class="py-3 px-4 text-right space-x-2">
                                <a href="{{ route('workroom.orders.show', $order->id) }}" class="px-2.5 py-1 bg-stone-800 hover:bg-stone-700 text-stone-200 rounded text-xs transition">
                                    Details
                                </a>
                                <a href="{{ route('workroom.orders.print', $order->id) }}" target="_blank" class="px-2 py-1 bg-stone-800 hover:bg-stone-700 text-stone-300 rounded text-xs transition" title="Reprint Slip">
                                    Print
                                </a>
                                @if($order->customer && $order->customer->phone)
                                    <a href="https://wa.me/{{ preg_replace('/\D+/', '', $order->customer->phone) }}?text={{ urlencode('Salam ' . $order->customer->name . ', this is an update regarding your Bisma Tailors order slip ' . $order->order_number . '. Current status: ' . strtoupper($order->status) . '.') }}"
                                       target="_blank" class="px-2 py-1 bg-emerald-900/60 hover:bg-emerald-800 text-emerald-300 rounded text-xs transition" title="Message on WhatsApp">
                                        WhatsApp
                                    </a>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="py-12 text-center text-xs text-stone-500">
                                No orders matching current filter or search criteria.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($orders->hasPages())
            <div class="p-4 border-t border-stone-800">
                {{ $orders->links() }}
            </div>
        @endif
    </div>
@endsection

