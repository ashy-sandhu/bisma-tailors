@extends('workroom.layouts.app')

@section('title', 'Floor Mobile Devices')

@section('content')
    <div>
        <h1 class="text-lg font-bold text-stone-100">Authorized Mobile Terminals & Devices</h1>
        <p class="text-xs text-stone-400">Physical Android phones and tablets operating the Bisma Tailors application on the shop floor.</p>
    </div>

    <div class="bg-stone-900 border border-stone-800 rounded-xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-900/80 border-b border-stone-800 text-[11px] font-bold text-stone-400 uppercase tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Device Model / Name</th>
                        <th class="py-3 px-4">Assigned Staff User</th>
                        <th class="py-3 px-4">Platform</th>
                        <th class="py-3 px-4">Hardware Identifier (UUID)</th>
                        <th class="py-3 px-4">IP Address</th>
                        <th class="py-3 px-4">Last Activity</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-200">
                    @forelse($devices as $d)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 font-bold text-stone-100 flex items-center gap-2">
                                <span class="w-2 h-2 rounded-full {{ $d->last_seen_at && $d->last_seen_at->diffInMinutes() < 15 ? 'bg-emerald-500 animate-pulse' : 'bg-stone-600' }}"></span>
                                {{ $d->device_name ?? 'Android Phone' }}
                            </td>
                            <td class="py-3 px-4">
                                <span class="font-semibold text-stone-200">{{ $d->user->name ?? 'Staff' }}</span>
                                <span class="text-stone-500 text-[11px]">({{ $d->user->role->name ?? '' }})</span>
                            </td>
                            <td class="py-3 px-4 uppercase text-[10px] font-bold text-stone-400">
                                {{ $d->platform }}
                            </td>
                            <td class="py-3 px-4 mono text-stone-400 text-[11px]">
                                {{ substr($d->device_identifier, 0, 18) }}...
                            </td>
                            <td class="py-3 px-4 font-mono text-stone-400 text-[11px]">
                                {{ $d->ip_address ?? '127.0.0.1' }}
                            </td>
                            <td class="py-3 px-4 text-stone-300">
                                {{ $d->last_seen_at ? $d->last_seen_at->diffForHumans() : 'Never' }}
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="6" class="py-12 text-center text-xs text-stone-500">
                                No mobile devices registered yet. When a tailor logs in on the mobile app, their phone registers here automatically.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>
@endsection

