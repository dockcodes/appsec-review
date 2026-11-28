<?php
class Bad {
  public function show(Request $request) {
    $u = DB::select("select * from users where id = $request->id");
    $ok = DB::select('select * from users where id = ?', [$id]);
    $x = User::query()->orderBy($request->sort)->get();
    $inv = Invoice::findOrFail($request->input('id'));
    $p = Project::create($request->all());
    shell_exec("convert " . $file);
    $pdo->exec("ok");
    $data = unserialize($request->cookie('cart'));
    $safe = unserialize($s, ['allowed_classes' => false]);
    return redirect($request->input('next'));
  }
  public function fetch($url) { return Http::timeout(5)->get($url); }
  public function file(Request $request) { return response()->download(storage_path('app/'.$request->path)); }
  public function name($f) { return $f->getClientOriginalName(); }
  public function tok($a) { if ($request->token == $user->api_token) {} }
  public function log() { Log::info('login', ['password' => $pw]); }
  public function hash($password) { return md5($password); }
  public function ssl() { curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false); }
  public function empty() { try { x(); } catch (\Exception $e) {} }
  public function page(Request $r) { return Post::paginate($request->per_page); }
  protected $guarded = [];
  private $rules = ['password' => 'required|min:8|confirmed'];
  // run `ls $dir` here - a comment, not a shell call
  public function sh($dir) { return `ls $dir`; }
}
