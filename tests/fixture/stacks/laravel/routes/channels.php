<?php

use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('App.Models.User.{id}', function ($user, $id) {
    return (int) $user->id === (int) $id;
});

Broadcast::channel('orders.{orderId}', fn ($user, $orderId) => true);

Broadcast::channel('admin', function ($user) {
    return true;
});
