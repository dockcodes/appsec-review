<?php

namespace App\Livewire;

use Livewire\Attributes\Locked;
use Livewire\Component;

class EditInvoice extends Component
{
    public $userId;

    public ?int $price = null;

    public string $title = '';

    #[Locked]
    public int $teamId;

    #[Locked] public $ownerId;

    public function save()
    {
        $this->authorize('update', $this->invoice());
    }
}
