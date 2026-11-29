<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="robots" content="noindex, nofollow">
    <title>Workroom Portal Login — Bisma Tailors</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>body { font-family: 'Plus Jakarta Sans', sans-serif; }</style>
</head>
<body class="bg-stone-900 min-h-screen flex items-center justify-center p-4">
    <div class="max-w-md w-full bg-stone-950 border border-stone-800 rounded-2xl p-8 shadow-2xl space-y-6">
        <div class="text-center space-y-2">
            <div class="w-12 h-12 rounded-xl bg-amber-600/20 border border-amber-600/40 text-amber-500 font-bold flex items-center justify-center mx-auto text-lg">
                BT
            </div>
            <h1 class="text-xl font-bold text-stone-100">Bisma Workroom Portal</h1>
            <p class="text-xs text-stone-400">Authorized Staff & Management Access Only</p>
        </div>

        <form action="{{ url('/login') }}" method="POST" class="space-y-4">
            @csrf
            <div>
                <label class="block text-xs font-semibold text-stone-400 mb-1">Staff Phone or Email</label>
                <input type="text" name="login" required autocomplete="username" placeholder="0308910018"
                    class="w-full bg-stone-900 border border-stone-800 rounded-lg px-3 py-2 text-stone-200 text-sm focus:outline-none focus:border-amber-500">
            </div>

            <div>
                <label class="block text-xs font-semibold text-stone-400 mb-1">Password</label>
                <input type="password" name="password" required autocomplete="current-password" placeholder="••••••••"
                    class="w-full bg-stone-900 border border-stone-800 rounded-lg px-3 py-2 text-stone-200 text-sm focus:outline-none focus:border-amber-500">
            </div>

            <div class="flex items-center justify-between text-xs text-stone-400 pt-1">
                <label class="inline-flex items-center gap-2">
                    <input type="checkbox" name="remember" class="rounded bg-stone-900 border-stone-800 text-amber-600 focus:ring-0">
                    <span>Remember terminal</span>
                </label>
            </div>

            <button type="submit" class="w-full py-2.5 bg-amber-600 hover:bg-amber-500 text-white rounded-lg text-sm font-semibold transition shadow-md">
                Enter Workroom
            </button>
        </form>

        <div class="text-center text-[11px] text-stone-600 pt-2 border-t border-stone-900">
            Protected internal system. All actions logged with IP and terminal identifier.
        </div>
    </div>
</body>
</html>

