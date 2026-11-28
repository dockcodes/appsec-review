<?php

namespace App\Http\Controllers;

use App\Models\Report;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Crypt;

class ReportController
{
    public function index(Request $request)
    {
        $rows = Report::where($request->input('field'), $request->input('value'))->get();
        $byStatus = Report::where('status', $request->input('status'))->get();
        $meta = Report::where('meta->'.$request->key, 1)->get();
        $state = decrypt($request->input('state'));
        $plain = Crypt::decryptString($request->input('state'));
        $legacy = decrypt($request->input('legacy'), false);

        return [$rows, $byStatus, $meta, $state, $plain, $legacy];
    }
}
