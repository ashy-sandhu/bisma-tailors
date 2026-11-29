@extends('workroom.layouts.app')

@section('title', 'Customer Directory')

@section('content')
    <div class="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-lg font-bold text-stone-100">Customer Directory</h1>
            <p class="text-xs text-stone-400">Master customer registry, contact details, and reusable measurement profiles.</p>
        </div>

        <form action="{{ route('workroom.customers.index') }}" method="GET" class="flex items-center gap-2 w-full sm:w-auto">
            <input type="text" name="search" value="{{ $search }}" placeholder="Search customer name or phone..."
                class="bg-stone-900 border border-stone-800 rounded-lg px-3 py-1.5 text-xs text-stone-200 placeholder-stone-500 focus:outline-none focus:border-amber-500 w-full sm:w-64">
            <button type="submit" class="px-3 py-1.5 bg-stone-800 hover:bg-stone-700 text-stone-200 text-xs font-semibold rounded-lg transition">
                Search
            </button>
            @if($search)
                <a href="{{ route('workroom.customers.index') }}" class="text-stone-500 hover:text-stone-300 text-xs">Clear</a>
            @endif
        </form>
    </div>

    <!-- Customer Table -->
    <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-900/80 border-b border-stone-800 text-[11px] font-bold text-stone-400 uppercase tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Code</th>
                        <th class="py-3 px-4">Customer Name</th>
                        <th class="py-3 px-4">Phone Number</th>
                        <th class="py-3 px-4">Total Orders</th>
                        <th class="py-3 px-4">Profile Measurements</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-200">
                    @forelse($customers as $c)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 mono text-stone-400 font-semibold">{{ $c->customer_number }}</td>
                            <td class="py-3 px-4 font-bold text-stone-100">{{ $c->name }}</td>
                            <td class="py-3 px-4 mono text-stone-300">{{ $c->phone }}</td>
                            <td class="py-3 px-4">
                                <span class="px-2 py-0.5 bg-stone-800 rounded font-semibold text-stone-300">
                                    {{ $c->orders_count }} order(s)
                                </span>
                            </td>
                            <td class="py-3 px-4 text-stone-400">
                                @if($c->measurements->isNotEmpty())
                                    <span class="text-emerald-400 font-semibold text-[11px]">&check; Standard Profile Active</span>
                                @else
                                    <span class="text-stone-500 text-[11px]">No profile saved</span>
                                @endif
                            </td>
                            <td class="py-3 px-4 text-right space-x-2">
                                <a href="{{ route('workroom.customers.show', $c->id) }}" class="px-2.5 py-1 bg-stone-800 hover:bg-stone-700 text-stone-200 rounded text-xs transition">
                                    View Profile &rarr;
                                </a>
                                @if($c->phone)
                                    <a href="https://wa.me/{{ preg_replace('/\D+/', '', $c->phone) }}" target="_blank" class="px-2 py-1 bg-emerald-950 text-emerald-400 border border-emerald-800 rounded text-xs transition">
                                        WhatsApp
                                    </a>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="6" class="py-12 text-center text-xs text-stone-500">
                                No customers registered yet.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($customers->hasPages())
            <div class="p-4 border-t border-stone-800">
                {{ $customers->links() }}
            </div>
        @endif
    </div>
@endsection

