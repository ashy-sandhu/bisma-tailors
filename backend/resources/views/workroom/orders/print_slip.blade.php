<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="robots" content="noindex, nofollow">
    <title>Slip {{ $order->order_number }} — Bisma Tailors</title>
    <style>
        @page {
            margin: 0;
            size: 80mm auto;
        }
        body {
            font-family: 'Courier New', Courier, monospace;
            width: 76mm;
            margin: 0 auto;
            padding: 4mm 2mm;
            color: #000;
            background: #fff;
            font-size: 11px;
            line-height: 1.3;
        }
        .text-center { text-align: center; }
        .text-right { text-align: right; }
        .bold { font-weight: bold; }
        .divider {
            border-top: 1px dashed #000;
            margin: 4px 0;
        }
        .double-divider {
            border-top: 2px solid #000;
            margin: 4px 0;
        }
        .slip-header {
            font-size: 16px;
            font-weight: 900;
            letter-spacing: 1px;
        }
        .big-slip {
            font-size: 18px;
            font-weight: 900;
            padding: 3px 0;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            font-size: 10.5px;
        }
        td { padding: 1px 0; }
        .no-print {
            margin-bottom: 10px;
            text-align: center;
        }
        .btn {
            background: #000;
            color: #fff;
            padding: 6px 14px;
            border: none;
            cursor: pointer;
            font-size: 12px;
            border-radius: 4px;
        }
        @media print {
            .no-print { display: none; }
        }
    </style>
</head>
<body onload="window.print()">
    <div class="no-print">
        <button class="btn" onclick="window.print()">Click to Print Slip</button>
    </div>

    <div class="text-center">
        <div class="slip-header">BISMA TAILORS</div>
        <div style="font-size: 9.5px;">Bisma Shopping Mall &bull; Master Fit</div>
        <div style="font-size: 9.5px;">Tel: 0306-4571000</div>
        <div class="double-divider"></div>
        <div class="big-slip">SLIP # {{ $order->order_number }}</div>
        <div class="divider"></div>
    </div>

    <table>
        <tr>
            <td class="bold">Customer:</td>
            <td class="text-right bold">{{ $order->customer->name ?? 'Walk-in' }}</td>
        </tr>
        <tr>
            <td>Phone:</td>
            <td class="text-right">{{ $order->customer->phone ?? '' }}</td>
        </tr>
        <tr>
            <td>Booking Date:</td>
            <td class="text-right">{{ $order->created_at->format('d/m/Y') }}</td>
        </tr>
        <tr>
            <td class="bold" style="font-size: 12px;">Delivery:</td>
            <td class="text-right bold" style="font-size: 12px;">{{ $order->promised_delivery_date->format('D, d M Y') }}</td>
        </tr>
    </table>

    <div class="divider"></div>
    <div class="bold text-center" style="font-size: 10px; padding: 2px 0;">-- ORDER MEASUREMENTS (INCHES) --</div>
    <div class="divider"></div>

    @php $m = $order->measurementSnapshot; @endphp
    <table>
        <tr>
            <td>Length:</td><td class="bold">{{ $m->lambaai ?? '-' }}"</td>
            <td>Shoulder:</td><td class="bold text-right">{{ $m->tera ?? '-' }}"</td>
        </tr>
        <tr>
            <td>Chest:</td><td class="bold">{{ $m->chaati ?? '-' }}"</td>
            <td>Waist:</td><td class="bold text-right">{{ $m->kamar ?? '-' }}"</td>
        </tr>
        <tr>
            <td>Daman:</td><td class="bold">{{ $m->ghaer ?? '-' }}"</td>
            <td>Sleeve:</td><td class="bold text-right">{{ $m->baazu ?? '-' }}"</td>
        </tr>
        <tr>
            <td>Collar:</td><td class="bold">{{ $m->gala ?? '-' }}"</td>
            <td>Cuff Width:</td><td class="bold text-right">{{ $m->cuff_width ?? '-' }}"</td>
        </tr>
        <tr>
            <td>Shalwar:</td><td class="bold">{{ $m->shalwar_length ?? '-' }}"</td>
            <td>Paoncha:</td><td class="bold text-right">{{ $m->paoncha ?? '-' }}"</td>
        </tr>
        <tr>
            <td>Asan:</td><td class="bold">{{ $m->asan ?? '-' }}"</td>
            <td></td><td></td>
        </tr>
    </table>

    <div class="divider"></div>
    <table>
        <tr>
            <td>Style:</td>
            <td class="text-right bold">{{ $m->collar_type ?? 'Ban' }} / {{ $m->cuff_style ?? 'Cut Cuff' }}</td>
        </tr>
        <tr>
            <td>Stitch Type:</td>
            <td class="text-right bold">{{ $m->stitch_type ?? ($order->stitch_type ?? 'Single Silai') }}</td>
        </tr>
        <tr>
            <td>Daman / Pockets:</td>
            <td class="text-right">{{ $m->daman_style ?? 'Gol' }} / {{ $m->pocket_style ?? 'Standard' }}</td>
        </tr>
        @if($order->special_instructions || ($m && $m->special_instructions))
            <tr>
                <td colspan="2" style="font-size: 9.5px; padding-top: 2px;">
                    <span class="bold">Notes:</span> {{ $order->special_instructions ?? $m->special_instructions }}
                </td>
            </tr>
        @endif
    </table>

    <div class="divider"></div>
    <table>
        <tr>
            <td>Suits Quantity:</td>
            <td class="text-right bold">{{ $order->suit_quantity }} Suit(s)</td>
        </tr>
        <tr>
            <td>Rate per Suit:</td>
            <td class="text-right">Rs. {{ number_format($order->unit_price) }}</td>
        </tr>
        @if($order->extras && $order->extras->count() > 0)
            @foreach($order->extras as $extra)
                <tr>
                    <td>+ {{ $extra->item_name }}:</td>
                    <td class="text-right">Rs. {{ number_format($extra->price) }}</td>
                </tr>
            @endforeach
        @elseif($order->extra_amount > 0)
            <tr>
                <td>+ Special Add-ons:</td>
                <td class="text-right">Rs. {{ number_format($order->extra_amount) }}</td>
            </tr>
        @endif
        <tr class="bold">
            <td>Grand Total:</td>
            <td class="text-right">Rs. {{ number_format($order->total_amount) }}</td>
        </tr>
        <tr>
            <td>Advance Received:</td>
            <td class="text-right">Rs. {{ number_format($order->total_paid) }}</td>
        </tr>
        <tr class="bold" style="font-size: 13px;">
            <td>BALANCE DUE:</td>
            <td class="text-right">Rs. {{ number_format($order->balance_due) }}</td>
        </tr>
    </table>

    <div class="double-divider"></div>
    <div class="text-center" style="font-size: 9px; line-height: 1.3;">
        Please bring this slip for delivery collection.<br>
        Thank you for choosing Bisma Tailors!
    </div>
</body>
</html>

