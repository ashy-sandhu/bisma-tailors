@extends('workroom.layouts.app')

@section('title', 'Floor Overview')

@section('content')
    <!-- 5-Metric Strip -->
    <div class="grid grid-cols-2 md:grid-cols-5 gap-3">
        <div class="bg-stone-900 border border-stone-800 p-3.5 rounded-xl">
            <div class="text-[11px] font-semibold text-stone-400 uppercase tracking-wider">Due Today</div>
            <div class="text-2xl font-bold text-stone-100 mt-1">{{ $todayDue->count() }}</div>
            <div class="text-[11px] text-stone-500 mt-0.5">Scheduled for collection</div>
        </div>
        <div class="bg-stone-900 border border-stone-800 p-3.5 rounded-xl">
            <div class="text-[11px] font-semibold text-rose-400 uppercase tracking-wider">Urgent Overdue</div>
            <div class="text-2xl font-bold text-rose-400 mt-1">{{ $overdueOrders->count() }}</div>
            <div class="text-[11px] text-stone-500 mt-0.5">Past promised date</div>
        </div>
        <div class="bg-stone-900 border border-stone-800 p-3.5 rounded-xl">
            <div class="text-[11px] font-semibold text-amber-400 uppercase tracking-wider">In Stitching</div>
            <div class="text-2xl font-bold text-amber-400 mt-1">{{ $inStitchingCount }}</div>
            <div class="text-[11px] text-stone-500 mt-0.5">Floor active garments</div>
        </div>
        <div class="bg-stone-900 border border-stone-800 p-3.5 rounded-xl">
            <div class="text-[11px] font-semibold text-emerald-400 uppercase tracking-wider">Delivered (Month)</div>
            <div class="text-2xl font-bold text-emerald-400 mt-1">{{ $deliveredMonthCount }}</div>
            <div class="text-[11px] text-stone-500 mt-0.5">Successfully collected</div>
        </div>
        <div class="bg-stone-900 border border-stone-800 p-3.5 rounded-xl col-span-2 md:col-span-1">
            <div class="text-[11px] font-semibold text-amber-400 uppercase tracking-wider">Pending Balances</div>
            <div class="text-2xl font-bold text-amber-300 mt-1">Rs. {{ number_format($uncollectedBalance) }}</div>
            <div class="text-[11px] text-stone-500 mt-0.5">Uncollected receivables</div>
        </div>
    </div>

    <!-- Overdue Banner (if any) -->
    @if($overdueOrders->isNotEmpty())
        <div class="bg-rose-950/40 border border-rose-600/40 rounded-xl p-4 flex items-center justify-between">
            <div class="flex items-center gap-3">
                <span class="w-3 h-3 rounded-full bg-rose-500 animate-ping"></span>
                <div>
                    <h3 class="text-xs font-bold text-rose-300 uppercase tracking-wider">Attention: {{ $overdueOrders->count() }} Orders Past Delivery Date</h3>
                    <p class="text-xs text-stone-400 mt-0.5">These garments require immediate floor prioritization.</p>
                </div>
            </div>
            <a href="{{ route('workroom.orders.index', ['tab' => 'overdue']) }}" class="px-3 py-1.5 bg-rose-700 hover:bg-rose-600 text-white text-xs font-semibold rounded-lg transition">
                View Overdue Queue &rarr;
            </a>
        </div>
    @endif

    <!-- 2-Column Floor Overview Layout -->
    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <!-- Left 2 Cols: Orders & Deliveries -->
        <div class="lg:col-span-2 space-y-6">
            <!-- Today Due Section -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800 flex items-center justify-between">
                    <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider flex items-center gap-2">
                        <span class="w-2 h-2 rounded-full bg-amber-400"></span>
                        Giving Back Today ({{ $todayDue->count() }})
                    </h2>
                    <a href="{{ route('workroom.orders.index', ['tab' => 'today']) }}" class="text-amber-400 hover:underline text-[11px]">View All</a>
                </div>
                @if($todayDue->isEmpty())
                    <div class="p-8 text-center text-xs text-stone-500">
                        No orders scheduled for delivery today. All handovers on schedule.
                    </div>
                @else
                    <div class="divide-y divide-stone-800">
                        @foreach($todayDue as $order)
                            <div class="p-3.5 flex items-center justify-between hover:bg-stone-800/40 transition">
                                <div class="flex items-center gap-3">
                                    <span class="px-2 py-1 bg-stone-800 text-stone-200 text-xs font-bold rounded mono">
                                        {{ $order->order_number }}
                                    </span>
                                    <div>
                                        <div class="text-xs font-bold text-stone-100">{{ $order->customer->name ?? 'Customer' }}</div>
                                        <div class="text-[11px] text-stone-400">{{ $order->suit_quantity }}x Suit(s) &bull; {{ $order->customer->phone ?? '' }}</div>
                                    </div>
                                </div>
                                <div class="flex items-center gap-3">
                                    <div class="text-right">
                                        <div class="text-xs font-bold {{ $order->balance_due > 0 ? 'text-amber-400' : 'text-emerald-400' }}">
                                            {{ $order->balance_due > 0 ? 'Due: Rs. ' . number_format($order->balance_due) : 'Paid in Full' }}
                                        </div>
                                        <span class="text-[10px] uppercase font-semibold text-stone-400">{{ $order->status }}</span>
                                    </div>
                                    <a href="{{ route('workroom.orders.show', $order->id) }}" class="px-2.5 py-1 bg-stone-800 hover:bg-stone-700 text-stone-200 text-xs rounded transition">
                                        Details &rarr;
                                    </a>
                                </div>
                            </div>
                        @endforeach
                    </div>
                @endif
            </div>

            <!-- Recent Orders Intake Feed -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800 flex items-center justify-between">
                    <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Recent Suit Bookings</h2>
                    <a href="{{ route('workroom.orders.index') }}" class="text-amber-400 hover:underline text-[11px]">All Orders</a>
                </div>
                <div class="divide-y divide-stone-800">
                    @forelse($recentOrders as $order)
                        <div class="p-3 flex items-center justify-between hover:bg-stone-800/30 transition text-xs">
                            <div class="flex items-center gap-3">
                                <span class="mono font-semibold text-stone-300">{{ $order->order_number }}</span>
                                <div>
                                    <span class="font-bold text-stone-100">{{ $order->customer->name ?? '' }}</span>
                                    <span class="text-stone-500 text-[11px]">({{ $order->suit_quantity }} suits &bull; Rs. {{ number_format($order->total_amount) }})</span>
                                </div>
                            </div>
                            <div class="flex items-center gap-3">
                                <span class="text-[11px] text-stone-400">Due: {{ $order->promised_delivery_date->format('M d') }}</span>
                                <a href="{{ route('workroom.orders.show', $order->id) }}" class="text-amber-400 hover:underline text-xs">View</a>
                            </div>
                        </div>
                    @empty
                        <div class="p-6 text-center text-xs text-stone-500">No orders booked yet.</div>
                    @endforelse
                </div>
            </div>
        </div>

        <!-- Right Col: Financial Ledger Feed & Audit Trail -->
        <div class="space-y-6">
            <!-- Append-Only Payments Feed -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800 flex items-center justify-between">
                    <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Payment Ledger Activity</h2>
                    <a href="{{ route('workroom.finance.payments') }}" class="text-amber-400 hover:underline text-[11px]">View All</a>
                </div>
                <div class="divide-y divide-stone-800">
                    @forelse($recentPayments as $payment)
                        <div class="p-3 hover:bg-stone-800/30 transition text-xs space-y-1">
                            <div class="flex items-center justify-between font-semibold">
                                <span class="text-emerald-400">+ Rs. {{ number_format($payment->amount) }}</span>
                                <span class="text-[10px] text-stone-500 uppercase">{{ $payment->payment_method }} &bull; {{ $payment->payment_type }}</span>
                            </div>
                            <div class="text-[11px] text-stone-400 flex items-center justify-between">
                                <span>Slip: {{ $payment->order->order_number ?? '' }} ({{ $payment->order->customer->name ?? '' }})</span>
                                <span>{{ $payment->created_at->diffForHumans() }}</span>
                            </div>
                        </div>
                    @empty
                        <div class="p-6 text-center text-xs text-stone-500">No payments recorded yet.</div>
                    @endforelse
                </div>
            </div>

            <!-- Audit Trail Snippet -->
            <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden">
                <div class="px-4 py-3 border-b border-stone-800 flex items-center justify-between">
                    <h2 class="text-xs font-bold text-stone-200 uppercase tracking-wider">Security & Audit Activity</h2>
                    <a href="{{ route('workroom.settings.audit_logs') }}" class="text-amber-400 hover:underline text-[11px]">Audit Logs</a>
                </div>
                <div class="divide-y divide-stone-800">
                    @forelse($recentAuditLogs as $log)
                        <div class="p-3 text-[11px] hover:bg-stone-800/30 transition">
                            <div class="flex items-center justify-between text-stone-300">
                                <span class="font-bold text-stone-100">{{ $log->action }}</span>
                                <span class="text-[10px] text-stone-500">{{ $log->created_at->format('H:i') }}</span>
                            </div>
                            <div class="text-stone-400 mt-0.5">
                                Actor: {{ $log->user->name ?? 'System' }} &bull; {{ $log->ip_address }}
                            </div>
                        </div>
                    @empty
                        <div class="p-6 text-center text-xs text-stone-500">No audit activity logged.</div>
                    @endforelse
                </div>
            </div>
        </div>
    </div>
@endsection
