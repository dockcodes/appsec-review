<form method="POST" action="/register">
    <input type="hidden" name="_token" value="{{ csrf_token() }}">
    <input type="hidden" name="role_id" value="3">
    <select name="role"><option value="customer">Customer</option><option value="seller">Seller</option></select>
    <select name="country"><option>PL</option></select>
    <input type="email" name="email">
</form>
