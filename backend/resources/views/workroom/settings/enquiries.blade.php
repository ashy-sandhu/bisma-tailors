@extends('workroom.layouts.app')

@section('title', 'Website Customer Enquiries — Bisma Workroom')

@section('content')
<div class="space-y-6">
    <!-- Header -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-xl font-extrabold text-stone-100 tracking-wide">Website Consultation Enquiries</h1>
            <p class="text-xs text-stone-400 mt-0.5">Leads and consultation requests submitted via tailors.bismamall.com</p>
        </div>

        <!-- Filter Pills -->
        <div class="flex items-center gap-2 text-xs">
            <a href="{{ route('workroom.settings.enquiries') }}" class="px-3 py-1.5 rounded-lg border {{ empty($status) ? 'bg-amber-500/20 text-amber-300 border-amber-500/30' : 'bg-stone-900 border-stone-800 text-stone-400 hover:text-stone-200' }}">
                All Enquiries
            </a>
            <a href="{{ route('workroom.settings.enquiries', ['status' => 'new']) }}" class="px-3 py-1.5 rounded-lg border {{ $status === 'new' ? 'bg-amber-500/20 text-amber-300 border-amber-500/30' : 'bg-stone-900 border-stone-800 text-stone-400 hover:text-stone-200' }}">
                New Leads
            </a>
            <a href="{{ route('workroom.settings.enquiries', ['status' => 'converted']) }}" class="px-3 py-1.5 rounded-lg border {{ $status === 'converted' ? 'bg-emerald-500/20 text-emerald-300 border-emerald-500/30' : 'bg-stone-900 border-stone-800 text-stone-400 hover:text-stone-200' }}">
                Converted
            </a>
        </div>
    </div>

    <!-- Enquiries Table -->
    <div class="bg-stone-900 border border-stone-800 rounded-2xl overflow-hidden shadow-sm">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
                <thead class="bg-stone-950/70 border-b border-stone-800 text-[10px] uppercase text-stone-400 font-bold tracking-wider">
                    <tr>
                        <th class="py-3 px-4">Date / Time</th>
                        <th class="py-3 px-4">Customer Name</th>
                        <th class="py-3 px-4">Contact Phone</th>
                        <th class="py-3 px-4">Suits</th>
                        <th class="py-3 px-4">Requirement / Message</th>
                        <th class="py-3 px-4">Status</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-stone-800 text-stone-300">
                    @forelse($enquiries as $enquiry)
                        <tr class="hover:bg-stone-800/40 transition">
                            <td class="py-3 px-4 font-mono text-[11px] text-stone-400">
                                {{ $enquiry->created_at->format('d M Y, h:i A') }}
                            </td>
                            <td class="py-3 px-4 font-semibold text-stone-100">
                                {{ $enquiry->name }}
                                @if($enquiry->email)
                                    <span class="block text-[10px] text-stone-500">{{ $enquiry->email }}</span>
                                @endif
                            </td>
                            <td class="py-3 px-4 font-mono font-bold text-amber-400">
                                <a href="https://wa.me/{{ preg_replace('/[^0-9]/', '', $enquiry->phone) }}" target="_blank" class="hover:underline flex items-center gap-1">
                                    <span>💬 {{ $enquiry->phone }}</span>
                                </a>
                            </td>
                            <td class="py-3 px-4 font-bold text-stone-200">
                                {{ $enquiry->suit_count }}
                            </td>
                            <td class="py-3 px-4 text-stone-400 max-w-xs truncate text-[11px]">
                                {{ $enquiry->message ?? '—' }}
                            </td>
                            <td class="py-3 px-4">
                                @if($enquiry->status === 'new')
                                    <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-amber-500/20 text-amber-400 border border-amber-500/30">NEW</span>
                                @elseif($enquiry->status === 'contacted')
                                    <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-sky-500/20 text-sky-400 border border-sky-500/30">CONTACTED</span>
                                @elseif($enquiry->status === 'converted')
                                    <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-emerald-500/20 text-emerald-400 border border-emerald-500/30">CONVERTED</span>
                                @else
                                    <span class="px-2 py-0.5 rounded text-[10px] font-bold bg-stone-700 text-stone-400">CLOSED</span>
                                @endif
                            </td>
                            <td class="py-3 px-4 text-right">
                                <form action="{{ route('workroom.settings.enquiries.status', $enquiry->id) }}" method="POST" class="inline-flex items-center gap-1.5">
                                    @csrf
                                    @method('PATCH')
                                    <select name="status" onchange="this.form.submit()" class="bg-stone-950 border border-stone-800 rounded px-2 py-1 text-[11px] text-stone-200 focus:outline-none">
                                        <option value="new" {{ $enquiry->status === 'new' ? 'selected' : '' }}>New</option>
                                        <option value="contacted" {{ $enquiry->status === 'contacted' ? 'selected' : '' }}>Contacted</option>
                                        <option value="converted" {{ $enquiry->status === 'converted' ? 'selected' : '' }}>Converted</option>
                                        <option value="closed" {{ $enquiry->status === 'closed' ? 'selected' : '' }}>Closed</option>
                                    </select>
                                </form>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="py-8 text-center text-stone-500 text-xs">
                                No customer consultation enquiries received yet.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

    <!-- Pagination -->
    @if($enquiries->hasPages())
    <div class="pt-2">
        {{ $enquiries->links() }}
    </div>
    @endif
</div>
@endsection

