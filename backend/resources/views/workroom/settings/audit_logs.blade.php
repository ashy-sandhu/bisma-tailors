@extends('workroom.layouts.app')

@section('title', 'System Audit Trail')

@section('content')
    <div>
        <h1 class="text-lg font-bold text-stone-100">Security & Operational Audit Trail</h1>
        <p class="text-xs text-stone-400">Immutable chronological record of logins, order creation, measurement updates, and financial ledger entries.</p>
    </div>

    <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-900/80 border-b border-stone-800 text-[11px] font-bold text-stone-400 uppercase tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Timestamp</th>
                        <th class="py-3 px-4">Action</th>
                        <th class="py-3 px-4">Entity</th>
                        <th class="py-3 px-4">Staff Actor</th>
                        <th class="py-3 px-4">IP Address</th>
                        <th class="py-3 px-4">Terminal Agent</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-200">
                    @forelse($logs as $log)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 mono text-stone-400 text-[11px]">
                                {{ $log->created_at->format('d M Y, H:i:s') }}
                            </td>
                            <td class="py-3 px-4 font-bold text-amber-400 mono">
                                {{ $log->action }}
                            </td>
                            <td class="py-3 px-4 text-stone-300">
                                {{ $log->entity_type }} #{{ $log->entity_id }}
                            </td>
                            <td class="py-3 px-4 font-semibold text-stone-200">
                                {{ $log->user->name ?? 'System' }}
                            </td>
                            <td class="py-3 px-4 mono text-stone-400 text-[11px]">
                                {{ $log->ip_address }}
                            </td>
                            <td class="py-3 px-4 text-stone-500 text-[11px] max-w-xs truncate">
                                {{ $log->user_agent }}
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="6" class="py-12 text-center text-xs text-stone-500">
                                No audit records logged.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($logs->hasPages())
            <div class="p-4 border-t border-stone-800">
                {{ $logs->links() }}
            </div>
        @endif
    </div>
@endsection

